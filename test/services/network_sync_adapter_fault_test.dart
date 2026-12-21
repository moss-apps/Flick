import 'dart:convert';

import 'package:flick/data/entities/network_server_entity.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/retry_policy.dart';
import 'package:flick/services/sources/jellyfin_service.dart';
import 'package:flick/services/sources/smb_service.dart';
import 'package:flick/services/sources/subsonic_service.dart';
import 'package:flick/services/sources/upnp_service.dart';
import 'package:flick/services/sources/webdav_service.dart';
import 'package:flick/src/rust/api/smb_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'network_credential_fixture.dart';

NetworkSyncContext _context(
  NetworkServerEntity server,
  List<NetworkSongObservation> observations, {
  bool hasUnobserved = false,
}) {
  return NetworkSyncContext(
    server: server,
    generation: 1,
    mode: NetworkSyncMode.full,
    isDirect: false,
    retryPolicy: NetworkSyncRetryPolicy(maxRetries: 0),
    writeSongsCallback: (batch) async => observations.addAll(batch),
    hasUnobservedExistingSongsCallback: () async => hasUnobserved,
  );
}

NetworkServerEntity _subsonicServer() {
  final server = NetworkServerEntity()
    ..id = 7
    ..label = 'Test'
    ..protocol = 'subsonic'
    ..baseUrl = 'https://music.example.com/subsonic'
    ..username = 'demo';
  return withCredential(server, 'c19b2d:26719a1196d2a940705a59634eb18eab');
}

http.Response _subsonicJson(Map<String, dynamic> body) {
  return http.Response(
    jsonEncode({
      'subsonic-response': {'status': 'ok', ...body},
    }),
    200,
  );
}

Map<String, dynamic> _song(
  String id, {
  String title = 'Track',
  int size = 1000,
  int duration = 1000,
}) {
  return {
    'id': id,
    'title': title,
    'artist': 'Artist',
    'duration': duration,
    'size': size,
    'bitRate': 320,
    'suffix': 'flac',
  };
}

class _FakeCache extends Fake implements NetworkCacheService {
  @override
  Future<void> remove(int serverId, String remoteId) async {}
}

class _FakeSongRepository extends Fake implements SongRepository {
  @override
  Future<List<SongEntity>> getSongsByRemoteServer(int serverId) async => [];
}

void main() {
  group('Subsonic fault injection', () {
    test('failed album marks run incomplete while importing valid albums',
        () async {
      final server = _subsonicServer();
      final client = MockClient((request) async {
        switch (request.url.pathSegments.last) {
          case 'getAlbumList2.view':
            return _subsonicJson({
              'albumList2': {
                'album': [
                  {'id': 'a1', 'name': 'Good'},
                  {'id': 'a2', 'name': 'Broken'},
                ],
              },
            });
          case 'getAlbum.view':
            if (request.url.queryParameters['id'] == 'a2') {
              return http.Response('server error', 500);
            }
            return _subsonicJson({
              'album': {
                'name': 'Good',
                'song': [_song('s1'), _song('s2')],
              },
            });
          case 'getPlaylists.view':
            return _subsonicJson({'playlists': {}});
          default:
            return http.Response('unexpected', 404);
        }
      });
      final service = SubsonicService.create(client: client);
      final observations = <NetworkSongObservation>[];
      final ctx = _context(server, observations);

      final progress = await service
          .syncLibrary(server, context: ctx)
          .toList();

      expect(ctx.incomplete, isTrue);
      expect(
        observations.map((o) => o.entity.remoteId),
        containsAll(['s1', 's2']),
      );
      expect(progress.last.isComplete, isFalse);
    });

    test('malformed playlist preserves existing mirrors and stages nothing',
        () async {
      final server = _subsonicServer();
      final client = MockClient((request) async {
        switch (request.url.pathSegments.last) {
          case 'getAlbumList2.view':
            return _subsonicJson({
              'albumList2': {
                'album': [
                  {'id': 'a1', 'name': 'Good'},
                ],
              },
            });
          case 'getAlbum.view':
            return _subsonicJson({
              'album': {
                'name': 'Good',
                'song': [_song('s1')],
              },
            });
          case 'getPlaylists.view':
            return _subsonicJson({
              'playlists': {
                'playlist': [
                  {'id': 'p1', 'name': 'Road'},
                ],
              },
            });
          case 'getPlaylist.view':
            // A missing playlist payload must fail the playlist phase rather
            // than replacing previously mirrored playlists with empty ones.
            return _subsonicJson({});
          default:
            return http.Response('unexpected', 404);
        }
      });
      final service = SubsonicService.create(client: client);
      final observations = <NetworkSongObservation>[];
      final ctx = _context(server, observations);

      await service.syncLibrary(server, context: ctx).toList();

      expect(ctx.incomplete, isTrue);
      expect(ctx.playlistsAuthoritative, isFalse);
      expect(ctx.stagedPlaylists, isEmpty);
      expect(observations.map((o) => o.entity.remoteId), contains('s1'));
    });
  });

  test('WebDAV malformed XML is not treated as an empty directory', () async {
    final server = NetworkServerEntity()
      ..id = 42
      ..label = 'Dav'
      ..protocol = 'webdav'
      ..baseUrl = 'https://dav.example.com/music'
      ..username = 'alice';
    withCredential(server, base64Encode(utf8.encode('secret')));
    final client = MockClient((request) async {
      expect(request.method, 'PROPFIND');
      return http.Response('<d:multistatus><broken', 207);
    });
    final service = WebdavService.create(client: client);
    final observations = <NetworkSongObservation>[];
    final ctx = _context(server, observations);

    await expectLater(
      service.syncLibrary(server, context: ctx).toList(),
      throwsA(anything),
    );
    expect(ctx.incomplete, isTrue);
    expect(observations, isEmpty);
  });

  test('UPnP malformed DIDL fails instead of returning an empty container',
      () async {
    final server = NetworkServerEntity()
      ..id = 51
      ..label = 'Upnp'
      ..protocol = 'upnp'
      ..baseUrl = 'https://upnp.example.com/desc.xml'
      ..username = '';
    const deviceXml = '''<?xml version="1.0"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <device>
    <serviceList>
      <service>
        <serviceType>urn:schemas-upnp-org:service:ContentDirectory:1</serviceType>
        <controlURL>/ctl</controlURL>
      </service>
    </serviceList>
  </device>
</root>''';
    const browseXml = '''<?xml version="1.0"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/">
  <s:Body>
    <u:BrowseResponse xmlns:u="urn:schemas-upnp-org:service:ContentDirectory:1">
      <Result>&lt;DIDL-Lite&gt;&lt;container&gt;</Result>
      <NumberReturned>1</NumberReturned>
      <TotalMatches>1</TotalMatches>
      <UpdateID>1</UpdateID>
    </u:BrowseResponse>
  </s:Body>
</s:Envelope>''';
    final client = MockClient((request) async {
      if (request.method == 'GET') return http.Response(deviceXml, 200);
      return http.Response(browseXml, 200);
    });
    final service = UpnpService.create(client: client);
    final observations = <NetworkSongObservation>[];
    final ctx = _context(server, observations);

    await expectLater(
      service.syncLibrary(server, context: ctx).toList(),
      throwsA(anything),
    );
    expect(ctx.incomplete, isTrue);
    expect(observations, isEmpty);
  });

  test('Jellyfin malformed track imports valid tracks and marks partial',
      () async {
    final server = NetworkServerEntity()
      ..id = 3
      ..label = 'Jf'
      ..protocol = 'jellyfin'
      ..baseUrl = 'https://jf.example.com'
      ..username = 'demo';
    withCredential(
      server,
      jsonEncode({'userId': 'user-1', 'token': 'tok'}),
      password: 'pw',
    );
    final client = MockClient((request) async {
      expect(request.url.path, '/Users/user-1/Items');
      return http.Response(
        jsonEncode({
          'TotalRecordCount': 2,
          'Items': [
            {
              'Id': 't1',
              'Name': 'Valid',
              'RunTimeTicks': 10000000,
              'Artists': ['Artist'],
              'Album': 'Album',
              'AlbumId': 'alb',
              'ProductionYear': 2020,
              'IndexNumber': 1,
              'ParentIndexNumber': 1,
              'MediaSources': [
                {
                  'Bitrate': 320000,
                  'SampleRate': 44100,
                  'Container': 'flac',
                  'Size': 1000,
                  'Etag': 'e1',
                },
              ],
            },
            {'Id': 'bad', 'Name': 'Broken', 'RunTimeTicks': 'not-a-number'},
          ],
        }),
        200,
      );
    });
    final service = JellyfinService.create(client: client);
    final observations = <NetworkSongObservation>[];
    final ctx = _context(server, observations);

    await service.syncLibrary(server, context: ctx).toList();

    expect(ctx.incomplete, isTrue);
    expect(observations.map((o) => o.entity.remoteId), contains('t1'));
  });

  test('SMB skipped marker imports completed directories but is incomplete',
      () async {
    final server = NetworkServerEntity()
      ..id = 9
      ..label = 'Nas'
      ..protocol = 'smb'
      ..baseUrl = 'smb://nas/share'
      ..username = 'user';
    withCredential(server, base64Encode(utf8.encode('pw')));
    Future<void> noopDownload({
      required String host,
      required int port,
      required String share,
      required String path,
      required String user,
      required String pass,
      required String destPath,
    }) async {}
    final service = SmbService.create(
      networkCache: _FakeCache(),
      downloader: ({
        required String host,
        required int port,
        required String share,
        required String path,
        required String user,
        required String pass,
        required String destPath,
      }) async* {},
      lister: ({
        required String host,
        required int port,
        required String share,
        required String user,
        required String pass,
        required String rootPath,
      }) async* {
        yield SmbEntry(
          name: 'a.flac',
          path: '/share/Music/a.flac',
          size: BigInt.from(100),
          isDir: false,
          eventKind: 'entry',
        );
        yield SmbEntry(
          name: 'Music',
          path: '/share/Music',
          size: BigInt.zero,
          isDir: true,
          eventKind: 'directoryComplete',
        );
        yield SmbEntry(
          name: 'Private',
          path: '/share/Private',
          size: BigInt.zero,
          isDir: true,
          eventKind: 'skipped',
        );
        yield SmbEntry(
          name: '',
          path: '',
          size: BigInt.zero,
          isDir: false,
          eventKind: 'done',
        );
      },
      songRepository: _FakeSongRepository(),
    );
    final observations = <NetworkSongObservation>[];
    final ctx = _context(server, observations);

    await service.syncLibrary(server, context: ctx).toList();

    expect(ctx.incomplete, isTrue);
    expect(observations, isNotEmpty);
    expect(noopDownload, isNotNull);
  });
}
