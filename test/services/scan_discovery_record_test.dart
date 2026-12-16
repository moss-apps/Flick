import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/scan_discovery_record.dart';
import 'package:flutter_test/flutter_test.dart';

AudioFileInfo _audioFile({
  String uri = 'content://media/external/audio/media/42',
  String? filePath = '/storage/emulated/0/Music/a.flac',
  int size = 1234,
  int lastModified = 1700000000000,
}) => AudioFileInfo(
  uri: uri,
  name: 'a.flac',
  size: size,
  lastModified: lastModified,
  extension: 'flac',
  filePath: filePath,
);

void main() {
  test('captures cheap location, size, mtime and MediaStore id', () {
    final record = ScanDiscoveryRecord.fromAudioFileInfo(
      _audioFile(),
      sourceType: 'mediastore',
      volumeId: 'external',
    );

    expect(record.sourceType, 'mediastore');
    expect(record.volumeId, 'external');
    expect(record.location, '/storage/emulated/0/Music/a.flac');
    expect(record.fileSize, 1234);
    expect(record.lastModified, 1700000000000);
    expect(record.mediaStoreId, '42');
  });

  test('falls back to URI and parses SAF locations without an id', () {
    final record = ScanDiscoveryRecord.fromAudioFileInfo(
      _audioFile(
        uri: 'content://com.android.externalstorage.documents/tree/primary%3AMusic/document/primary%3AMusic%2Fa.flac',
        filePath: null,
      ),
      sourceType: 'saf',
    );

    expect(
      record.location,
      'content://com.android.externalstorage.documents/tree/primary%3AMusic/document/primary%3AMusic%2Fa.flac',
    );
    expect(record.mediaStoreId, isNull);
  });

  test('fingerprint requires both size and modified time', () {
    final record = ScanDiscoveryRecord.fromAudioFileInfo(
      _audioFile(),
      sourceType: 'mediastore',
    );

    expect(
      record.matchesStoredFingerprint(
        storedFileSize: 1234,
        storedLastModified: 1700000000000,
      ),
      isTrue,
    );
    expect(
      record.matchesStoredFingerprint(
        storedFileSize: 1235,
        storedLastModified: 1700000000000,
      ),
      isFalse,
    );
    expect(
      record.matchesStoredFingerprint(
        storedFileSize: 1234,
        storedLastModified: 1700000000001,
      ),
      isFalse,
    );
    expect(
      record.matchesStoredFingerprint(
        storedFileSize: 1234,
        storedLastModified: null,
      ),
      isFalse,
    );
  });
}
