import 'package:flutter/material.dart';

/// App-wide switch for decorative outline borders.
///
/// The theme carries this extension so widgets can hide their own decorative
/// borders while keeping functional strokes (focus, selection, dividers,
/// artwork, graphs) untouched.
@immutable
class FlickOutlineTheme extends ThemeExtension<FlickOutlineTheme> {
  const FlickOutlineTheme({required this.enabled});

  final bool enabled;

  @override
  FlickOutlineTheme copyWith({bool? enabled}) {
    return FlickOutlineTheme(enabled: enabled ?? this.enabled);
  }

  @override
  FlickOutlineTheme lerp(FlickOutlineTheme? other, double t) {
    if (other == null) return this;
    return t < 0.5 ? this : other;
  }
}

extension FlickOutlineContext on BuildContext {
  /// Whether decorative outline borders should be painted.
  ///
  /// Falls back to `true` when no [FlickOutlineTheme] is installed, so widgets
  /// used outside [AppTheme] keep their normal appearance.
  bool get showFlickOutlines =>
      Theme.of(this).extension<FlickOutlineTheme>()?.enabled ?? true;

  /// Keeps [color] when outlines are enabled, otherwise makes it transparent.
  ///
  /// The border paint disappears without changing its width, so layout and
  /// hit targets stay exactly where they were.
  Color flickOutlineColor(Color color) {
    return showFlickOutlines ? color : Colors.transparent;
  }

  /// Returns [side] with a transparent color when outlines are disabled.
  BorderSide flickOutlineSide(BorderSide side) {
    return showFlickOutlines ? side : side.copyWith(color: Colors.transparent);
  }

  /// Returns [border] with transparent sides when outlines are disabled.
  Border flickOutlineBorder(Border border) {
    if (showFlickOutlines) return border;
    return Border(
      top: border.top.copyWith(color: Colors.transparent),
      right: border.right.copyWith(color: Colors.transparent),
      bottom: border.bottom.copyWith(color: Colors.transparent),
      left: border.left.copyWith(color: Colors.transparent),
    );
  }
}
