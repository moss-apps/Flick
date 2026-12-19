import 'dart:async';

import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flick/models/battery_saver_mode.dart';
import 'package:flick/providers/battery_saver_provider.dart';
import 'package:flick/services/battery_saver_mode_preference_service.dart';
import 'package:flick/services/battery_saver_system_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSystemBatterySaverService extends BatterySaverSystemService {
  _FakeSystemBatterySaverService(this.powerSaveMode);

  bool powerSaveMode;
  final controller = StreamController<bool>.broadcast();

  void emit(bool value) {
    powerSaveMode = value;
    controller.add(value);
  }

  @override
  Future<bool> isPowerSaveMode() async => powerSaveMode;

  @override
  Stream<bool> watchPowerSaveMode() {
    return Stream<bool>.multi((listener) {
      listener.add(powerSaveMode);
      final subscription = controller.stream.listen(listener.add);
      listener.onCancel = subscription.cancel;
    });
  }

  void dispose() => controller.close();
}

class _ControlledPreferenceService extends BatterySaverModePreferenceService {
  final Completer<BatterySaverMode> load = Completer<BatterySaverMode>();
  BatterySaverMode? saved;

  @override
  Future<BatterySaverMode> getMode() => load.future;

  @override
  Future<void> setMode(BatterySaverMode mode) async {
    saved = mode;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('mode storage values round-trip and default to follow system', () async {
    for (final mode in BatterySaverMode.values) {
      expect(
        BatterySaverModeX.fromStorageValue(mode.storageValue),
        equals(mode),
      );
    }
    expect(
      BatterySaverModeX.fromStorageValue(null),
      BatterySaverMode.followSystem,
    );
    expect(
      BatterySaverModeX.fromStorageValue('unexpected'),
      BatterySaverMode.followSystem,
    );

    final service = BatterySaverModePreferenceService();
    expect(await service.getMode(), BatterySaverMode.followSystem);
    await service.setMode(BatterySaverMode.alwaysOn);
    expect(await service.getMode(), BatterySaverMode.alwaysOn);
    await service.setMode(BatterySaverMode.off);
    expect(
      await BatterySaverModePreferenceService().getMode(),
      BatterySaverMode.off,
    );
  });

  test('notifier loads persisted mode and keeps quick user changes', () async {
    final prefs = _ControlledPreferenceService();
    final container = ProviderContainer(
      overrides: [
        batterySaverModePreferenceServiceProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(batterySaverModeProvider),
      BatterySaverMode.followSystem,
    );
    await container
        .read(batterySaverModeProvider.notifier)
        .setMode(BatterySaverMode.off);
    expect(prefs.saved, BatterySaverMode.off);

    prefs.load.complete(BatterySaverMode.alwaysOn);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(batterySaverModeProvider), BatterySaverMode.off);

    final loaded = ProviderContainer(
      overrides: [
        batterySaverModePreferenceServiceProvider.overrideWithValue(
          _ControlledPreferenceService()
            ..load.complete(BatterySaverMode.alwaysOn),
        ),
      ],
    );
    addTearDown(loaded.dispose);
    expect(
      loaded.read(batterySaverModeProvider),
      BatterySaverMode.followSystem,
    );
    await Future<void>.delayed(Duration.zero);
    expect(loaded.read(batterySaverModeProvider), BatterySaverMode.alwaysOn);
  });

  test('follow system tracks platform changes and policy updates', () async {
    final system = _FakeSystemBatterySaverService(false);
    final container = ProviderContainer(
      overrides: [batterySaverSystemServiceProvider.overrideWithValue(system)],
    );
    addTearDown(() {
      container.dispose();
      system.dispose();
    });
    final subscription = container.listen(
      adaptiveRenderingPolicyProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);

    expect(container.read(effectiveBatterySaverActiveProvider), isFalse);
    expect(
      container.read(adaptiveRenderingPolicyProvider),
      AdaptiveRenderingPolicy.normal,
    );
    await Future<void>.delayed(Duration.zero);

    system.emit(true);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(effectiveBatterySaverActiveProvider), isTrue);
    final policy = container.read(adaptiveRenderingPolicyProvider);
    expect(policy, AdaptiveRenderingPolicy.fromBatterySaver(true));

    system.emit(false);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(effectiveBatterySaverActiveProvider), isFalse);
    expect(
      container.read(adaptiveRenderingPolicyProvider),
      AdaptiveRenderingPolicy.normal,
    );
  });

  test('always on and off override the system power saver state', () async {
    final system = _FakeSystemBatterySaverService(false);
    final container = ProviderContainer(
      overrides: [batterySaverSystemServiceProvider.overrideWithValue(system)],
    );
    addTearDown(() {
      container.dispose();
      system.dispose();
    });
    final subscription = container.listen(
      effectiveBatterySaverActiveProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);
    final notifier = container.read(batterySaverModeProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.setMode(BatterySaverMode.alwaysOn);
    expect(container.read(effectiveBatterySaverActiveProvider), isTrue);
    system.emit(false);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(effectiveBatterySaverActiveProvider), isTrue);

    system.emit(true);
    await Future<void>.delayed(Duration.zero);
    await notifier.setMode(BatterySaverMode.off);
    expect(container.read(effectiveBatterySaverActiveProvider), isFalse);
    expect(
      container.read(adaptiveRenderingPolicyProvider),
      AdaptiveRenderingPolicy.normal,
    );
  });
}
