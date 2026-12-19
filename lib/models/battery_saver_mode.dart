enum BatterySaverMode { followSystem, alwaysOn, off }

extension BatterySaverModeX on BatterySaverMode {
  String get storageValue {
    switch (this) {
      case BatterySaverMode.followSystem:
        return 'follow_system';
      case BatterySaverMode.alwaysOn:
        return 'always_on';
      case BatterySaverMode.off:
        return 'off';
    }
  }

  static BatterySaverMode fromStorageValue(String? value) {
    switch (value) {
      case 'always_on':
        return BatterySaverMode.alwaysOn;
      case 'off':
        return BatterySaverMode.off;
      case 'follow_system':
      default:
        return BatterySaverMode.followSystem;
    }
  }
}
