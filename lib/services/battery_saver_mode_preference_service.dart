import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/models/battery_saver_mode.dart';

class BatterySaverModePreferenceService {
  static const _key = 'battery_saver_mode';

  Future<BatterySaverMode> getMode() async {
    final prefs = await SharedPreferences.getInstance();
    return BatterySaverModeX.fromStorageValue(prefs.getString(_key));
  }

  Future<void> setMode(BatterySaverMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.storageValue);
  }
}
