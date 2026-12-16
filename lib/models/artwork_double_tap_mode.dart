enum ArtworkDoubleTapMode {
  // Preserve the stored gesture choice from the previous artwork interaction.
  toggleCd('toggle_vinyl'),
  navigateTracks('navigate_tracks');

  const ArtworkDoubleTapMode(this.storageValue);

  final String storageValue;

  static ArtworkDoubleTapMode fromStorage(String? value) {
    for (final mode in values) {
      if (mode.storageValue == value) return mode;
    }
    return toggleCd;
  }
}
