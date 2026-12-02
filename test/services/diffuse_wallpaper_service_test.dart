import 'package:flick/services/diffuse_wallpaper_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.mossapps.flick/diffuse_wallpaper');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('reports availability from the native renderer check', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'isAvailable');
      return true;
    });

    expect(await DiffuseWallpaperService.isAvailable(), isTrue);
  });

  test('returns false when the native check fails or is missing', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'unavailable');
    });

    expect(await DiffuseWallpaperService.isAvailable(), isFalse);

    messenger.setMockMethodCallHandler(channel, null);

    expect(await DiffuseWallpaperService.isAvailable(), isFalse);
  });
}
