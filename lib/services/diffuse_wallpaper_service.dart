import 'package:flutter/services.dart';

/// Availability and transport for Diffuse's optional wallpaper output.
class DiffuseWallpaperService {
  DiffuseWallpaperService._();

  static const channel = MethodChannel('com.mossapps.flick/diffuse_wallpaper');

  /// True when an installed Diffuse build exports the renderer service.
  ///
  /// The original store build does not provide this service, so checking the
  /// package alone would advertise an option that cannot produce frames.
  static Future<bool> isAvailable() async {
    try {
      return await channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
