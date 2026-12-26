import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';

import 'package:flick/models/update_channel.dart';
import 'package:flick/providers/connectivity_provider.dart';
import 'package:flick/providers/update_check_provider.dart';
import 'package:flick/services/build_info_service.dart';
import 'package:flick/services/github_release_service.dart';

AppRelease _release(String version, {bool isPrerelease = false}) {
  return AppRelease(
    version: version,
    title: version,
    notes: '',
    releaseUrl: 'https://example.com/$version',
    downloadUrl: 'https://example.com/$version.apk',
    isPrerelease: isPrerelease,
  );
}

class _OnlineConnectivity implements Connectivity {
  final StreamController<List<ConnectivityResult>> _controller =
      StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      const [ConnectivityResult.wifi];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;

  Future<void> close() => _controller.close();
}

class _FakeBuildInfoService extends BuildInfoService {
  _FakeBuildInfoService({this.flavor, this.versionName});

  final String? flavor;
  final String? versionName;

  @override
  Future<String?> getBuildFlavor() async => flavor;

  @override
  Future<String?> getVersionName() async => versionName;

  @override
  Future<Set<String>?> getSupportedAbis() async => const {'arm64-v8a'};
}

Future<UpdateCheckState> _waitForChecked(ProviderContainer container) async {
  for (var i = 0; i < 200; i++) {
    await Future<void>.delayed(Duration.zero);
    final state = container.read(updateCheckProvider);
    if (state.hasChecked && !state.isChecking) return state;
  }
  fail('Update check did not complete');
}

void main() {
  const stable = UpdateChannel.stable;
  const beta = UpdateChannel.beta;
  const both = UpdateChannel.both;

  test('UpdateChannel falls back to stable for unknown storage values', () {
    expect(UpdateChannel.fromStorage('beta'), UpdateChannel.beta);
    expect(UpdateChannel.fromStorage('both'), UpdateChannel.both);
    expect(UpdateChannel.fromStorage('unknown'), UpdateChannel.stable);
    expect(UpdateChannel.fromStorage(null), UpdateChannel.stable);
  });

  test('Play Store builds ignore the selected channel', () {
    const state = UpdateCheckState(
      isPlayStoreBuild: true,
      updateAvailable: true,
    );

    expect(state.hasUpdateForChannel(stable), isTrue);
    expect(state.hasUpdateForChannel(beta), isTrue);
    expect(state.hasUpdateForChannel(both), isTrue);
  });

  test('stable and beta releases are offered independently', () {
    final state = UpdateCheckState(
      isPlayStoreBuild: false,
      stableRelease: _release('1.2.3'),
      betaRelease: _release('1.3.0-beta.1', isPrerelease: true),
    );

    expect(state.hasUpdateForChannel(stable), isTrue);
    expect(state.hasUpdateForChannel(beta), isTrue);
    expect(state.hasUpdateForChannel(both), isTrue);
  });

  test('a channel without a matching release has no update', () {
    final state = UpdateCheckState(
      isPlayStoreBuild: false,
      betaRelease: _release('1.3.0-beta.1', isPrerelease: true),
    );

    expect(state.hasUpdateForChannel(stable), isFalse);
    expect(state.hasUpdateForChannel(beta), isTrue);
    expect(state.hasUpdateForChannel(both), isTrue);
  });

  test('releaseForChannel returns the newest release and prefers stable', () {
    final stableRelease = _release('1.2.3');
    final betaRelease = _release('1.3.0-beta.1', isPrerelease: true);
    final state = UpdateCheckState(
      isPlayStoreBuild: false,
      stableRelease: stableRelease,
      betaRelease: betaRelease,
    );

    expect(state.releaseForChannel(stable), same(stableRelease));
    expect(state.releaseForChannel(beta), same(betaRelease));
    expect(state.releaseForChannel(both), same(betaRelease));

    final tiedState = UpdateCheckState(
      isPlayStoreBuild: false,
      stableRelease: stableRelease,
      betaRelease: _release('1.2.3'),
    );
    expect(tiedState.releaseForChannel(both), same(stableRelease));
  });

  test('canary builds ignore the channel and expose the canary release', () {
    final canaryRelease = _release(
      '0.25.0-canary.3',
      isPrerelease: true,
    );
    final state = UpdateCheckState(
      isPlayStoreBuild: false,
      isCanaryBuild: true,
      canaryRelease: canaryRelease,
    );

    expect(state.hasUpdateForChannel(stable), isTrue);
    expect(state.hasUpdateForChannel(beta), isTrue);
    expect(state.hasUpdateForChannel(both), isTrue);
    expect(state.releaseForChannel(stable), same(canaryRelease));
    expect(state.releaseForChannel(beta), same(canaryRelease));
    expect(state.releaseForChannel(both), same(canaryRelease));

    final cleared = state.copyWith(clearCanaryRelease: true);
    expect(cleared.canaryRelease, isNull);
    expect(cleared.hasUpdateForChannel(beta), isFalse);
  });

  group('UpdateCheckNotifier flavor routing', () {
    ProviderContainer createContainer(
      _FakeBuildInfoService buildInfo, {
      required UpdateHttpGet httpGet,
      Future<AppUpdateInfo> Function()? inAppUpdateCheck,
    }) {
      final connectivity = _OnlineConnectivity();
      addTearDown(connectivity.close);
      final container = ProviderContainer(
        overrides: [
          connectivityClientProvider.overrideWithValue(connectivity),
          updateCheckProvider.overrideWith(
            () => UpdateCheckNotifier(
              buildInfoService: buildInfo,
              httpGet: httpGet,
              inAppUpdateCheck:
                  inAppUpdateCheck ??
                  () async => throw PlatformException(code: 'unavailable'),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<UpdateCheckState> runCheck(ProviderContainer container) async {
      container.read(connectivityProvider);
      await Future<void>.delayed(Duration.zero);
      container.read(updateCheckProvider);
      return _waitForChecked(container);
    }

    test('Play builds never fall back to GitHub updates', () async {
      var httpCalls = 0;
      var inAppCalls = 0;
      final container = createContainer(
        _FakeBuildInfoService(flavor: 'play'),
        httpGet: (uri, {headers}) async {
          httpCalls++;
          throw StateError('Play builds must not call GitHub');
        },
        inAppUpdateCheck: () async {
          inAppCalls++;
          throw PlatformException(code: 'updateFailed');
        },
      );

      final state = await runCheck(container);

      expect(inAppCalls, 1);
      expect(httpCalls, 0);
      expect(state.isPlayStoreBuild, isTrue);
      expect(state.isCanaryBuild, isFalse);
      expect(state.updateAvailable, isFalse);
      expect(state.errorMessage, isNotNull);
      expect(state.stableRelease, isNull);
      expect(state.betaRelease, isNull);
      expect(state.canaryRelease, isNull);
    });

    test('unknown flavor stays on the Play update path', () async {
      var httpCalls = 0;
      final container = createContainer(
        _FakeBuildInfoService(flavor: null),
        httpGet: (uri, {headers}) async {
          httpCalls++;
          throw StateError('Unknown flavor must not call GitHub');
        },
      );

      final state = await runCheck(container);

      expect(httpCalls, 0);
      expect(state.isPlayStoreBuild, isTrue);
      expect(state.isCanaryBuild, isFalse);
      expect(state.errorMessage, isNotNull);
    });

    test('full builds check the GitHub releases list', () async {
      final requestedUris = <Uri>[];
      var inAppCalls = 0;
      final body = jsonEncode([
        {
          'tag_name': '0.25.0',
          'name': 'Flick 0.25.0',
          'body': 'Stable notes',
          'html_url': 'https://github.com/moss-apps/Flick/releases/tag/0.25.0',
          'prerelease': false,
          'draft': false,
          'assets': [
            {
              'name': 'flick_0.25.0-official-full-universal.apk',
              'size': 1024,
              'browser_download_url':
                  'https://example.com/flick_0.25.0-official-full-universal.apk',
            },
          ],
        },
      ]);
      final container = createContainer(
        _FakeBuildInfoService(flavor: 'full'),
        httpGet: (uri, {headers}) async {
          requestedUris.add(uri);
          return http.Response(body, 200);
        },
        inAppUpdateCheck: () async {
          inAppCalls++;
          throw StateError('Full builds must not call Play');
        },
      );

      final state = await runCheck(container);

      expect(requestedUris, [Uri.parse(GitHubReleaseService.releasesUri)]);
      expect(inAppCalls, 0);
      expect(state.isPlayStoreBuild, isFalse);
      expect(state.isCanaryBuild, isFalse);
      expect(state.updateAvailable, isTrue);
      expect(state.stableRelease?.version, '0.25.0');
      expect(state.canaryRelease, isNull);
    });

    test('canary builds check only the rolling canary release', () async {
      final requestedUris = <Uri>[];
      var inAppCalls = 0;
      final body = jsonEncode({
        'tag_name': 'canary',
        'name': 'Flick Nightly',
        'body':
            'Nightly notes\n'
            '<!-- flick-canary-version: 0.25.0-canary.3 -->\n'
            '<!-- flick-canary-commit: abcdef123456 -->',
        'html_url': 'https://github.com/moss-apps/Flick/releases/tag/canary',
        'prerelease': true,
        'draft': false,
        'assets': [
          {
            'name': 'flick-nightly-arm64.apk',
            'size': 1024,
            'browser_download_url':
                'https://example.com/flick-nightly-arm64.apk',
          },
        ],
      });
      final container = createContainer(
        _FakeBuildInfoService(
          flavor: 'canary',
          versionName: '0.25.0-canary.2',
        ),
        httpGet: (uri, {headers}) async {
          requestedUris.add(uri);
          return http.Response(body, 200);
        },
        inAppUpdateCheck: () async {
          inAppCalls++;
          throw StateError('Canary builds must not call Play');
        },
      );

      final state = await runCheck(container);

      expect(requestedUris, [Uri.parse(GitHubReleaseService.canaryReleaseUri)]);
      expect(inAppCalls, 0);
      expect(state.isPlayStoreBuild, isFalse);
      expect(state.isCanaryBuild, isTrue);
      expect(state.updateAvailable, isTrue);
      expect(state.canaryRelease?.version, '0.25.0-canary.3');
      expect(state.canaryRelease?.notes, 'Nightly notes');
      expect(state.stableRelease, isNull);
      expect(state.betaRelease, isNull);
    });
  });
}
