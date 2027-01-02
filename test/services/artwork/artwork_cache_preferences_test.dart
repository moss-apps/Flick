import 'package:flick/services/artwork/artwork_cache_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ArtworkCachePreferencesService.invalidateCache();
  });

  test('defaults to 512 MiB and smart loading', () async {
    final service = ArtworkCachePreferencesService();
    expect(await service.getMaxCacheBytes(), kArtworkCacheDefaultMaxBytes);
    expect(await service.getLoadingMode(), ArtworkLoadingMode.smart);
  });

  test('persists cap and loading mode across cache invalidation', () async {
    final service = ArtworkCachePreferencesService();
    expect(await service.setMaxCacheBytes(kArtworkCacheUnlimited), isTrue);
    expect(
      await service.setLoadingMode(ArtworkLoadingMode.fullLibrary),
      isTrue,
    );
    ArtworkCachePreferencesService.invalidateCache();

    final fresh = ArtworkCachePreferencesService();
    expect(await fresh.getMaxCacheBytes(), kArtworkCacheUnlimited);
    expect(await fresh.getLoadingMode(), ArtworkLoadingMode.fullLibrary);
  });
}
