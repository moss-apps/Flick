import 'dart:async';
import 'dart:io';

import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/network_transfer_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

http.StreamedResponse _response(
  List<List<int>> chunks, {
  int? contentLength,
  int status = 200,
}) {
  return http.StreamedResponse(
    Stream<List<int>>.fromIterable(chunks),
    status,
    contentLength: contentLength,
  );
}

void main() {
  late Directory root;
  late NetworkCacheService cache;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('network_transfer_test');
    cache = NetworkCacheService(rootDirectory: Directory('${root.path}/cache'));
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('streams response chunks straight to an atomic cache file', () async {
    final first = List<int>.generate(128 * 1024, (i) => i % 251);
    final second = List<int>.generate(64 * 1024, (i) => (i + 7) % 251);
    final progress = <double>[];
    final path = await streamAudioResponseToCache(
      response: _response([
        first,
        second,
      ], contentLength: first.length + second.length),
      cache: cache,
      serverId: 1,
      remoteId: 'track-1',
      extension: 'flac',
      onProgress: (p) {
        final fraction = p.fraction;
        if (fraction != null) progress.add(fraction);
      },
    );

    final bytes = await File(path).readAsBytes();
    expect(bytes.length, first.length + second.length);
    expect(bytes.sublist(0, first.length), first);
    expect(bytes.sublist(first.length), second);
    expect(progress, isNotEmpty);
    expect(progress.last, 1.0);
    expect(await cache.getPath(1, 'track-1', extension: 'flac'), path);

    final leftovers = await Directory(
      '${root.path}/cache/1',
    ).list().where((entry) => entry.path.endsWith('.part')).toList();
    expect(leftovers, isEmpty);
  });

  test(
    'truncated response fails and never publishes a playable file',
    () async {
      await expectLater(
        streamAudioResponseToCache(
          response: _response([
            [1, 2, 3],
          ], contentLength: 10),
          cache: cache,
          serverId: 1,
          remoteId: 'short',
          extension: 'flac',
        ),
        throwsA(isA<NetworkTransferException>()),
      );
      expect(await cache.getPath(1, 'short', extension: 'flac'), isNull);
      final serverDir = Directory('${root.path}/cache/1');
      if (await serverDir.exists()) {
        expect(
          await serverDir
              .list()
              .where((e) => e.path.endsWith('.part'))
              .toList(),
          isEmpty,
        );
      }
    },
  );

  test('partial-content responses are rejected before streaming', () async {
    await expectLater(
      streamAudioResponseToCache(
        response: _response(
          [
            [1, 2, 3, 4],
          ],
          status: 206,
          contentLength: 4,
        ),
        cache: cache,
        serverId: 1,
        remoteId: 'partial',
        extension: 'flac',
      ),
      throwsA(
        isA<NetworkTransferException>().having(
          (e) => e.code,
          'code',
          'unexpected_partial_content',
        ),
      ),
    );
    expect(await cache.getPath(1, 'partial', extension: 'flac'), isNull);
  });

  test(
    'oversized response fails before publishing or buffering more',
    () async {
      await expectLater(
        streamAudioResponseToCache(
          response: _response([
            [1, 2, 3, 4, 5],
          ], contentLength: 4),
          cache: cache,
          serverId: 1,
          remoteId: 'long',
          extension: 'flac',
        ),
        throwsA(isA<NetworkTransferException>()),
      );
      expect(await cache.getPath(1, 'long', extension: 'flac'), isNull);
    },
  );

  test('cancellation deletes staging and leaves no final entry', () async {
    final token = NetworkTransferCancelToken();
    var cancelledOnFirst = false;
    await expectLater(
      streamAudioResponseToCache(
        response: _response([
          List<int>.filled(1024, 1),
          List<int>.filled(1024, 2),
        ], contentLength: 2048),
        cache: cache,
        serverId: 1,
        remoteId: 'cancel',
        extension: 'flac',
        cancelToken: token,
        onProgress: (_) {
          if (!cancelledOnFirst) {
            cancelledOnFirst = true;
            token.cancel();
          }
        },
      ),
      throwsA(isA<NetworkTransferCancelled>()),
    );
    expect(await cache.getPath(1, 'cancel', extension: 'flac'), isNull);
    final serverDir = Directory('${root.path}/cache/1');
    if (await serverDir.exists()) {
      expect(
        await serverDir.list().where((e) => e.path.endsWith('.part')).toList(),
        isEmpty,
      );
    }
  });

  test(
    'concurrent consumers share one physical transfer and progress',
    () async {
      final coordinator = NetworkTransferCoordinator();
      final gate = Completer<String>();
      final progress = <double>[];
      var starts = 0;
      Future<String> start(
        NetworkTransferCancelToken token,
        void Function(NetworkTransferProgress) report,
      ) {
        starts++;
        report(const NetworkTransferProgress(receivedBytes: 1, totalBytes: 2));
        return gate.future;
      }

      final first = coordinator.download(
        serverId: 4,
        remoteId: 'shared',
        durable: false,
        start: start,
        onProgress: (p) {
          final fraction = p.fraction;
          if (fraction != null) progress.add(fraction);
        },
      );
      final second = coordinator.download(
        serverId: 4,
        remoteId: 'shared',
        durable: false,
        start: start,
      );
      expect(starts, 1);
      gate.complete('/tmp/shared.flac');
      final results = await Future.wait([first, second]);
      expect(results, ['/tmp/shared.flac', '/tmp/shared.flac']);
      expect(starts, 1);
      expect(progress, isNotEmpty);
    },
  );
}
