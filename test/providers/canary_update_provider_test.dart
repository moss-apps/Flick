import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/providers/canary_update_provider.dart';
import 'package:flick/services/canary_update_platform.dart';

class _FakeCanaryPlatform extends CanaryUpdatePlatform {
  _FakeCanaryPlatform({
    required this.pending,
    required this.canInstall,
    this.installResult = CanaryInstallResult.started,
  });

  final CanaryPendingInstall? pending;
  final bool canInstall;
  final CanaryInstallResult installResult;

  int clearCalls = 0;
  int? installedVersionCode;

  @override
  Future<CanaryPendingInstall?> getPendingInstall() async => pending;

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<void> clearPendingInstall() async {
    clearCalls++;
  }

  @override
  Future<CanaryInstallResult> installApk({
    required String path,
    required String sha256,
    required int versionCode,
    required String versionName,
  }) async {
    installedVersionCode = versionCode;
    return installResult;
  }

  @override
  Stream<CanaryInstallEvent> get statusStream =>
      Stream<CanaryInstallEvent>.empty();
}

Future<CanaryUpdateState> _waitForPhase(
  ProviderContainer container,
  NotifierProvider<CanaryUpdateNotifier, CanaryUpdateState> provider,
  CanaryUpdatePhase phase,
) async {
  for (var i = 0; i < 200; i++) {
    await Future<void>.delayed(Duration.zero);
    final state = container.read(provider);
    if (state.phase == phase) return state;
  }
  fail('Canary update never reached $phase');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pending = CanaryPendingInstall(
    path: '/tmp/flick-pending-test.apk',
    sha256: 'a' * 64,
    versionCode: 1006,
    versionName: '0.25.0-canary.6',
  );

  test(
    'resumes a persisted install after the app restarts with permission',
    () async {
      final platform = _FakeCanaryPlatform(pending: pending, canInstall: true);
      final provider =
          NotifierProvider<CanaryUpdateNotifier, CanaryUpdateState>(
            () => CanaryUpdateNotifier(platform: platform),
          );
      final container = ProviderContainer();

      container.read(provider);
      final state = await _waitForPhase(
        container,
        provider,
        CanaryUpdatePhase.installing,
      );

      expect(state.version, pending.versionName);
      expect(platform.installedVersionCode, pending.versionCode);
      expect(platform.clearCalls, 1);
      container.dispose();
    },
  );

  test(
    'restores permissionRequired when the app restarts without permission',
    () async {
      final platform = _FakeCanaryPlatform(pending: pending, canInstall: false);
      final provider =
          NotifierProvider<CanaryUpdateNotifier, CanaryUpdateState>(
            () => CanaryUpdateNotifier(platform: platform),
          );
      final container = ProviderContainer();

      container.read(provider);
      final state = await _waitForPhase(
        container,
        provider,
        CanaryUpdatePhase.permissionRequired,
      );

      expect(state.version, pending.versionName);
      expect(platform.installedVersionCode, isNull);
      expect(platform.clearCalls, 0);
      container.dispose();
    },
  );
}
