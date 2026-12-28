/// A semantic version parsed from a GitHub release tag.
class SemVer implements Comparable<SemVer> {
  const SemVer({
    required this.major,
    required this.minor,
    required this.patch,
    this.prerelease = const [],
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> prerelease;

  bool get isPrerelease => prerelease.isNotEmpty;

  static SemVer? tryParse(String input) {
    var value = input.trim();
    if (value.startsWith('v') || value.startsWith('V')) {
      value = value.substring(1);
    }

    final buildIndex = value.indexOf('+');
    if (buildIndex >= 0) {
      value = value.substring(0, buildIndex);
    }

    var prereleaseParts = const <String>[];
    final prereleaseIndex = value.indexOf('-');
    if (prereleaseIndex >= 0) {
      prereleaseParts = value
          .substring(prereleaseIndex + 1)
          .split('.')
          .where((part) => part.isNotEmpty)
          .toList(growable: false);
      value = value.substring(0, prereleaseIndex);
    }

    final parts = value.split('.');
    if (parts.isEmpty || parts.length > 3) return null;

    final numbers = <int>[];
    for (final part in parts) {
      if (part.isEmpty || int.tryParse(part) == null) return null;
      numbers.add(int.parse(part));
    }
    while (numbers.length < 3) {
      numbers.add(0);
    }

    return SemVer(
      major: numbers[0],
      minor: numbers[1],
      patch: numbers[2],
      prerelease: prereleaseParts,
    );
  }

  @override
  int compareTo(SemVer other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    if (prerelease.isEmpty && other.prerelease.isEmpty) return 0;
    if (prerelease.isEmpty) return 1;
    if (other.prerelease.isEmpty) return -1;

    final length = prerelease.length < other.prerelease.length
        ? prerelease.length
        : other.prerelease.length;
    for (var i = 0; i < length; i++) {
      final left = prerelease[i];
      final right = other.prerelease[i];
      final leftNumber = int.tryParse(left);
      final rightNumber = int.tryParse(right);
      if (leftNumber != null && rightNumber != null) {
        final result = leftNumber.compareTo(rightNumber);
        if (result != 0) return result;
        continue;
      }
      if (leftNumber != null) return -1;
      if (rightNumber != null) return 1;
      final result = left.compareTo(right);
      if (result != 0) return result;
    }
    return prerelease.length.compareTo(other.prerelease.length);
  }

  @override
  String toString() {
    final base = '$major.$minor.$patch';
    if (prerelease.isEmpty) return base;
    return '$base-${prerelease.join('.')}';
  }
}

/// An installable Flick build offered by GitHub.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.title,
    required this.notes,
    required this.releaseUrl,
    required this.downloadUrl,
    required this.isPrerelease,
    this.sha256,
    this.versionCode,
  });

  final String version;
  final String title;
  final String notes;
  final String releaseUrl;
  final String downloadUrl;
  final bool isPrerelease;

  /// SHA-256 of [downloadUrl], published in the release body for canary
  /// builds that can self-update through Android's package installer.
  final String? sha256;

  /// Android versionCode of [downloadUrl], published in the release body.
  final int? versionCode;

  /// Whether the update has enough metadata to download, verify, and hand to
  /// the system package installer. Older canary releases fall back to opening
  /// the GitHub release in a browser.
  bool get isDirectInstallable => sha256 != null && versionCode != null;
}

/// The newest eligible stable and pre-release builds.
class LatestReleaseUpdates {
  const LatestReleaseUpdates({this.stable, this.beta});

  final AppRelease? stable;
  final AppRelease? beta;

  bool get hasUpdates => stable != null || beta != null;
}

class GitHubReleaseService {
  static const String releasesUri =
      'https://api.github.com/repos/moss-apps/Flick/releases?per_page=100';
  static const String canaryReleaseUri =
      'https://api.github.com/repos/moss-apps/Flick/releases/tags/canary';
  static const String _releaseTagUrl =
      'https://github.com/moss-apps/Flick/releases/tag';

  static final RegExp _canaryVersionMarker = RegExp(
    r'<!--\s*flick-canary-version:\s*([^\s>]+)\s*-->',
  );
  static final RegExp _canaryMarker = RegExp(
    r'<!--\s*flick-canary-[a-z0-9-]+:\s*[^\s>]+\s*-->',
  );
  static final RegExp _canarySha256Marker = RegExp(
    r'<!--\s*flick-canary-sha256:\s*([0-9a-fA-F]{64})\s*-->',
  );
  static final RegExp _canaryVersionCodeMarker = RegExp(
    r'<!--\s*flick-canary-version-code:\s*([0-9]+)\s*-->',
  );

  /// Picks the newest stable and pre-release builds newer than
  /// [currentVersion]. Releases without an attached APK are ignored.
  ///
  /// When [supportedAbis] is supplied, arm64-capable devices prefer the
  /// arm64-only APK and everything else falls back to the universal APK. A
  /// null or empty set is treated like an unknown ABI and selects only the
  /// universal APK.
  static LatestReleaseUpdates selectUpdates(
    List<dynamic> releases,
    String currentVersion, {
    Set<String>? supportedAbis,
  }) {
    final current = SemVer.tryParse(currentVersion);
    if (current == null) return const LatestReleaseUpdates();

    AppRelease? stable;
    AppRelease? beta;
    SemVer? stableVersion;
    SemVer? betaVersion;

    for (final entry in releases) {
      if (entry is! Map) continue;
      final release = Map<String, dynamic>.from(entry);
      if (release['draft'] == true) continue;

      final tag = release['tag_name'];
      if (tag is! String) continue;
      final version = SemVer.tryParse(tag);
      if (version == null || version.compareTo(current) <= 0) continue;

      final asset = _selectApkAsset(release['assets'], supportedAbis);
      if (asset == null) continue;

      final isPrerelease =
          release['prerelease'] == true || version.isPrerelease;
      final name = release['name'];
      final body = release['body'];
      final htmlUrl = release['html_url'];
      final normalizedVersion = version.toString();

      final appRelease = AppRelease(
        version: normalizedVersion,
        title: name is String && name.trim().isNotEmpty
            ? name.trim()
            : normalizedVersion,
        notes: body is String ? body : '',
        releaseUrl: htmlUrl is String && htmlUrl.isNotEmpty
            ? htmlUrl
            : '$_releaseTagUrl/$tag',
        downloadUrl: asset['browser_download_url'] as String,
        isPrerelease: isPrerelease,
      );

      if (isPrerelease) {
        if (betaVersion == null || version.compareTo(betaVersion) > 0) {
          beta = appRelease;
          betaVersion = version;
        }
      } else if (stableVersion == null ||
          version.compareTo(stableVersion) > 0) {
        stable = appRelease;
        stableVersion = version;
      }
    }

    return LatestReleaseUpdates(stable: stable, beta: beta);
  }

  /// Selects the rolling canary build from the `canary` release endpoint.
  ///
  /// The release tag is fixed (`canary`), so the build version is read from
  /// the `flick-canary-version` HTML marker in the release body. Returns null
  /// for drafts, builds that are not newer than [currentVersion], or releases
  /// without an APK usable by [supportedAbis].
  static AppRelease? selectCanaryUpdate(
    dynamic rawRelease,
    String currentVersion, {
    Set<String>? supportedAbis,
  }) {
    if (rawRelease is! Map) return null;
    final release = Map<String, dynamic>.from(rawRelease);
    if (release['draft'] == true) return null;

    final body = release['body'];
    String? rawVersion;
    if (body is String) {
      rawVersion = _canaryVersionMarker.firstMatch(body)?.group(1);
    }
    if (rawVersion == null) {
      final tag = release['tag_name'];
      if (tag is String) rawVersion = tag;
    }
    if (rawVersion == null) return null;

    final version = SemVer.tryParse(rawVersion);
    final current = SemVer.tryParse(currentVersion);
    if (version == null ||
        current == null ||
        version.compareTo(current) <= 0) {
      return null;
    }

    final asset = _selectApkAsset(release['assets'], supportedAbis);
    if (asset == null) return null;

    final normalizedVersion = version.toString();
    final name = release['name'];
    final htmlUrl = release['html_url'];
    final notes = body is String
        ? body.replaceAll(_canaryMarker, '').trim()
        : '';

    String? sha256;
    int? versionCode;
    if (body is String) {
      sha256 = _canarySha256Marker
          .firstMatch(body)
          ?.group(1)
          ?.toLowerCase();
      final rawVersionCode = _canaryVersionCodeMarker
          .firstMatch(body)
          ?.group(1);
      if (rawVersionCode != null) {
        final parsed = int.tryParse(rawVersionCode);
        if (parsed != null && parsed > 0) versionCode = parsed;
      }
    }

    return AppRelease(
      version: normalizedVersion,
      title: name is String && name.trim().isNotEmpty
          ? name.trim()
          : normalizedVersion,
      notes: notes,
      releaseUrl: htmlUrl is String && htmlUrl.isNotEmpty
          ? htmlUrl
          : '$_releaseTagUrl/canary',
      downloadUrl: asset['browser_download_url'] as String,
      isPrerelease: true,
      sha256: sha256,
      versionCode: versionCode,
    );
  }

  static Map<String, dynamic>? _selectApkAsset(
    dynamic assets,
    Set<String>? supportedAbis,
  ) {
    if (assets is! List) return null;

    final candidates = <Map<String, dynamic>>[];
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is! String || !name.toLowerCase().endsWith('.apk')) continue;
      if (url is! String || url.isEmpty) continue;
      final size = asset['size'];
      if (size is num && size <= 0) continue;
      candidates.add(Map<String, dynamic>.from(asset));
    }

    if (candidates.isEmpty) return null;

    final arm64Candidates = candidates
        .where((asset) => _isArm64OnlyName(asset['name'] as String))
        .toList();
    final universalCandidates = candidates.where((asset) {
      final name = asset['name'] as String;
      return !_isArm64OnlyName(name) && _isUniversalOrFullName(name);
    }).toList();

    final arm64Device =
        supportedAbis != null &&
        supportedAbis.any((abi) {
          final normalized = abi.toLowerCase();
          return normalized == 'arm64-v8a' || normalized == 'aarch64';
        });

    if (arm64Device) {
      final arm64 = _pickDeterministic(arm64Candidates);
      if (arm64 != null) return arm64;
      final universal = _pickUniversal(universalCandidates);
      if (universal != null) return universal;
    } else {
      final universal = _pickUniversal(universalCandidates);
      if (universal != null) return universal;
      // A release that only ships an explicit arm64-only APK must not be
      // offered to devices (or callers) that cannot use it.
      if (arm64Candidates.isNotEmpty) return null;
    }

    if (supportedAbis == null || supportedAbis.isEmpty) return null;
    return _pickDeterministic(candidates);
  }

  static Map<String, dynamic>? _pickUniversal(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.isEmpty) return null;
    final sorted = [...candidates]
      ..sort((a, b) {
        final aName = (a['name'] as String).toLowerCase();
        final bName = (b['name'] as String).toLowerCase();
        final aFull = aName.contains('full') ? 0 : 1;
        final bFull = bName.contains('full') ? 0 : 1;
        final byKind = aFull.compareTo(bFull);
        return byKind != 0 ? byKind : aName.compareTo(bName);
      });
    return sorted.first;
  }

  static Map<String, dynamic>? _pickDeterministic(
    List<Map<String, dynamic>> candidates,
  ) {
    if (candidates.isEmpty) return null;
    final sorted = [...candidates]
      ..sort(
        (a, b) => (a['name'] as String).toLowerCase().compareTo(
          (b['name'] as String).toLowerCase(),
        ),
      );
    return sorted.first;
  }

  static bool _isArm64OnlyName(String name) {
    final lower = name.toLowerCase();
    return lower.contains('arm64') || lower.contains('aarch64');
  }

  static bool _isUniversalOrFullName(String name) {
    final lower = name.toLowerCase();
    return lower.contains('universal') || lower.contains('full');
  }
}
