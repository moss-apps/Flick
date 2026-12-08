import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum NavBarButton {
  menu(0, LucideIcons.layoutGrid),
  songs(1, LucideIcons.music),
  settings(2, LucideIcons.settings),
  albums(3, LucideIcons.disc),
  artists(4, LucideIcons.users),
  folders(5, LucideIcons.folder),
  playlists(6, LucideIcons.listMusic),
  favorites(7, LucideIcons.heart),
  search(8, LucideIcons.search),
  equalizer(9, LucideIcons.slidersHorizontal);

  const NavBarButton(this.pageIndex, this.icon);

  final int pageIndex;
  final IconData icon;
}

const Object _unsetStartupTab = Object();

class NavBarConfig {
  final List<NavBarButton> enabledButtons;
  final Set<NavBarButton> hidden;
  final double barSizeFactor;
  final double buttonSpacingFactor;
  final double iconSizeFactor;
  final bool showLabels;
  final double widthFraction;

  /// Tab to open on launch. `null` means automatic: Songs when available,
  /// otherwise Menu.
  final NavBarButton? startupTab;

  /// Layout used only when no saved navigation config exists. Once a user has
  /// run the app, the resolved layout is persisted so future default changes
  /// cannot silently rewrite their bottom bar.
  static const defaultButtons = [
    NavBarButton.menu,
    NavBarButton.equalizer,
    NavBarButton.songs,
    NavBarButton.settings,
    NavBarButton.search,
  ];

  const NavBarConfig({
    this.enabledButtons = defaultButtons,
    this.hidden = const {},
    this.barSizeFactor = 1.0,
    this.buttonSpacingFactor = 1.0,
    this.iconSizeFactor = 1.0,
    this.showLabels = false,
    this.widthFraction = 1.0,
    this.startupTab,
  });

  static const defaultConfig = NavBarConfig();

  List<NavBarButton> get orderedButtons => enabledButtons;

  bool get hasAllEssential =>
      enabledButtons.contains(NavBarButton.menu) &&
      enabledButtons.contains(NavBarButton.songs) &&
      enabledButtons.contains(NavBarButton.settings);

  List<NavBarButton> get missingEssentials {
    const essential = {NavBarButton.menu, NavBarButton.songs, NavBarButton.settings};
    return essential
        .where((b) => !enabledButtons.contains(b) && !hidden.contains(b))
        .toList()
      ..sort((a, b) => a.pageIndex.compareTo(b.pageIndex));
  }

  NavBarConfig reorder(int oldIndex, int newIndex) {
    final list = List<NavBarButton>.from(enabledButtons);
    if (oldIndex < newIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    return copyWith(enabledButtons: list);
  }

  NavBarConfig copyWith({
    List<NavBarButton>? enabledButtons,
    Set<NavBarButton>? hidden,
    double? barSizeFactor,
    double? buttonSpacingFactor,
    double? iconSizeFactor,
    bool? showLabels,
    double? widthFraction,
    Object? startupTab = _unsetStartupTab,
  }) {
    return NavBarConfig(
      enabledButtons: enabledButtons ?? this.enabledButtons,
      hidden: hidden ?? this.hidden,
      barSizeFactor: barSizeFactor ?? this.barSizeFactor,
      buttonSpacingFactor: buttonSpacingFactor ?? this.buttonSpacingFactor,
      iconSizeFactor: iconSizeFactor ?? this.iconSizeFactor,
      showLabels: showLabels ?? this.showLabels,
      widthFraction: widthFraction ?? this.widthFraction,
      startupTab: identical(startupTab, _unsetStartupTab)
          ? this.startupTab
          : startupTab as NavBarButton?,
    );
  }
}
