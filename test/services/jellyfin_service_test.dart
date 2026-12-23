import 'dart:convert';

import 'package:flick/data/entities/network_server_entity.dart';
import 'package:flick/services/network_sync/failure.dart';
import 'package:flick/services/sources/jellyfin_service.dart';
import 'package:flick/services/sources/network_credential_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'network_credential_fixture.dart';

NetworkServerEntity _server({String? token, String? password}) {
  final entity = NetworkServerEntity()
    ..id = 3
    ..label = 'Jf'
    ..protocol = 'jellyfin'
    ..baseUrl = 'https://jf.example.com'
    ..username = 'demo';
  return withCredential(entity, token, password: password);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('auth', () {
    test('resolveToken posts AuthenticateByName and stores JSON credentials',
        () async {
      late String capturedBody;
      late Map<String, String> capturedHeaders;
      late Uri capturedUri;
      final client = MockClient((request) async {
        capturedBody = request.body;
        capturedHeaders = request.headers;
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'User': {'Id': 'user-1', 'Name': 'demo'},
            'AccessToken': 'tok-xyz',
          }),
          200,
        );
      });
      final service = JellyfinService.create(client: client);

      final token = await service.resolveToken(_server(), 'hunter2');

      expect(token, isNotNull);
      final decoded = jsonDecode(token!) as Map<String, dynamic>;
      expect(decoded['userId'], 'user-1');
      expect(decoded['token'], 'tok-xyz');

      expect(capturedUri.path, '/Users/AuthenticateByName');
      expect(capturedUri.toString(), startsWith('https://jf.example.com'));
      final sent = jsonDecode(capturedBody) as Map<String, dynamic>;
      expect(sent['Username'], 'demo');
      expect(sent['Pw'], 'hunter2');
      final auth = capturedHeaders['Authorization']!;
      expect(auth, contains('MediaBrowser'));
      expect(auth, contains('Client="flick"'));
      // The auth-exchange request must NOT carry an access token.
      expect(auth, isNot(contains('Token=')));
    });

    test('ping sends stored access token and returns true on 200', () async {
      late String capturedAuth;
      final client = MockClient((request) async {
        capturedAuth = request.headers['Authorization'] ?? '';
        expect(request.url.path, '/system/Info');
        return http.Response('{}', 200);
      });
      final service = JellyfinService.create(client: client);

      final ok = await service.ping(_server(
        token: jsonEncode({'userId': 'user-1', 'token': 'tok-xyz'}),
      ));

      expect(ok, isTrue);
      expect(capturedAuth, contains('Token="tok-xyz"'));
    });

    test('ping returns false when no token is stored', () async {
      final client = MockClient((request) async => http.Response('{}', 200));
      final service = JellyfinService.create(client: client);
      expect(await service.ping(_server(token: null)), isFalse);
    });
  });

  group('re-auth on 401', () {
    test('ping exchanges stored password for a fresh token and retries',
        () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        if (request.url.path == '/Users/AuthenticateByName') {
          calls.add('auth:${request.body}');
          return http.Response(
            jsonEncode({
              'User': {'Id': 'user-1'},
              'AccessToken': 'tok-fresh',
            }),
            200,
          );
        }
        final token = request.headers['Authorization'] ?? '';
        if (token.contains('tok-dead')) {
          calls.add('info:dead');
          return http.Response('', 401);
        }
        calls.add('info:fresh');
        return http.Response('{}', 200);
      });
      final server = _server(
        token: jsonEncode({'userId': 'user-1', 'token': 'tok-dead'}),
        password: 'hunter2',
      );
      final service = JellyfinService.create(client: client);

      final ok = await service.ping(server);

      expect(ok, isTrue);
      expect(calls, ['info:dead', 'auth:{"Username":"demo","Pw":"hunter2"}', 'info:fresh']);
      final credential = await NetworkCredentialStore.instance.require(server);
      final decoded = jsonDecode(credential.secret) as Map<String, dynamic>;
      expect(decoded['token'], 'tok-fresh');
      expect(credential.password, 'hunter2');
      expect(server.token, isNull);
    });

    test('ping stays false on 401 when no password is stored', () async {
      var infoCalls = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/Users/AuthenticateByName') {
          fail('must not attempt re-auth without a stored password');
        }
        infoCalls++;
        return http.Response('', 401);
      });
      final service = JellyfinService.create(client: client);

      final ok = await service.ping(_server(
        token: jsonEncode({'userId': 'user-1', 'token': 'tok-dead'}),
      ));

      expect(ok, isFalse);
      expect(infoCalls, 1);
    });

    test('ping stays false when the password exchange is rejected', () async {
      var infoCalls = 0;
      var authCalls = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/Users/AuthenticateByName') {
          authCalls++;
          return http.Response('', 401);
        }
        infoCalls++;
        return http.Response('', 401);
      });
      final service = JellyfinService.create(client: client);

      final ok = await service.ping(_server(
        token: jsonEncode({'userId': 'user-1', 'token': 'tok-dead'}),
        password: 'wrong-pass',
      ));

      expect(ok, isFalse);
      // One dead-token call, one rejected exchange, no retry after failure.
      expect(infoCalls, 1);
      expect(authCalls, 1);
    });
  });

  test('changing the endpoint cannot reuse a bound token or password', () async {
    final service = JellyfinService.create(client: MockClient((_) async {
      fail('a credential bound to another endpoint must never be sent');
    }));
    final server = _server(
      token: jsonEncode({'userId': 'user-1', 'token': 'tok-xyz'}),
      password: 'hunter2',
    )..baseUrl = 'https://other.example.com';

    expect(await service.ping(server), isFalse);
  });

  test('playlist inventory rejects a shrinking total between pages', () async {
    final offsets = <String?>[];
    final service = JellyfinService.create(client: MockClient((request) async {
      final offset = request.url.queryParameters['StartIndex'];
      offsets.add(offset);
      return http.Response(jsonEncode({
        'Items': offset == '0' ? [{'Id': 'p1', 'Name': 'First'}] : [],
        'TotalRecordCount': offset == '0' ? 2 : 1,
      }), 200);
    }));

    await expectLater(
      service.getPlaylists(
        _server(token: jsonEncode({'userId': 'user-1', 'token': 'tok-xyz'})),
      ),
      throwsA(isA<NetworkSyncFailure>().having(
        (failure) => failure.code, 'code', NetworkSyncFailureCode.invalidResponse,
      )),
    );
    expect(offsets, ['0', '1']);
  });

  test('Emby creation and rename use the Emby API', () async {
    SharedPreferences.setMockInitialValues({});
    final calls = <(String, String)>[];
    const item = {
      'Id': 'p1',
      'Type': 'Playlist',
      'Name': 'First',
      'Overview': 'Keep this description',
      'LockData': true,
    };
    final service = JellyfinService.create(client: MockClient((request) async {
      final call = (request.method, request.url.path);
      calls.add(call);
      switch (call) {
        case ('GET', '/system/Info'):
          return http.Response('{"ProductName":"Emby Server"}', 200);
        case ('POST', '/Playlists'):
          expect(request.body, isEmpty);
          expect(request.url.queryParameters, {
            'Name': 'First',
            'Ids': 'a,b',
            'MediaType': 'Audio',
          });
          return http.Response('{"Id":"p1"}', 200);
        case ('GET', '/Users/user-1/Items/p1'):
          return http.Response(jsonEncode(item), 200);
        case ('POST', '/Items/p1'):
          expect(jsonDecode(request.body), {...item, 'Name': 'Renamed'});
          return http.Response('', 204);
        default:
          fail('Unexpected request: $call');
      }
    }));
    final server = _server(
      token: jsonEncode({'userId': 'user-1', 'token': 'tok-xyz'}),
    );

    expect(await service.createPlaylist(server, 'First', songIds: ['a', 'b']), 'p1');
    await service.updatePlaylistName(server, 'p1', 'Renamed', expectedName: 'First');
    expect(calls, [
      ('GET', '/system/Info'),
      ('POST', '/Playlists'),
      ('GET', '/Users/user-1/Items/p1'),
      ('POST', '/Items/p1'),
    ]);
  });
}
