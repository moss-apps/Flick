import 'package:flutter_test/flutter_test.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/local_playback_source_resolver.dart';

Song _song({
  String? filePath = '/storage/emulated/0/Music/Track.flac',
  String? mediaStoreUri,
  String? folderUri,
  String? relativeFolderPath,
}) {
  return Song(
    id: 'track',
    title: 'Track',
    artist: 'Artist',
    duration: const Duration(seconds: 1),
    fileType: 'FLAC',
    filePath: filePath,
    mediaStoreUri: mediaStoreUri,
    folderUri: folderUri,
    relativeFolderPath: relativeFolderPath,
  );
}

void main() {
  const rawPath = '/storage/emulated/0/Music/Track.flac';
  const mediaStoreUri = 'content://media/external/audio/media/42';
  const safUri =
      'content://com.android.externalstorage.documents/tree/primary%3AMusic/document/primary%3AMusic%2FAlbum%2FTrack.flac';

  test('keeps a readable raw path without resolving fallbacks', () async {
    var mediaStoreLookups = 0;
    var safLookups = 0;
    final resolver = LocalPlaybackSourceResolver(
      isAndroid: true,
      probe: (source) async => source == rawPath
          ? LocalPlaybackSourceStatus.readable
          : LocalPlaybackSourceStatus.permissionDenied,
      lookupMediaStoreUri: (path) async {
        mediaStoreLookups++;
        return mediaStoreUri;
      },
      lookupSafUri: (folder, relative, fileName) async {
        safLookups++;
        return safUri;
      },
    );

    final result = await resolver.resolve(
      _song(
        mediaStoreUri: mediaStoreUri,
        folderUri:
            'content://com.android.externalstorage.documents/tree/primary%3AMusic',
        relativeFolderPath: 'Album',
      ),
    );

    expect(result.source, rawPath);
    expect(result.origin, LocalPlaybackSourceOrigin.filePath);
    expect(result.attempts, hasLength(1));
    expect(mediaStoreLookups, 0);
    expect(safLookups, 0);
  });

  test(
    'falls back to the persisted MediaStore URI when the raw path is denied',
    () async {
      final probed = <String>[];
      final resolver = LocalPlaybackSourceResolver(
        isAndroid: true,
        probe: (source) async {
          probed.add(source);
          return source == mediaStoreUri
              ? LocalPlaybackSourceStatus.readable
              : LocalPlaybackSourceStatus.permissionDenied;
        },
        lookupMediaStoreUri: (_) async => fail('should not query MediaStore'),
      );

      final result = await resolver.resolve(
        _song(mediaStoreUri: mediaStoreUri),
      );

      expect(result.source, mediaStoreUri);
      expect(result.origin, LocalPlaybackSourceOrigin.mediaStoreUri);
      expect(probed, [rawPath, mediaStoreUri]);
      expect(result.attempts.map((a) => a.status), [
        LocalPlaybackSourceStatus.permissionDenied,
        LocalPlaybackSourceStatus.readable,
      ]);
    },
  );

  test('resolves a fresh MediaStore URI from the exact raw path', () async {
    final resolver = LocalPlaybackSourceResolver(
      isAndroid: true,
      probe: (source) async => source == mediaStoreUri
          ? LocalPlaybackSourceStatus.readable
          : LocalPlaybackSourceStatus.permissionDenied,
      lookupMediaStoreUri: (path) async {
        expect(path, rawPath);
        return mediaStoreUri;
      },
    );

    final result = await resolver.resolve(_song());

    expect(result.source, mediaStoreUri);
    expect(result.origin, LocalPlaybackSourceOrigin.mediaStoreLookup);
    expect(result.attempts, hasLength(2));
  });

  test(
    'falls back to a SAF document inside the persisted folder grant',
    () async {
      const folderUri =
          'content://com.android.externalstorage.documents/tree/primary%3AMusic';
      final resolver = LocalPlaybackSourceResolver(
        isAndroid: true,
        probe: (source) async => source == safUri
            ? LocalPlaybackSourceStatus.readable
            : LocalPlaybackSourceStatus.permissionDenied,
        lookupMediaStoreUri: (_) async => null,
        lookupSafUri: (folder, relative, fileName) async {
          expect(folder, folderUri);
          expect(relative, 'Album/Disc 1');
          expect(fileName, 'Track.flac');
          return safUri;
        },
      );

      final result = await resolver.resolve(
        _song(folderUri: folderUri, relativeFolderPath: 'Album/Disc 1'),
      );

      expect(result.source, safUri);
      expect(result.origin, LocalPlaybackSourceOrigin.safLookup);
    },
  );

  test(
    'reports a typed permission failure with every attempted source',
    () async {
      final resolver = LocalPlaybackSourceResolver(
        isAndroid: true,
        probe: (_) async => LocalPlaybackSourceStatus.permissionDenied,
        lookupMediaStoreUri: (_) async => null,
      );

      final result = await resolver.resolve(_song());

      expect(result.isResolved, isFalse);
      expect(result.failureReason, LocalPlaybackSourceStatus.permissionDenied);
      expect(
        result.diagnostic,
        'filePath:permissionDenied, mediaStoreLookup:unavailable',
      );
      final exception = PlaybackSourceAccessException(
        songId: 'track',
        title: 'Track',
        status: result.failureReason,
        diagnostic: result.diagnostic,
      );
      expect(exception.toString(), contains('Restore storage access'));
    },
  );

  test(
    'prefers not-found over unavailable when nothing denied access',
    () async {
      final resolver = LocalPlaybackSourceResolver(
        isAndroid: false,
        probe: (_) async => LocalPlaybackSourceStatus.notFound,
      );

      final result = await resolver.resolve(_song());

      expect(result.isResolved, isFalse);
      expect(result.failureReason, LocalPlaybackSourceStatus.notFound);
    },
  );

  test('does not probe duplicate candidates twice', () async {
    var probes = 0;
    final resolver = LocalPlaybackSourceResolver(
      isAndroid: false,
      probe: (_) async {
        probes++;
        return LocalPlaybackSourceStatus.permissionDenied;
      },
    );

    await resolver.resolve(_song(mediaStoreUri: rawPath));

    expect(probes, 1);
  });

  test('skips Android lookups when the platform is not Android', () async {
    var lookups = 0;
    final resolver = LocalPlaybackSourceResolver(
      isAndroid: false,
      probe: (_) async => LocalPlaybackSourceStatus.permissionDenied,
      lookupMediaStoreUri: (_) async {
        lookups++;
        return mediaStoreUri;
      },
    );

    final result = await resolver.resolve(_song());

    expect(result.isResolved, isFalse);
    expect(lookups, 0);
  });

  test('survives probe and lookup exceptions', () async {
    final resolver = LocalPlaybackSourceResolver(
      isAndroid: true,
      probe: (_) async => throw StateError('probe failed'),
      lookupMediaStoreUri: (_) async => throw StateError('lookup failed'),
      lookupSafUri: (_, _, _) async => throw StateError('saf failed'),
    );

    final result = await resolver.resolve(
      _song(
        folderUri:
            'content://com.android.externalstorage.documents/tree/primary%3AMusic',
        relativeFolderPath: 'Album',
      ),
    );

    expect(result.isResolved, isFalse);
    expect(result.failureReason, LocalPlaybackSourceStatus.unavailable);
  });

  test(
    'uses the basename of file URIs and preserves raw special characters',
    () async {
      String? requestedFileName;
      final resolver = LocalPlaybackSourceResolver(
        isAndroid: true,
        probe: (source) async => source == safUri
            ? LocalPlaybackSourceStatus.readable
            : LocalPlaybackSourceStatus.permissionDenied,
        lookupMediaStoreUri: (_) async => null,
        lookupSafUri: (_, _, fileName) async {
          requestedFileName = fileName;
          return safUri;
        },
      );

      await resolver.resolve(
        _song(
          filePath: 'file:///storage/emulated/0/Music/Track%20%231.flac',
          folderUri:
              'content://com.android.externalstorage.documents/tree/primary%3AMusic',
          relativeFolderPath: '',
        ),
      );

      expect(requestedFileName, 'Track #1.flac');
    },
  );

  test('Song keeps mediaStoreUri through copyWith', () {
    final original = _song(mediaStoreUri: mediaStoreUri);

    expect(original.mediaStoreUri, mediaStoreUri);
    expect(original.copyWith(title: 'Renamed').mediaStoreUri, mediaStoreUri);
    expect(original.copyWith(mediaStoreUri: safUri).mediaStoreUri, safUri);
  });
}
