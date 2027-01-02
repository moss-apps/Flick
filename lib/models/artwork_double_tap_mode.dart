enum ArtworkDoubleTapMode {
  // Preserve the stored gesture choice from the previous artwork interaction.
  toggleCd('toggle_vinyl'),
  navigateTracks('navigate_tracks'),
  seek5Seconds('seek_5_seconds'),
  seek10Seconds('seek_10_seconds');

  const ArtworkDoubleTapMode(this.storageValue);

  final String storageValue;

  /// Relative seek applied to the outer thirds, or null for non-seek modes.
  Duration? get seekInterval => switch (this) {
    seek5Seconds => const Duration(seconds: 5),
    seek10Seconds => const Duration(seconds: 10),
    _ => null,
  };

  static ArtworkDoubleTapMode fromStorage(String? value) {
    for (final mode in values) {
      if (mode.storageValue == value) return mode;
    }
    return toggleCd;
  }
}
