import 'music_folder_service.dart';

/// Lightweight discovery fingerprint shared by scan engines.
///
/// This deliberately contains no parsed tags or artwork; it is only what a
/// scan needs to decide whether an existing row can be skipped or must be
/// refreshed detail-by-detail.
class ScanDiscoveryRecord {
  const ScanDiscoveryRecord({
    required this.sourceType,
    required this.location,
    required this.fileSize,
    required this.lastModified,
    this.volumeId,
    this.mediaStoreId,
  });

  final String sourceType;
  final String? volumeId;
  final String location;
  final int fileSize;
  final int lastModified;
  final String? mediaStoreId;

  factory ScanDiscoveryRecord.fromAudioFileInfo(
    AudioFileInfo file, {
    required String sourceType,
    String? volumeId,
  }) {
    final location = (file.filePath != null && file.filePath!.isNotEmpty)
        ? file.filePath!
        : file.uri;
    return ScanDiscoveryRecord(
      sourceType: sourceType,
      volumeId: volumeId,
      location: location,
      fileSize: file.size,
      lastModified: file.lastModified,
      mediaStoreId: _mediaStoreIdFromUri(file.uri),
    );
  }

  static String? _mediaStoreIdFromUri(String uri) {
    if (!uri.startsWith('content://media/')) return null;
    final id = uri.substring(uri.lastIndexOf('/') + 1);
    return id.isEmpty ? null : id;
  }

  /// True when the cheap discovery fields match the persisted identity.
  bool matchesStoredFingerprint({
    required int storedFileSize,
    required int? storedLastModified,
  }) {
    return fileSize == storedFileSize && lastModified == storedLastModified;
  }
}
