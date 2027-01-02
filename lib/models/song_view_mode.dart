/// Song library display mode used across Songs UI and persistence.
enum SongViewMode { orbit, list, grid }

extension SongViewModeX on SongViewMode {
  String get storageValue {
    switch (this) {
      case SongViewMode.orbit:
        return 'orbit';
      case SongViewMode.list:
        return 'list';
      case SongViewMode.grid:
        return 'grid';
    }
  }

  static SongViewMode fromStorageValue(String? value) {
    switch (value) {
      case 'list':
        return SongViewMode.list;
      case 'grid':
        return SongViewMode.grid;
      case 'orbit':
      default:
        return SongViewMode.orbit;
    }
  }
}
