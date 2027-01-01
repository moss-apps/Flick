import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/github_release_service.dart';

Map<String, dynamic> _apk(String name, {int size = 1024, String? url}) {
  return {
    'name': name,
    'size': size,
    'browser_download_url': url ?? 'https://example.com/$name',
  };
}

Map<String, dynamic> _release({
  required String tag,
  bool prerelease = false,
  bool draft = false,
  List<Map<String, dynamic>>? assets,
  String? name,
  String body = '',
}) {
  return {
    'tag_name': tag,
    'name': name ?? tag,
    'body': body,
    'html_url': 'https://github.com/moss-apps/Flick/releases/tag/$tag',
    'prerelease': prerelease,
    'draft': draft,
    'assets': assets ?? [_apk('flick_$tag-release-official-full.apk')],
  };
}

void main() {
  group('SemVer', () {
    test('parses tags with v prefixes and optional components', () {
      expect(SemVer.tryParse('v1.2.3-beta.4')?.toString(), '1.2.3-beta.4');
      expect(SemVer.tryParse('1.2')?.toString(), '1.2.0');
      expect(SemVer.tryParse('1')?.toString(), '1.0.0');
      expect(SemVer.tryParse('1.2.3+build.7')?.toString(), '1.2.3');
      expect(SemVer.tryParse('release-1.2.3'), isNull);
    });

    test('orders numeric prerelease identifiers numerically', () {
      final beta9 = SemVer.tryParse('0.23.3-beta.9')!;
      final beta10 = SemVer.tryParse('0.23.3-beta.10')!;
      expect(beta10.compareTo(beta9), greaterThan(0));
      expect(beta9.compareTo(beta10), lessThan(0));
    });

    test('orders prereleases before their stable version', () {
      final beta = SemVer.tryParse('0.23.3-beta.5')!;
      final stable = SemVer.tryParse('0.23.3')!;
      expect(beta.compareTo(stable), lessThan(0));
      expect(stable.compareTo(beta), greaterThan(0));
    });

    test('orders alphanumeric identifiers after numeric ones', () {
      final numeric = SemVer.tryParse('1.0.0-1')!;
      final word = SemVer.tryParse('1.0.0-alpha')!;
      expect(word.compareTo(numeric), greaterThan(0));
    });
  });

  group('GitHubReleaseService.selectUpdates', () {
    test(
      'treats semver betas as pre-releases even when GitHub flag is off',
      () {
        final updates = GitHubReleaseService.selectUpdates([
          _release(tag: '0.23.3-beta.6'),
        ], '0.23.3-beta.5');

        expect(updates.stable, isNull);
        expect(updates.beta?.version, '0.23.3-beta.6');
        expect(updates.beta?.isPrerelease, isTrue);
      },
    );

    test('treats GitHub prerelease flag as a pre-release', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.24.0', prerelease: true),
      ], '0.23.3-beta.5');

      expect(updates.stable, isNull);
      expect(updates.beta?.version, '0.24.0');
      expect(updates.beta?.isPrerelease, isTrue);
    });

    test('ignores releases without an APK asset', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.24.0', assets: const []),
        _release(tag: '0.24.0', assets: [_apk('flick_0.24.0.apk.sha1')]),
      ], '0.23.3');

      expect(updates.hasUpdates, isFalse);
    });

    test('falls back to an older release that has an APK', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.25.0', assets: const []),
        _release(tag: '0.24.0'),
      ], '0.23.3');

      expect(updates.stable?.version, '0.24.0');
    });

    test('does not offer equal or older versions', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.23.3'),
        _release(tag: '0.23.2'),
      ], '0.23.3');

      expect(updates.hasUpdates, isFalse);
    });

    test('skips draft releases', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.24.0', draft: true),
      ], '0.23.3');

      expect(updates.hasUpdates, isFalse);
    });

    test('selects the newest stable and beta independently', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.23.2'),
        _release(tag: '0.24.0'),
        _release(tag: '0.23.3-beta.5'),
        _release(tag: '0.23.3-beta.6'),
      ], '0.23.3-beta.5');

      expect(updates.stable?.version, '0.24.0');
      expect(updates.beta?.version, '0.23.3-beta.6');
    });

    test('prefers the full APK when several are attached', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(
          tag: '0.24.0',
          assets: [
            _apk('flick_0.24.0-release-official-lite.apk'),
            _apk('flick_0.24.0-release-official-full.apk'),
          ],
        ),
      ], '0.23.3');

      expect(
        updates.stable?.downloadUrl,
        'https://example.com/flick_0.24.0-release-official-full.apk',
      );
    });

    List<Map<String, dynamic>> splitAssets() => [
      _apk('flick_0.24.0-official-full-universal.apk'),
      _apk('flick_0.24.0-official-arm64-v8a.apk'),
    ];

    test('selects the prepared 0.25.0-beta.1 GitHub APK names', () {
      final assets = [
        _apk('flick_0.25.0-beta.1-official-arm64-v8a.apk'),
        _apk('flick_0.25.0-beta.1-official-full-universal.apk'),
      ];

      final arm64 = GitHubReleaseService.selectUpdates(
        [_release(tag: '0.25.0-beta.1', assets: assets)],
        '0.24.0',
        supportedAbis: {'arm64-v8a'},
      );
      expect(
        arm64.beta?.downloadUrl,
        'https://example.com/flick_0.25.0-beta.1-official-arm64-v8a.apk',
      );

      for (final abis in [
        {'armeabi-v7a'},
        {'x86_64'},
        <String>{},
      ]) {
        final fallback = GitHubReleaseService.selectUpdates(
          [_release(tag: '0.25.0-beta.1', assets: assets)],
          '0.24.0',
          supportedAbis: abis,
        );
        expect(
          fallback.beta?.downloadUrl,
          'https://example.com/flick_0.25.0-beta.1-official-full-universal.apk',
        );
      }
    });

    test('prefers the arm64 APK on arm64 devices regardless of order', () {
      for (final assets in [splitAssets(), splitAssets().reversed.toList()]) {
        final updates = GitHubReleaseService.selectUpdates(
          [_release(tag: '0.24.0', assets: assets)],
          '0.23.3',
          supportedAbis: {'arm64-v8a', 'armeabi-v7a', 'armeabi'},
        );

        expect(
          updates.stable?.downloadUrl,
          'https://example.com/flick_0.24.0-official-arm64-v8a.apk',
        );
      }
    });

    test('falls back to the universal APK when arm64 is missing', () {
      final updates = GitHubReleaseService.selectUpdates(
        [
          _release(
            tag: '0.24.0',
            assets: [_apk('flick_0.24.0-official-full-universal.apk')],
          ),
        ],
        '0.23.3',
        supportedAbis: {'arm64-v8a'},
      );

      expect(
        updates.stable?.downloadUrl,
        'https://example.com/flick_0.24.0-official-full-universal.apk',
      );
    });

    test('uses the universal APK on non-arm64 devices', () {
      final updates = GitHubReleaseService.selectUpdates(
        [_release(tag: '0.24.0', assets: splitAssets().reversed.toList())],
        '0.23.3',
        supportedAbis: {'x86_64', 'armeabi-v7a'},
      );

      expect(
        updates.stable?.downloadUrl,
        'https://example.com/flick_0.24.0-official-full-universal.apk',
      );
    });

    test('uses the universal APK when ABI detection fails', () {
      final updates = GitHubReleaseService.selectUpdates([
        _release(tag: '0.24.0', assets: splitAssets()),
      ], '0.23.3');

      expect(
        updates.stable?.downloadUrl,
        'https://example.com/flick_0.24.0-official-full-universal.apk',
      );
    });

    test('keeps legacy single full APKs selectable', () {
      final updates = GitHubReleaseService.selectUpdates(
        [
          _release(
            tag: '0.24.0',
            assets: [_apk('flick_0.24.0-release-official-full.apk')],
          ),
        ],
        '0.23.3',
        supportedAbis: {'arm64-v8a'},
      );

      expect(
        updates.stable?.downloadUrl,
        'https://example.com/flick_0.24.0-release-official-full.apk',
      );
    });

    test('does not offer arm64-only releases to unsupported devices', () {
      final updates = GitHubReleaseService.selectUpdates(
        [
          _release(
            tag: '0.24.0',
            assets: [_apk('flick_0.24.0-official-arm64-v8a.apk')],
          ),
        ],
        '0.23.3',
        supportedAbis: {'armeabi-v7a'},
      );

      expect(updates.hasUpdates, isFalse);
      expect(updates.stable, isNull);
    });
  });

  group('GitHubReleaseService.selectCanaryUpdate', () {
    Map<String, dynamic> canaryRelease({
      String version = '0.25.0-canary.3',
      bool draft = false,
      bool includeCommit = true,
      List<Map<String, dynamic>>? assets,
      String? name = 'Flick Nightly',
      String? sha256,
      int? versionCode,
      String? rawBody,
    }) {
      final body = rawBody ?? [
        'Nightly notes',
        '<!-- flick-canary-version: $version -->',
        if (versionCode != null)
          '<!-- flick-canary-version-code: $versionCode -->',
        if (sha256 != null) '<!-- flick-canary-sha256: $sha256 -->',
        if (includeCommit) '<!-- flick-canary-commit: abcdef123456 -->',
      ].join('\n');
      return _release(
        tag: 'canary',
        name: name,
        body: body,
        draft: draft,
        prerelease: true,
        assets: assets ?? [_apk('flick-nightly-arm64.apk')],
      );
    }

    test('parses the version marker and strips markers from notes', () {
      final release = GitHubReleaseService.selectCanaryUpdate(
        canaryRelease(),
        '0.25.0-canary.2',
        supportedAbis: {'arm64-v8a'},
      );

      expect(release, isNotNull);
      expect(release?.version, '0.25.0-canary.3');
      expect(release?.notes, 'Nightly notes');
      expect(release?.title, 'Flick Nightly');
      expect(release?.isPrerelease, isTrue);
      expect(
        release?.downloadUrl,
        'https://example.com/flick-nightly-arm64.apk',
      );
      expect(
        release?.releaseUrl,
        'https://github.com/moss-apps/Flick/releases/tag/canary',
      );
      expect(release?.sha256, isNull);
      expect(release?.versionCode, isNull);
      expect(release?.isDirectInstallable, isFalse);
    });

    test('parses direct-install metadata and strips its markers', () {
      const digest =
          'ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789';
      final release = GitHubReleaseService.selectCanaryUpdate(
        canaryRelease(
          sha256: digest,
          versionCode: 1123,
          version: '0.25.0-canary.123',
        ),
        '0.25.0-canary.122',
        supportedAbis: {'arm64-v8a'},
      );

      expect(release, isNotNull);
      expect(release?.sha256, digest.toLowerCase());
      expect(release?.versionCode, 1123);
      expect(release?.isDirectInstallable, isTrue);
      expect(release?.notes, 'Nightly notes');
    });

    test('requires both metadata markers for direct install', () {
      const digest =
          'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

      AppRelease? releaseWith({
        String? sha256,
        int? versionCode,
      }) {
        return GitHubReleaseService.selectCanaryUpdate(
          canaryRelease(
            version: '0.25.0-canary.123',
            sha256: sha256,
            versionCode: versionCode,
          ),
          '0.25.0-canary.122',
          supportedAbis: {'arm64-v8a'},
        );
      }

      final missingDigest = releaseWith(versionCode: 1123);
      final missingVersionCode = releaseWith(sha256: digest);
      final invalidDigest = releaseWith(
        sha256: 'not-a-digest',
        versionCode: 1123,
      );
      final zeroVersionCode = releaseWith(sha256: digest, versionCode: 0);

      expect(missingDigest?.sha256, isNull);
      expect(missingDigest?.versionCode, 1123);
      expect(missingDigest?.isDirectInstallable, isFalse);
      expect(missingVersionCode?.sha256, digest);
      expect(missingVersionCode?.versionCode, isNull);
      expect(missingVersionCode?.isDirectInstallable, isFalse);
      expect(invalidDigest?.sha256, isNull);
      expect(invalidDigest?.isDirectInstallable, isFalse);
      expect(zeroVersionCode?.versionCode, isNull);
      expect(zeroVersionCode?.isDirectInstallable, isFalse);
    });

    test('ignores drafts, equal or older builds, and missing APKs', () {
      expect(
        GitHubReleaseService.selectCanaryUpdate(
          canaryRelease(draft: true),
          '0.25.0-canary.2',
          supportedAbis: {'arm64-v8a'},
        ),
        isNull,
      );
      expect(
        GitHubReleaseService.selectCanaryUpdate(
          canaryRelease(version: '0.25.0-canary.2'),
          '0.25.0-canary.2',
          supportedAbis: {'arm64-v8a'},
        ),
        isNull,
      );
      expect(
        GitHubReleaseService.selectCanaryUpdate(
          canaryRelease(assets: const []),
          '0.25.0-canary.2',
          supportedAbis: {'arm64-v8a'},
        ),
        isNull,
      );
    });

    test('requires an arm64 device for the arm64-only canary APK', () {
      expect(
        GitHubReleaseService.selectCanaryUpdate(
          canaryRelease(),
          '0.25.0-canary.2',
          supportedAbis: {'armeabi-v7a'},
        ),
        isNull,
      );
      expect(
        GitHubReleaseService.selectCanaryUpdate(
          canaryRelease(),
          '0.25.0-canary.2',
        ),
        isNull,
      );
    });

    test('regular release selection ignores the fixed canary tag', () {
      final updates = GitHubReleaseService.selectUpdates(
        [canaryRelease()],
        '0.25.0-canary.2',
        supportedAbis: {'arm64-v8a'},
      );

      expect(updates.hasUpdates, isFalse);
    });
  });
}
