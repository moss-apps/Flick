import 'dart:async';
import 'dart:io';

import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/resumable_download.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late Directory tempDir;
  late NetworkCacheService cache;
  final resource = Uri.parse('http://example.invalid/track.flac');

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('flick_resume_test_');
    cache = NetworkCacheService(rootDirectory: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'resumes a strong-validator partial with 206 and publishes atomically',
    () async {
      const payload = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];
      var call = 0;
      int? seenRange;
      String? seenIfRange;
      Future<String> run() => ResumableAudioDownload.download(
        cache: cache,
        serverId: 1,
        remoteId: 'track',
        resources: [resource],
        extension: 'flac',
        open: (_, {rangeStart, ifRange}) async {
          call++;
          if (call == 1) {
            return http.StreamedResponse(
              () async* {
                yield payload.sublist(0, 4);
                throw const SocketException('link dropped');
              }(),
              200,
              contentLength: payload.length,
              headers: const {'etag': '"rev-1"'},
            );
          }
          seenRange = rangeStart;
          seenIfRange = ifRange;
          return http.StreamedResponse(
            Stream.value(payload.sublist(4)),
            206,
            contentLength: 6,
            headers: const {'etag': '"rev-1"', 'content-range': 'bytes 4-9/10'},
          );
        },
      );

      await expectLater(run(), throwsA(isA<SocketException>()));
      final path = await run();

      expect(call, 2);
      expect(seenRange, 4);
      expect(seenIfRange, '"rev-1"');
      expect(await File(path).readAsBytes(), payload);
      final leftovers = tempDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('.resume'))
          .toList();
      expect(leftovers, isEmpty);
    },
  );

  test(
    'changed representation restarts safely on 200 instead of mixing',
    () async {
      const oldBytes = [1, 1, 1, 1, 1];
      const newBytes = [2, 2, 2, 2, 2, 2];
      var call = 0;
      Future<String> run() => ResumableAudioDownload.download(
        cache: cache,
        serverId: 1,
        remoteId: 'track2',
        resources: [resource],
        open: (_, {rangeStart, ifRange}) async {
          call++;
          if (call == 1) {
            return http.StreamedResponse(
              () async* {
                yield oldBytes.sublist(0, 3);
                throw const SocketException('cut');
              }(),
              200,
              contentLength: oldBytes.length,
              headers: const {'etag': '"old"'},
            );
          }
          expect(rangeStart, 3);
          expect(ifRange, '"old"');
          return http.StreamedResponse(
            Stream.value(newBytes),
            200,
            contentLength: newBytes.length,
            headers: const {'etag': '"new"'},
          );
        },
      );
      await expectLater(run(), throwsA(isA<SocketException>()));
      final path = await run();

      expect(await File(path).readAsBytes(), newBytes);
    },
  );

  test('206 with a changed validator restarts instead of mixing', () async {
    const oldBytes = [1, 1, 1, 1, 1, 1];
    const newBytes = [2, 2, 2, 2, 2, 2];
    var call = 0;
    Future<String> run() => ResumableAudioDownload.download(
      cache: cache,
      serverId: 1,
      remoteId: 'track-etag',
      resources: [resource],
      open: (_, {rangeStart, ifRange}) async {
        call++;
        if (call == 1) {
          return http.StreamedResponse(
            () async* {
              yield oldBytes.sublist(0, 3);
              throw const SocketException('cut');
            }(),
            200,
            contentLength: oldBytes.length,
            headers: const {'etag': '"old"'},
          );
        }
        if (call == 2) {
          expect(rangeStart, 3);
          return http.StreamedResponse(
            Stream.value(newBytes.sublist(3)),
            206,
            contentLength: 3,
            headers: const {'etag': '"new"', 'content-range': 'bytes 3-5/6'},
          );
        }
        expect(rangeStart, isNull);
        return http.StreamedResponse(
          Stream.value(newBytes),
          200,
          contentLength: newBytes.length,
          headers: const {'etag': '"new"'},
        );
      },
    );
    await expectLater(run(), throwsA(isA<SocketException>()));
    final path = await run();
    expect(call, 3);
    expect(await File(path).readAsBytes(), newBytes);
  });

  test('invalid 206 range restarts from zero', () async {
    const bytes = [4, 5, 6, 7];
    var call = 0;
    Future<String> run() => ResumableAudioDownload.download(
      cache: cache,
      serverId: 1,
      remoteId: 'track3',
      resources: [resource],
      open: (_, {rangeStart, ifRange}) async {
        call++;
        if (call == 1) {
          return http.StreamedResponse(
            () async* {
              yield [9, 9];
              throw const SocketException('cut');
            }(),
            200,
            contentLength: 4,
            headers: const {'etag': '"v"'},
          );
        }
        if (call == 2) {
          return http.StreamedResponse(
            Stream.value(bytes),
            206,
            contentLength: 4,
            headers: const {'etag': '"v"', 'content-range': 'bytes 0-3/4'},
          );
        }
        return http.StreamedResponse(
          Stream.value(bytes),
          200,
          contentLength: 4,
          headers: const {'etag': '"v"'},
        );
      },
    );
    await expectLater(run(), throwsA(isA<SocketException>()));
    final path = await run();
    expect(call, 3);
    expect(await File(path).readAsBytes(), bytes);
  });

  test('alternate URL starts at zero even with the same strong ETag', () async {
    final alternate = resource.resolve('alternate.flac');
    const replacement = [9, 8, 7, 6];
    const headers = {'etag': '"shared-tag"'};
    var primaryCalls = 0;
    var alternateCalls = 0;
    Future<String> download() => ResumableAudioDownload.download(
      cache: cache,
      serverId: 1,
      remoteId: 'same-object',
      resources: [resource, alternate],
      open: (uri, {rangeStart, ifRange}) async {
        if (uri == resource) {
          primaryCalls++;
          if (primaryCalls == 1) {
            expect(rangeStart, isNull);
            return http.StreamedResponse(
              () async* {
                yield [1, 2];
                throw const SocketException('connection dropped');
              }(),
              200,
              contentLength: replacement.length,
              headers: headers,
            );
          }
          expect(rangeStart, 2);
          expect(ifRange, '"shared-tag"');
          return http.StreamedResponse(const Stream.empty(), 503);
        }
        alternateCalls++;
        expect(rangeStart, isNull);
        expect(ifRange, isNull);
        return http.StreamedResponse(
          Stream.value(replacement),
          200,
          contentLength: replacement.length,
          headers: headers,
        );
      },
    );

    await expectLater(download(), throwsA(isA<SocketException>()));
    final path = await download();
    expect(primaryCalls, 2);
    expect(alternateCalls, 1);
    expect(await File(path).readAsBytes(), replacement);
  });
}
