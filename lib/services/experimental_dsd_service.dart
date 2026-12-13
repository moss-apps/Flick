import 'package:shared_preferences/shared_preferences.dart';

/// Remembers which experimental DSD resolutions the listener has acknowledged.
///
/// DSD1024 (45.2 MHz) and DSD2048 (90.3 MHz) are recognised and decoded, but
/// playback at those rates has no hardware observation on record. The warning
/// is remembered per resolution so a listener who accepted DSD1024 is not
/// asked again for it, while DSD2048 keeps its own acknowledgment.
class ExperimentalDsdService {
  static const _keyPrefix = 'experimental_dsd_acknowledged_';

  String _keyFor(String tier) => '$_keyPrefix${tier.toLowerCase()}';

  Future<bool> isAcknowledged(String tier) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyFor(tier)) ?? false;
  }

  Future<void> acknowledge(String tier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyFor(tier), true);
  }

  /// Restores the first-play warning for [tier].
  Future<void> reset(String tier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(tier));
  }
}
