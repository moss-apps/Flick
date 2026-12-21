import 'dart:convert';
import 'dart:io';

import 'package:flick/data/entities/network_server_entity.dart';
import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/sources/smb_failure.dart';
import 'package:flick/services/sources/smb_service.dart';
import 'package:flick/src/rust/api/smb_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'network_credential_fixture.dart';

void main() {
  late Directory root;
  late NetworkCacheService cache;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('smb_browse_test');
    cache = NetworkCacheService(rootDirectory: root, sizeCapBytes: 100);
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  SmbService serviceWith({
    SmbShareLister? shareLister,
    SmbDirectoryLister? directoryLister,
  }) => SmbService.create(
    networkCache: cache,
    downloader:
        ({
          required host,
          required port,
          required share,
          required path,
          required user,
          required pass,
          required destPath,
        }) => const Stream.empty(),
    shareLister: shareLister,
    directoryLister: directoryLister,
  );

  test('listShares forwards connection details and sorts names', () async {
    String? seenHost;
    var seenPort = 0;
    String? seenUser;
    String? seenPass;
    final service = serviceWith(
      shareLister:
          ({
            required host,
            required port,
            required user,
            required pass,
          }) async {
            seenHost = host;
            seenPort = port;
            seenUser = user;
            seenPass = pass;
            return ['Music', 'backups', 'Audio'];
          },
    );

    final shares = await service.listShares(
      host: 'nas.local',
      port: 1445,
      user: 'alice',
      password: 'secret',
    );

    expect(shares, ['Audio', 'backups', 'Music']);
    expect(seenHost, 'nas.local');
    expect(seenPort, 1445);
    expect(seenUser, 'alice');
    expect(seenPass, 'secret');
  });

  test('listDirectories keeps directories only and sorts names', () async {
    String? seenShare;
    String? seenPath;
    final service = serviceWith(
      directoryLister:
          ({
            required host,
            required port,
            required share,
            required path,
            required user,
            required pass,
          }) async {
            seenShare = share;
            seenPath = path;
            return [
              SmbEntry(
                name: 'zebra',
                path: 'Music/zebra',
                size: BigInt.zero,
                isDir: true,
                eventKind: 'entry',
              ),
              SmbEntry(
                name: 'track.flac',
                path: 'Music/track.flac',
                size: BigInt.from(100),
                isDir: false,
                eventKind: 'entry',
              ),
              SmbEntry(
                name: 'Albums',
                path: 'Music/Albums',
                size: BigInt.zero,
                isDir: true,
                eventKind: 'entry',
              ),
            ];
          },
    );

    final entries = await service.listDirectories(
      host: 'nas',
      port: 445,
      share: 'Music',
      path: 'Music',
      user: 'alice',
      password: '',
    );

    expect(entries.map((entry) => entry.name), ['Albums', 'zebra']);
    expect(seenShare, 'Music');
    expect(seenPath, 'Music');
  });

  test('browse failures become privacy-safe typed SMB failures', () async {
    final service = serviceWith(
      shareLister:
          ({
            required host,
            required port,
            required user,
            required pass,
          }) async {
            throw Exception('SMB stage=browse code=denied');
          },
    );

    await expectLater(
      service.listShares(
        host: 'nas',
        port: 445,
        user: 'alice',
        password: 'secret',
      ),
      throwsA(
        isA<SmbFailure>()
            .having((failure) => failure.stage, 'stage', 'browse')
            .having((failure) => failure.code, 'code', 'denied'),
      ),
    );
  });

  test('storedPassword decodes the saved credential secret', () async {
    final server = withCredential(
      NetworkServerEntity()
        ..id = 9
        ..label = 'NAS'
        ..protocol = 'smb'
        ..baseUrl = 'smb://nas/music'
        ..username = 'alice',
      base64Encode(utf8.encode('saved-password')),
    );
    final service = serviceWith();

    expect(await service.storedPassword(server), 'saved-password');
  });
}
