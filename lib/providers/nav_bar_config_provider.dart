import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/models/nav_bar_config.dart';

class NavBarConfigNotifier extends Notifier<NavBarConfig> {
  static const _buttonsKey = 'nav_bar_buttons';
  static const _hiddenKey = 'nav_bar_hidden';
  static const _sizeKey = 'nav_bar_size';
  static const _spacingKey = 'nav_bar_spacing';
  static const _iconSizeKey = 'nav_bar_icon_size';
  static const _showLabelsKey = 'nav_bar_show_labels';
  static const _widthFractionKey = 'nav_bar_width_fraction';
  static const _startupTabKey = 'nav_bar_startup_tab';

  bool _initialized = false;
  late Future<void> _ready;

  /// Completes once the persisted navigation config has been loaded.
  Future<void> get ready => _ready;

  @override
  NavBarConfig build() {
    if (!_initialized) {
      _initialized = true;
      _ready = Future<void>.microtask(_load);
    }
    return NavBarConfig.defaultConfig;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;

    final buttonsStr = prefs.getString(_buttonsKey);
    final savedButtons = buttonsStr != null
        ? _parseButtons(buttonsStr)
        : const <NavBarButton>[];
    final buttons = savedButtons.isEmpty
        ? NavBarConfig.defaultButtons
        : savedButtons;

    final hiddenStr = prefs.getString(_hiddenKey);
    final hidden = hiddenStr != null
        ? _parseButtonSet(hiddenStr)
        : <NavBarButton>{};

    NavBarButton? startupTab;
    final startupName = prefs.getString(_startupTabKey);
    if (startupName != null) {
      try {
        final parsed = NavBarButton.values.byName(startupName);
        if (buttons.contains(parsed)) startupTab = parsed;
      } catch (_) {}
    }

    state = NavBarConfig(
      enabledButtons: buttons,
      hidden: hidden,
      barSizeFactor: prefs.getDouble(_sizeKey) ?? 1.0,
      buttonSpacingFactor: prefs.getDouble(_spacingKey) ?? 1.0,
      iconSizeFactor: prefs.getDouble(_iconSizeKey) ?? 1.0,
      showLabels:
          prefs.getBool(_showLabelsKey) ??
          NavBarConfig.defaultConfig.showLabels,
      widthFraction: (prefs.getDouble(_widthFractionKey) ?? 1.0).clamp(
        0.7,
        1.0,
      ),
      startupTab: startupTab,
    );

    // Freeze the resolved layout on first run so a later default change does
    // not replace a user's bar after an app update. Saved configs are never
    // rewritten here.
    if (buttonsStr == null) {
      await _persist();
    }
  }

  /// Mutations must wait for the saved config to load first. Otherwise a
  /// change made during startup would operate on the default state and then
  /// persist it over the user's saved layout.
  Future<bool> _readyForMutation() async {
    await _ready;
    return ref.mounted;
  }

  List<NavBarButton> _parseButtons(String raw) {
    final result = <NavBarButton>[];
    for (final name in raw.split(',')) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      try {
        result.add(NavBarButton.values.byName(trimmed));
      } catch (_) {}
    }
    return result;
  }

  Set<NavBarButton> _parseButtonSet(String raw) {
    final result = <NavBarButton>{};
    for (final name in raw.split(',')) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      try {
        result.add(NavBarButton.values.byName(trimmed));
      } catch (_) {}
    }
    return result;
  }

  String _serializeButtons(List<NavBarButton> buttons) {
    return buttons.map((b) => b.name).join(',');
  }

  String _serializeButtonSet(Set<NavBarButton> buttons) {
    return buttons.map((b) => b.name).join(',');
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_buttonsKey, _serializeButtons(state.enabledButtons));
    await prefs.setString(_hiddenKey, _serializeButtonSet(state.hidden));
    await prefs.setDouble(_sizeKey, state.barSizeFactor);
    await prefs.setDouble(_spacingKey, state.buttonSpacingFactor);
    await prefs.setDouble(_iconSizeKey, state.iconSizeFactor);
    await prefs.setBool(_showLabelsKey, state.showLabels);
    await prefs.setDouble(_widthFractionKey, state.widthFraction);
    final startupTab = state.startupTab;
    if (startupTab == null) {
      await prefs.remove(_startupTabKey);
    } else {
      await prefs.setString(_startupTabKey, startupTab.name);
    }
  }

  Future<void> setEnabledButtons(List<NavBarButton> buttons) async {
    if (buttons.isEmpty) return;
    if (!await _readyForMutation()) return;
    if (_buttonsEqual(state.enabledButtons, buttons)) return;
    final startupTab = state.startupTab;
    state = state.copyWith(
      enabledButtons: buttons,
      startupTab: startupTab != null && !buttons.contains(startupTab)
          ? null
          : startupTab,
    );
    await _persist();
  }

  Future<void> toggleButton(NavBarButton button) async {
    if (!await _readyForMutation()) return;
    final updated = List<NavBarButton>.from(state.enabledButtons);
    var startupTab = state.startupTab;
    if (updated.contains(button)) {
      if (updated.length == 1) return;
      updated.remove(button);
      if (startupTab == button) startupTab = null;
    } else {
      updated.add(button);
    }
    state = state.copyWith(enabledButtons: updated, startupTab: startupTab);
    await _persist();
  }

  Future<void> setStartupTab(NavBarButton? button) async {
    if (!await _readyForMutation()) return;
    if (button != null && !state.enabledButtons.contains(button)) return;
    if (state.startupTab == button) return;
    state = state.copyWith(startupTab: button);
    await _persist();
  }

  Future<void> toggleHidden(NavBarButton button) async {
    if (!await _readyForMutation()) return;
    final updated = Set<NavBarButton>.from(state.hidden);
    if (updated.contains(button)) {
      updated.remove(button);
    } else {
      updated.add(button);
    }
    state = state.copyWith(hidden: updated);
    await _persist();
  }

  Future<void> reorderButtons(int oldIndex, int newIndex) async {
    if (!await _readyForMutation()) return;
    state = state.reorder(oldIndex, newIndex);
    await _persist();
  }

  Future<void> setBarSizeFactor(double value) async {
    if (!await _readyForMutation()) return;
    if (state.barSizeFactor == value) return;
    state = state.copyWith(barSizeFactor: value);
    await _persist();
  }

  Future<void> setButtonSpacingFactor(double value) async {
    if (!await _readyForMutation()) return;
    if (state.buttonSpacingFactor == value) return;
    state = state.copyWith(buttonSpacingFactor: value);
    await _persist();
  }

  Future<void> setIconSizeFactor(double value) async {
    if (!await _readyForMutation()) return;
    if (state.iconSizeFactor == value) return;
    state = state.copyWith(iconSizeFactor: value);
    await _persist();
  }

  Future<void> setShowLabels(bool value) async {
    if (!await _readyForMutation()) return;
    if (state.showLabels == value) return;
    state = state.copyWith(showLabels: value);
    await _persist();
  }

  Future<void> setWidthFraction(double value) async {
    final clamped = value.clamp(0.7, 1.0);
    if (!await _readyForMutation()) return;
    if (state.widthFraction == clamped) return;
    state = state.copyWith(widthFraction: clamped);
    await _persist();
  }

  Future<void> reset() async {
    if (!await _readyForMutation()) return;
    state = NavBarConfig.defaultConfig;
    await _persist();
  }

  bool _buttonsEqual(List<NavBarButton> a, List<NavBarButton> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

final navBarConfigProvider =
    NotifierProvider<NavBarConfigNotifier, NavBarConfig>(
      NavBarConfigNotifier.new,
    );

/// Resolves once the saved navigation layout is available, before the main
/// shell chooses its initial tab.
final navBarConfigReadyProvider = FutureProvider<void>((ref) async {
  await ref.read(navBarConfigProvider.notifier).ready;
});
