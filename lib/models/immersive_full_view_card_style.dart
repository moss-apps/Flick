import 'package:flick/models/player_layout_profile.dart';

/// Presentation settings for the maximized immersive full-view card.
///
/// This card is deliberately independent from the regular player's metadata
/// customization in [PlayerLayoutProfile]. Only the card size
/// (`immersiveFullViewScale`) comes from the layout profile; title, artist,
/// album, scale, alignment and spacing are resolved here.
class ImmersiveFullViewCardStyle {
  const ImmersiveFullViewCardStyle({
    this.showTitle = true,
    this.showArtist = true,
    this.showAlbum = false,
    this.titleScale = 1.0,
    this.artistScale = 1.0,
    this.albumScale = 1.0,
    this.titleAlignment = PlayerTextAlignment.left,
    this.artistAlignment = PlayerTextAlignment.left,
    this.albumAlignment = PlayerTextAlignment.left,
    this.titleTopSpacing = 0.0,
    this.artistTopSpacing = 0.0,
    this.albumTopSpacing = 0.0,
  });

  static const defaults = ImmersiveFullViewCardStyle();

  final bool showTitle;
  final bool showArtist;
  final bool showAlbum;
  final double titleScale;
  final double artistScale;
  final double albumScale;
  final PlayerTextAlignment titleAlignment;
  final PlayerTextAlignment artistAlignment;
  final PlayerTextAlignment albumAlignment;
  final double titleTopSpacing;
  final double artistTopSpacing;
  final double albumTopSpacing;
}
