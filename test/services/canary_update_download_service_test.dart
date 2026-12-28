import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/canary_update_download_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;

String _sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp(
      'flick_canary_download_test_',
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Directory updateDir() => Directory(p.join(tempDir.path, 'flick_updates'));

  CanaryUpdateDownloadService serviceWith(
    Future<http.StreamedResponse> Function(http.BaseRequest, http.ByteStream)
    handler,
  ) {
    return CanaryUpdateDownloadService(
      clientFactory: () => MockClient.streaming(handler),
      temporaryDirectoryProvider: () async => tempDir,
    );
  }

  test('streams, reports progress, and verifies the SHA-256 digest', () async {
    final payload = utf8.encode('fake nightly apk contents');
    final chunks = [payload.sublist(0, 7), payload.sublist(7)];
    final progress = <List<int?>>[];
    final uri = Uri.parse('https://example.com/flick-nightly-arm64.apk');

    await updateDir().create(recursive: true);
    final stale = File(p.join(updateDir().path, 'stale.txt'));
    await stale.writeAsString('stale');

    final service = serviceWith((request, _) async {
      expect(request.method, 'GET');
      expect(request.url, uri);
      expect(request.headers['User-Agent'], 'FlickPlayer');
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable(chunks),
        200,
        contentLength: payload.length,
      );
    });

    final path = await service.download(
      uri: uri,
      expectedSha256: _sha256Hex(payload),
      onProgress: (received, total) => progress.add([received, total]),
    );

    expect(path, p.join(updateDir().path, 'flick-nightly.apk'));
    expect(await File(path).readAsBytes(), payload);
    expect(File('$path.part').existsSync(), isFalse);
    expect(stale.existsSync(), isFalse);
    expect(progress, [
      [7, payload.length],
      [payload.length, payload.length],
    ]);
  });

  test('rejects a download whose SHA-256 does not match', () async {
    final payload = utf8.encode('tampered apk');
    final service = serviceWith(
      (_, _) async => http.StreamedResponse(
        Stream.value(payload),
        200,
        contentLength: payload.length,
      ),
    );

    await expectLater(
      service.download(
        uri: Uri.parse('https://example.com/flick-nightly-arm64.apk'),
        expectedSha256: '0' * 64,
        onProgress: (_, _) {},
      ),
      throwsA(
        isA<CanaryDownloadException>().having(
          (error) => error.verificationFailed,
          'verificationFailed',
          isTrue,
        ),
      ),
    );

    expect(updateDir().existsSync(), isTrue);
    expect(updateDir().listSync(), isEmpty);
  });

  test('reports HTTP errors and leaves no partial file', () async {
    final service = serviceWith(
      (_, _) async => http.StreamedResponse(const Stream.empty(), 404),
    );

    await expectLater(
      service.download(
        uri: Uri.parse('https://example.com/flick-nightly-arm64.apk'),
        expectedSha256: '0' * 64,
        onProgress: (_, _) {},
      ),
      throwsA(
        isA<CanaryDownloadException>().having(
          (error) => error.verificationFailed,
          'verificationFailed',
          isFalse,
        ),
      ),
    );

    expect(updateDir().listSync(), isEmpty);
  });

  test('cancellation aborts the stream and deletes partial data', () async {
    final controller = StreamController<List<int>>();
    final firstChunk = Completer<void>();
    final service = serviceWith(
      (_, _) async =>
          http.StreamedResponse(controller.stream, 200, contentLength: 100),
    );

    final future = service.download(
      uri: Uri.parse('https://example.com/flick-nightly-arm64.apk'),
      expectedSha256: '0' * 64,
      onProgress: (received, _) {
        if (received > 0 && !firstChunk.isCompleted) {
          firstChunk.complete();
        }
      },
    );

    controller.add(List<int>.filled(10, 1));
    await firstChunk.future;
    service.cancel();

    await expectLater(future, throwsA(isA<CanaryUpdateCancelled>()));
    await controller.close();

    expect(updateDir().listSync(), isEmpty);
  });
}
