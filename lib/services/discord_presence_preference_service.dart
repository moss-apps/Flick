import 'package:shared_preferences/shared_preferences.dart';

class DiscordPresencePreferenceService {
  static const _key = 'discord_rich_presence_enabled';

  Future<bool> getEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, enabled);
  }
}
