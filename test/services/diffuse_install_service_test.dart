import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/diffuse_install_service.dart';

void main() {
  group('DiffuseInstallService.parsePosterUrl', () {
    final base = Uri.parse(
      'https://raw.githubusercontent.com/isaiahscape/diffuse/main/',
    );

    test('prefers the first relative image', () {
      const readme = '''
<p align="center">
  <a href="https://github.com/isaiahscape/diffuse/releases">
    <img src="https://img.shields.io/github/v/release/isaiahscape/diffuse" />
  </a>
</p>
<p align="center">
  <img src="docs/banner.png" alt="Diffuse Live Wallpaper" width="100%" />
</p>
''';

      expect(
        DiffuseInstallService.parsePosterUrl(readme, base),
        'https://raw.githubusercontent.com/isaiahscape/diffuse/main/docs/banner.png',
      );
    });

    test('falls back to the first absolute image', () {
      const readme =
          '<img src="https://example.com/poster.png" alt="Diffuse" />';

      expect(
        DiffuseInstallService.parsePosterUrl(readme, base),
        'https://example.com/poster.png',
      );
    });

    test('ignores data URIs and returns null without images', () {
      const readme = '''
<img src="data:image/png;base64,AAAA" />
<p>No poster here.</p>
''';

      expect(DiffuseInstallService.parsePosterUrl(readme, base), isNull);
    });

    test('exposes the GitHub releases redirect', () {
      expect(
        DiffuseInstallService.releasesUri.toString(),
        'https://github.com/isaiahscape/diffuse/releases',
      );
    });
  });
}
