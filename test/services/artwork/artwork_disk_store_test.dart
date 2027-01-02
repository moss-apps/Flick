import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flick/services/artwork/artwork_disk_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late ArtworkDiskStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('flick-artwork-test-');
    store = ArtworkDiskStore(directoryProvider: () async => tempDir);
  });

  tearDown(() async {
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  test(
    'stores identical bytes at one canonical content-addressed path',
    () async {
      final bytes = Uint8List.fromList(List.generate(64, (i) => i));
      final first = await store.store(bytes);
      final second = await store.store(bytes.toList());

      expect(first, second);
      expect(
        ArtworkDiskStore.v4DigestOf(first),
        ArtworkDiskStore.md5Hex(bytes),
      );
      final files = tempDir.listSync().whereType<File>().toList();
      expect(files, hasLength(1));
      expect(await files.single.readAsBytes(), bytes);
    },
  );

  test('concurrent stores of the same digest dedup to one file', () async {
    final bytes = Uint8List.fromList(List.filled(32, 7));
    final paths = await Future.wait(
      List.generate(8, (_) => store.store(bytes)),
    );
    expect(paths.toSet(), hasLength(1));
    expect(
      tempDir.listSync().whereType<File>().where(
        (file) =>
            !ArtworkDiskStore.isTempName(ArtworkDiskStore.nameOf(file.path)),
      ),
      hasLength(1),
    );
  });

  test('store repairs a same-size corrupt canonical file atomically', () async {
    const bytes = [1, 2, 3];
    final path = await store.store(bytes);
    await File(path).writeAsBytes([9, 9, 9]);
    final repaired = await store.store(bytes);

    expect(repaired, path);
    expect(await File(path).readAsBytes(), bytes);
    expect(
      tempDir.listSync().where(
        (entity) =>
            entity is File &&
            ArtworkDiskStore.isTempName(ArtworkDiskStore.nameOf(entity.path)),
      ),
      isEmpty,
    );
  });

  test(
    'clear removes managed files and temps but keeps foreign files',
    () async {
      final managed = await store.store([1, 2, 3]);
      final oldLegacy =
          '${tempDir.path}/${ArtworkDiskStore.v3Prefix}'
          'e:${'a' * 32}:${'b' * 32}';
      await File(oldLegacy).writeAsBytes([4, 5]);
      final foreign = File('${tempDir.path}/cover.jpg');
      await foreign.writeAsBytes([6, 7, 8]);
      final staleTemp = File(
        '${tempDir.path}/${ArtworkDiskStore.tempPrefix}old',
      );
      await staleTemp.writeAsBytes([9]);

      final result = await store.clear();

      expect(result.hasFailures, isFalse);
      expect(result.deletedFiles, 3);
      expect(await File(managed).exists(), isFalse);
      expect(await File(oldLegacy).exists(), isFalse);
      expect(await staleTemp.exists(), isFalse);
      expect(await foreign.exists(), isTrue);
    },
  );

  test('an inaccessible cache is not reported as empty or cleared', () async {
    final unavailable = ArtworkDiskStore(
      directoryProvider: () async => throw const FileSystemException('busy'),
    );

    expect((await unavailable.measure()).isReliable, isFalse);
    expect((await unavailable.clear()).hasFailures, isTrue);
  });

  test(
    'clear cancels a pending write and preserves a newer same-digest write',
    () async {
      final entered = Completer<void>();
      final directory = Completer<Directory>();
      final queued = ArtworkDiskStore(
        directoryProvider: () {
          if (!entered.isCompleted) entered.complete();
          return directory.future;
        },
      );
      const bytes = [1, 2, 3];
      final staleGeneration = queued.clearGeneration;
      final pending = expectLater(
        queued.store(bytes),
        throwsA(isA<ArtworkWriteCancelledException>()),
      );
      await entered.future;

      final cleared = queued.clear();
      final newer = queued.store(bytes);
      final stale = expectLater(
        queued.store(bytes, expectedGeneration: staleGeneration),
        throwsA(isA<ArtworkWriteCancelledException>()),
      );
      directory.complete(tempDir);

      await pending;
      await stale;
      expect((await cleared).hasFailures, isFalse);
      expect(await File(await newer).readAsBytes(), bytes);
      expect((await queued.measure()).files, 1);
    },
  );

  test('measure reports actual bytes and files', () async {
    final bytes = Uint8List.fromList(List.filled(100, 1));
    await store.store(bytes);
    final usage = await store.measure();
    expect(usage.isReliable, isTrue);
    expect(usage.files, 1);
    expect(usage.bytes, 100);
  });

  test(
    'a store captured before clear is cancelled instead of repopulating',
    () async {
      final generation = store.clearGeneration;
      await store.clear();

      await expectLater(
        store.store([1, 2, 3], expectedGeneration: generation),
        throwsA(isA<ArtworkWriteCancelledException>()),
      );
      expect(
        tempDir.listSync().whereType<File>().where(
          (file) => ArtworkDiskStore.isManagedName(
            ArtworkDiskStore.nameOf(file.path),
          ),
        ),
        isEmpty,
      );
    },
  );

  test('measure ignores foreign files and active temp files', () async {
    final managed = await store.store([1, 2, 3]);
    final foreign = File('${tempDir.path}/cover.jpg');
    await foreign.writeAsBytes(List.filled(500, 9));
    final staleTemp = File('${tempDir.path}/${ArtworkDiskStore.tempPrefix}old');
    await staleTemp.writeAsBytes(List.filled(20, 7));

    final staleUsage = await store.measure();
    expect(staleUsage.files, 2);
    expect(staleUsage.bytes, 3 + 20);

    await staleTemp.delete();
    final usage = await store.measure();
    expect(usage.files, 1);
    expect(usage.bytes, await File(managed).length());
  });

  test('classifies managed, v3, and v4 names', () {
    final v3 = '${ArtworkDiskStore.v3Prefix}e:${'a' * 32}:${'b' * 32}';
    expect(ArtworkDiskStore.isManagedPath('/cache/$v3'), isTrue);
    expect(ArtworkDiskStore.isLossyLegacyPath('/cache/$v3'), isFalse);
    expect(
      ArtworkDiskStore.isLossyLegacyPath('/cache/embedded-artwork:v1:abc'),
      isTrue,
    );
    expect(ArtworkDiskStore.parseV3Key(v3)?.digest, 'b' * 32);
    expect(
      ArtworkDiskStore.isV4Path('/cache/${ArtworkDiskStore.v4Name('c' * 32)}'),
      isTrue,
    );
    expect(ArtworkDiskStore.isManagedPath('/cache/cover.jpg'), isFalse);
  });
}
