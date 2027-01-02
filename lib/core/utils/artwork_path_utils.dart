const albumArtworkOverridesDirectoryName = 'album_art_overrides';

bool isAlbumArtworkOverridePath(String? path) =>
    path
        ?.replaceAll('\\', '/')
        .contains('/$albumArtworkOverridesDirectoryName/') ??
    false;

/// User-picked artwork survives a rescan; automatic artwork is tied to the
/// source file revision.
bool canCarryArtworkPointer({
  required String? albumArtPath,
  required DateTime? existingLastModified,
  required int? existingFileSize,
  required DateTime? lastModified,
  required int? fileSize,
}) {
  if (albumArtPath == null || albumArtPath.isEmpty) return false;
  return isAlbumArtworkOverridePath(albumArtPath) ||
      (existingLastModified == lastModified &&
          (fileSize == null || existingFileSize == fileSize));
}
