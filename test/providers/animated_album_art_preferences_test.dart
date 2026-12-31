import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/services/app_preferences_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('animated album art defaults off and copies independently', () async {
    const defaults = AppPreferences();
    expect(defaults.animatedAlbumArt, isFalse);
    final service = AppPreferencesService();
    expect((await service.getPreferences()).animatedAlbumArt, isFalse);
    expect(await service.getAnimatedAlbumArt(), isFalse);

    final enabled = defaults.copyWith(animatedAlbumArt: true);
    expect(enabled.animatedAlbumArt, isTrue);
    expect(
      enabled.copyWith(hapticsEnabled: false).animatedAlbumArt,
      isTrue,
    );
    expect(enabled.copyWith(animatedAlbumArt: false).animatedAlbumArt, isFalse);
  });

  test('saved preferences remain authoritative', () async {
    SharedPreferences.setMockInitialValues({'album_animated_art': true});
    final service = AppPreferencesService();
    expect((await service.getPreferences()).animatedAlbumArt, isTrue);
    expect(await service.getAnimatedAlbumArt(), isTrue);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(appPreferencesProvider.notifier);
    await notifier.loaded;
    expect(container.read(appPreferencesProvider).animatedAlbumArt, isTrue);

    SharedPreferences.setMockInitialValues({'album_animated_art': false});
    expect((await service.getPreferences()).animatedAlbumArt, isFalse);
  });

  test('notifier persists toggling without changing global animations', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(appPreferencesProvider.notifier);
    await notifier.loaded;
    expect(container.read(appPreferencesProvider).animatedAlbumArt, isFalse);

    await notifier.setAnimatedAlbumArt(true);
    expect(container.read(appPreferencesProvider).animatedAlbumArt, isTrue);
    var saved = await AppPreferencesService().getPreferences();
    expect(saved.animatedAlbumArt, isTrue);
    expect(saved.animationsEnabled, isTrue);

    await notifier.setAnimatedAlbumArt(false);
    expect(container.read(appPreferencesProvider).animatedAlbumArt, isFalse);
    saved = await AppPreferencesService().getPreferences();
    expect(saved.animatedAlbumArt, isFalse);
    expect(saved.animationsEnabled, isTrue);
  });
}
