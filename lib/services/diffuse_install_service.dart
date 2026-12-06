import 'package:http/http.dart' as http;

/// Install metadata for Diffuse, the optional renderer behind Fluid backgrounds.
class DiffuseInstallService {
  DiffuseInstallService._();

  static final Uri readmeUri = Uri.parse(
    'https://raw.githubusercontent.com/isaiahscape/diffuse/main/README.md',
  );
  static final Uri readmeBaseUri = Uri.parse(
    'https://raw.githubusercontent.com/isaiahscape/diffuse/main/',
  );
  static final Uri releasesUri = Uri.parse(
    'https://github.com/isaiahscape/diffuse/releases',
  );

  static String? _cachedPosterUrl;

  /// Resolves the poster shown at the top of Diffuse's README.
  ///
  /// The result is cached for the session so opening the install prompt more
  /// than once does not repeat the request.
  static Future<String?> fetchPosterUrl() async {
    final cached = _cachedPosterUrl;
    if (cached != null) return cached;

    try {
      final response = await http
          .get(readmeUri, headers: const {'User-Agent': 'FlickPlayer'})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final posterUrl = parsePosterUrl(response.body, readmeBaseUri);
      _cachedPosterUrl = posterUrl;
      return posterUrl;
    } catch (_) {
      // The prompt still works without a poster when offline.
      return null;
    }
  }

  static final RegExp _imageSource = RegExp(
    '''<img\\b[^>]*?\\bsrc\\s*=\\s*["']([^"']+)["']''',
    caseSensitive: false,
  );

  /// Picks the README's first relative image (the poster), falling back to the
  /// first absolute image when the poster is hosted elsewhere.
  static String? parsePosterUrl(String readme, Uri base) {
    String? absolute;
    for (final match in _imageSource.allMatches(readme)) {
      final source = match.group(1)?.trim();
      if (source == null || source.isEmpty || source.startsWith('data:')) {
        continue;
      }
      final uri = Uri.tryParse(source);
      if (uri == null) continue;
      if (!uri.isAbsolute) return base.resolveUri(uri).toString();
      absolute ??= uri.toString();
    }
    return absolute;
  }
}
