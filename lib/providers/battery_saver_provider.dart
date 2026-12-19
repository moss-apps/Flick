import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flick/models/battery_saver_mode.dart';
import 'package:flick/services/battery_saver_mode_preference_service.dart';
import 'package:flick/services/battery_saver_system_service.dart';

final batterySaverModePreferenceServiceProvider =
    Provider<BatterySaverModePreferenceService>((ref) {
      return BatterySaverModePreferenceService();
    });

class BatterySaverModeNotifier extends Notifier<BatterySaverMode> {
  bool _initialized = false;
  bool _loaded = false;
  bool _changedByUser = false;

  @override
  BatterySaverMode build() {
    if (!_initialized) {
      _initialized = true;
      Future<void>.microtask(_loadFromPreferences);
    }
    return BatterySaverMode.followSystem;
  }

  Future<void> _loadFromPreferences() async {
    final mode = await ref
        .read(batterySaverModePreferenceServiceProvider)
        .getMode();
    _loaded = true;
    if (ref.mounted && !_changedByUser && state != mode) {
      state = mode;
    }
  }

  Future<void> setMode(BatterySaverMode mode) async {
    _changedByUser = true;
    if (_loaded && state == mode) return;
    state = mode;
    await ref.read(batterySaverModePreferenceServiceProvider).setMode(mode);
  }
}

final batterySaverModeProvider =
    NotifierProvider<BatterySaverModeNotifier, BatterySaverMode>(
      BatterySaverModeNotifier.new,
    );

final batterySaverSystemServiceProvider = Provider<BatterySaverSystemService>((
  ref,
) {
  return BatterySaverSystemService();
});

final systemBatterySaverProvider = StreamProvider<bool>((ref) {
  return ref.watch(batterySaverSystemServiceProvider).watchPowerSaveMode();
});

final effectiveBatterySaverActiveProvider = Provider<bool>((ref) {
  final mode = ref.watch(batterySaverModeProvider);
  switch (mode) {
    case BatterySaverMode.alwaysOn:
      return true;
    case BatterySaverMode.off:
      return false;
    case BatterySaverMode.followSystem:
      return ref.watch(systemBatterySaverProvider).value ?? false;
  }
});

final adaptiveRenderingPolicyProvider = Provider<AdaptiveRenderingPolicy>((
  ref,
) {
  return AdaptiveRenderingPolicy.fromBatterySaver(
    ref.watch(effectiveBatterySaverActiveProvider),
  );
});
