import 'package:flutter/material.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/adaptive_layout.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/models/nav_bar_config.dart';
import 'package:flick/widgets/navigation/bottom_bar_geometry.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/widgets/common/baybayin_text.dart';

class FlickNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onBottomBarSettings;
  final bool showMiniPlayer;
  final Widget? miniPlayerWidget;
  final NavBarConfig config;
  final bool collapsed;

  const FlickNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onBottomBarSettings,
    required this.config,
    this.showMiniPlayer = false,
    this.miniPlayerWidget,
    this.collapsed = false,
  });

  @override
  State<FlickNavBar> createState() => _FlickNavBarState();
}

class _FlickNavBarState extends State<FlickNavBar> {
  @override
  Widget build(BuildContext context) {
    final buttons = widget.config.orderedButtons;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final verticalPadding = context.scaleSize(AppConstants.spacingSm);

    final borderRadius = BorderRadius.circular(context.scaleSize(20));

    return Padding(
      padding: EdgeInsets.only(
        left: MediaQuery.paddingOf(context).left,
        right: MediaQuery.paddingOf(context).right,
      ),
      child: LayoutBuilder(
      builder: (context, constraints) {
      final navigationWidth = BottomBarGeometry.navigationWidth(
        context,
        widget.config,
        availableWidth: constraints.maxWidth,
      );
      return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showMiniPlayer && widget.miniPlayerWidget != null)
          widget.miniPlayerWidget!,
        AnimatedContainer(
          key: const ValueKey('bottom_bar_surface'),
          duration: AppConstants.animationNormal,
          curve: Curves.easeOutCubic,
          width: navigationWidth,
          margin: EdgeInsets.only(
            bottom: bottomPadding + verticalPadding,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.collapsed
                  ? [Colors.transparent, Colors.transparent]
                  : [
                      AppColors.surfaceLight.withValues(alpha: 0.92),
                      AppColors.surface.withValues(alpha: 0.97),
                    ],
            ),
            borderRadius: borderRadius,
            border: Border.all(
                    color: context.flickOutlineColor(
                      widget.collapsed
                          ? Colors.transparent
                          : AppColors.glassBorder,
                    ),
              width: 1,
            ),
            boxShadow: widget.collapsed
                ? [
                    const BoxShadow(
                      color: Colors.transparent,
                      blurRadius: 24,
                      spreadRadius: 2,
                      offset: Offset(0, 10),
                    ),
                    const BoxShadow(
                      color: Colors.transparent,
                      blurRadius: 40,
                      spreadRadius: -8,
                      offset: Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 24,
                      spreadRadius: 2,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.03),
                      blurRadius: 40,
                      spreadRadius: -8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: AnimatedCrossFade(
            firstChild: _buildNavigationRow(context, buttons),
            secondChild: const SizedBox.shrink(),
            crossFadeState: widget.collapsed
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: AppConstants.animationNormal,
            sizeCurve: Curves.easeOutCubic,
          ),
        ),
      ],
      );
      },
      ),
    );
  }

  Widget _buildNavigationRow(BuildContext context, List<NavBarButton> buttons) {
    final spacingFactor = widget.config.buttonSpacingFactor;
    final baseItemPadding = context.scaleSize(AppConstants.spacingMd);
    final itemPadding = baseItemPadding * spacingFactor;

    const minTapTargetSize = 48.0;

    final missingEssentials = widget.config.missingEssentials;
    final isOnMissingEssential = missingEssentials.any((b) => b.pageIndex == widget.currentIndex);

    return GestureDetector(
      onLongPress: widget.onBottomBarSettings,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: itemPadding,
          vertical: context.scaleSize(AppConstants.spacingXs) * widget.config.barSizeFactor,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            ...List.generate(
              buttons.length,
              (index) {
                final button = buttons[index];
                return Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: minTapTargetSize),
                    child: _FlickNavItem(
                      button: button,
                      isSelected: widget.currentIndex == button.pageIndex,
                      config: widget.config,
                      onTap: () => widget.onTap(button.pageIndex),
                    ),
                  ),
                );
              },
            ),
            if (missingEssentials.isNotEmpty)
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: minTapTargetSize),
                  child: _OverflowNavItem(
                    isSelected: isOnMissingEssential,
                    config: widget.config,
                    missingButtons: missingEssentials,
                    onSelect: (button) => widget.onTap(button.pageIndex),
                    onBottomBarSettings: widget.onBottomBarSettings,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact, scrollable navigation for wide windows. It reuses the same
/// destination order and item widgets as [FlickNavBar], so user
/// customisation is preserved instead of being re-interpreted.
class FlickNavRail extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onBottomBarSettings;
  final NavBarConfig config;

  const FlickNavRail({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onBottomBarSettings,
    required this.config,
  });

  static double width(BuildContext context) =>
      AdaptiveLayout.railWidth(context) + MediaQuery.paddingOf(context).left;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final railWidth = AdaptiveLayout.railWidth(context);
    final buttons = config.orderedButtons;
    final missingEssentials = config.missingEssentials;
    final isOnMissingEssential = missingEssentials.any(
      (button) => button.pageIndex == currentIndex,
    );

    return Container(
      width: railWidth + mq.padding.left,
      padding: EdgeInsets.only(
        left: mq.padding.left + 6,
        right: 6,
        top: mq.padding.top + 10,
        bottom: mq.padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surfaceLight.withValues(alpha: 0.94),
            AppColors.surface.withValues(alpha: 0.98),
          ],
        ),
        border: Border(
          right: context.flickOutlineSide(
            const BorderSide(color: AppColors.glassBorder),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(6, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final button in buttons)
                    _RailItem(
                      button: button,
                      isSelected: currentIndex == button.pageIndex,
                      config: config,
                      onTap: () => onTap(button.pageIndex),
                      onLongPress: onBottomBarSettings,
                    ),
                  if (missingEssentials.isNotEmpty)
                    _RailOverflowItem(
                      isSelected: isOnMissingEssential,
                      config: config,
                      onTap: () =>
                          _showOverflowSheet(context, missingEssentials),
                      onLongPress: onBottomBarSettings,
                    ),
                ],
              ),
            ),
          ),
          if (onBottomBarSettings != null) ...[
            Divider(
              height: 17,
              color: AppColors.glassBorder.withValues(alpha: 0.7),
            ),
            IconButton(
              onPressed: AppHaptics.wrap(onBottomBarSettings!),
              tooltip: l10n.customizeBottomBar,
              icon: Icon(
                LucideIcons.settings,
                color: AppColors.inactiveState,
                size: context.responsiveIcon(AppConstants.iconSizeSm),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showOverflowSheet(
    BuildContext context,
    List<NavBarButton> missingButtons,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.surfaceLight.withValues(alpha: 0.97),
                  AppColors.surface.withValues(alpha: 0.99),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.flickOutlineColor(AppColors.glassBorder),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final button in missingButtons)
                    ListTile(
                      leading: Icon(
                        button.icon,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      title: BaybayinText(
                        label: baybayinNavigationLabel(button),
                        fallback: button.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onTap(button.pageIndex);
                      },
                    ),
                  if (onBottomBarSettings != null) ...[
                    Divider(
                      height: 1,
                      color: AppColors.glassBorder,
                      indent: 12,
                      endIndent: 12,
                    ),
                    ListTile(
                      leading: Icon(
                        LucideIcons.settings,
                        size: 20,
                        color: AppColors.accent.withValues(alpha: 0.85),
                      ),
                      title: Text(l10n.customizeBottomBar),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onBottomBarSettings!();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RailItem extends StatelessWidget {
  final NavBarButton button;
  final bool isSelected;
  final NavBarConfig config;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _RailItem({
    required this.button,
    required this.isSelected,
    required this.config,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: _FlickNavItem(
          button: button,
          isSelected: isSelected,
          config: config,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _RailOverflowItem extends StatelessWidget {
  final bool isSelected;
  final NavBarConfig config;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _RailOverflowItem({
    required this.isSelected,
    required this.config,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.activeState : AppColors.inactiveState;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.ellipsis,
              color: color,
              size:
                  context.responsiveIcon(AppConstants.iconSizeSm) *
                  config.iconSizeFactor,
            ),
            if (config.showLabels) ...[
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.more,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize:
                        context.responsiveText(8.0) * config.barSizeFactor,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OverflowNavItem extends StatelessWidget {
  final bool isSelected;
  final NavBarConfig config;
  final List<NavBarButton> missingButtons;
  final ValueChanged<NavBarButton> onSelect;
  final VoidCallback? onBottomBarSettings;

  const _OverflowNavItem({
    required this.isSelected,
    required this.config,
    required this.missingButtons,
    required this.onSelect,
    this.onBottomBarSettings,
  });

  @override
  Widget build(BuildContext context) {
    final iconFactor = config.iconSizeFactor;
    final barSizeFactor = config.barSizeFactor;

    final iconSize = context.responsiveIcon(AppConstants.iconSizeSm) * iconFactor;
    final fontSize = context.responsiveText(8.0) * barSizeFactor;
    final horizontalPadding = context.scaleSize(AppConstants.spacingMd) * config.buttonSpacingFactor;
    final verticalPadding = context.scaleSize(AppConstants.spacingXs) * barSizeFactor;
    final spacing = context.scaleSize(2.0) * config.buttonSpacingFactor;

    final color = isSelected ? AppColors.activeState : AppColors.inactiveState;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.tap();
        _showOverflowMenu(context);
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.ellipsis,
              color: color,
              size: iconSize,
            ),
            SizedBox(height: spacing),
            if (config.showLabels)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.more,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: fontSize,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: color,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showOverflowMenu(BuildContext context) {
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final menuWidth = 180.0;
    final itemHeight = 48.0;
    final totalHeight = itemHeight * missingButtons.length +
        (onBottomBarSettings != null ? itemHeight + 1 : 0) +
        8.0;

    final left = (offset.dx + size.width / 2 - menuWidth / 2).clamp(8.0, MediaQuery.of(context).size.width - menuWidth - 8.0);
    final top = offset.dy - totalHeight - 8.0;

    late OverlayEntry entry;

    void removeEntry() {
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (ctx) => _OverflowMenuPopup(
        left: left,
        top: top,
        menuWidth: menuWidth,
        missingButtons: missingButtons,
        onSelect: (button) {
          onSelect(button);
        },
        onDismiss: removeEntry,
        onBottomBarSettings: onBottomBarSettings,
      ),
    );

    overlay.insert(entry);
  }
}

class _OverflowMenuPopup extends StatefulWidget {
  final double left;
  final double top;
  final double menuWidth;
  final List<NavBarButton> missingButtons;
  final ValueChanged<NavBarButton> onSelect;
  final VoidCallback onDismiss;
  final VoidCallback? onBottomBarSettings;

  const _OverflowMenuPopup({
    required this.left,
    required this.top,
    required this.menuWidth,
    required this.missingButtons,
    required this.onSelect,
    required this.onDismiss,
    this.onBottomBarSettings,
  });

  @override
  State<_OverflowMenuPopup> createState() => _OverflowMenuPopupState();
}

class _OverflowMenuPopupState extends State<_OverflowMenuPopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppConstants.animationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  void _animateOutThen(VoidCallback callback) {
    if (_isDismissing) return;
    _isDismissing = true;
    _controller.reverse().then((_) {
      if (mounted) callback();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _animateOutThen(widget.onDismiss),
      child: Stack(
        children: [
          Positioned(
            left: widget.left,
            top: widget.top,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeAnimation.value,
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                );
              },
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: widget.menuWidth,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.surfaceLight.withValues(alpha: 0.95),
                        AppColors.surface.withValues(alpha: 0.98),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: context.flickOutlineColor(AppColors.glassBorder),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...widget.missingButtons.map((button) {
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _animateOutThen(() {
                            widget.onSelect(button);
                            widget.onDismiss();
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            child: Row(
                              children: [
                                Icon(button.icon, size: 20, color: AppColors.textSecondary),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: BaybayinText(
                                    label: baybayinNavigationLabel(button),
                                    fallback: button.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'GoogleSansFlex',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (widget.onBottomBarSettings != null) ...[
                        Divider(
                          height: 1,
                          color: AppColors.glassBorder,
                          indent: 12,
                          endIndent: 12,
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _animateOutThen(() {
                            widget.onBottomBarSettings!();
                            widget.onDismiss();
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.settings,
                                  size: 20,
                                  color: AppColors.accent.withValues(alpha: 0.85),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    l10n.customizeBottomBar,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'GoogleSansFlex',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.accent.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlickNavItem extends StatefulWidget {
  final NavBarButton button;
  final bool isSelected;
  final NavBarConfig config;
  final VoidCallback onTap;

  const _FlickNavItem({
    required this.button,
    required this.isSelected,
    required this.config,
    required this.onTap,
  });

  @override
  State<_FlickNavItem> createState() => _FlickNavItemState();
}

class _FlickNavItemState extends State<_FlickNavItem>
    with TickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final AnimationController _selectionController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _selectionAnimation;
  late final Animation<double> _iconScaleAnimation;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      duration: AppConstants.animationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutCubic),
    );

    _selectionController = AnimationController(
      duration: AppConstants.animationNormal,
      vsync: this,
      value: widget.isSelected ? 1.0 : 0.0,
    );
    _selectionAnimation = CurvedAnimation(
      parent: _selectionController,
      curve: Curves.easeOutQuart,
    );

    _iconScaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _selectionController, curve: Curves.easeOutBack),
    );
  }

  @override
  void didUpdateWidget(_FlickNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSelected != widget.isSelected) {
      if (widget.isSelected) {
        _selectionController.forward();
      } else {
        _selectionController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _selectionController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _scaleController.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _scaleController.reverse();
    FocusScope.of(context).unfocus();
    AppHaptics.tap();
    widget.onTap();
  }

  void _onTapCancel() {
    _scaleController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final iconFactor = widget.config.iconSizeFactor;
    final spacerFactor = widget.config.buttonSpacingFactor;
    final horizontalPaddingFactor = widget.config.buttonSpacingFactor;
    final barSizeFactor = widget.config.barSizeFactor;

    final iconSize = context.responsiveIcon(AppConstants.iconSizeSm) * iconFactor;
    final fontSize = context.responsiveText(8.0) * barSizeFactor;
    final horizontalPadding = context.scaleSize(AppConstants.spacingMd) * horizontalPaddingFactor;
    final verticalPadding = context.scaleSize(AppConstants.spacingXs) * barSizeFactor;
    final spacing = context.scaleSize(2.0) * spacerFactor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: Listenable.merge([_scaleAnimation, _selectionAnimation]),
        builder: (context, child) {
          final lerpColor = Color.lerp(
            AppColors.inactiveState,
            AppColors.activeState,
            _selectionAnimation.value,
          );

          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: _iconScaleAnimation.value,
                    child: Icon(
                      widget.button.icon,
                      color: lerpColor,
                      size: iconSize,
                    ),
                  ),
                  SizedBox(height: spacing),
                  if (widget.config.showLabels)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: BaybayinText(
                          label: baybayinNavigationLabel(widget.button),
                          fallback: widget.button.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: fontSize,
                            fontWeight: widget.isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: lerpColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        ),
      );
    }
  }
