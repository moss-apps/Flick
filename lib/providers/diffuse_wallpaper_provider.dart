import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/services/diffuse_wallpaper_service.dart';

/// Whether an installed Diffuse build can supply rendered wallpaper frames.
///
/// Auto-disposed so reopening settings re-checks after an install or removal.
final diffuseWallpaperAvailableProvider = FutureProvider.autoDispose<bool>(
  (ref) => DiffuseWallpaperService.isAvailable(),
);
