import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/widgets/common/brand_icon.dart';
import 'settings_scroll_target.dart';

/// Section header used in settings sub-screens.
class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader(this.title, {super.key, this.tag, this.sectionId});

  final String title;
  final String? tag;
  final String? sectionId;

  @override
  Widget build(BuildContext context) {
    final header = Padding(
      padding: const EdgeInsets.only(
        left: AppConstants.spacingXs,
        bottom: AppConstants.spacingSm,
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.adaptiveTextTertiary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (tag != null) ...[
            const SizedBox(width: 6),
            SettingsTag(tag!),
          ],
        ],
      ),
    );
    return sectionId == null
        ? header
        : SettingsSectionAnchor(id: sectionId!, child: header);
  }
}

/// Small amber status tag used beside section headers and selection titles.
class SettingsTag extends StatelessWidget {
  const SettingsTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFD4A030).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: Color(0xFFD4A030),
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Card container for a group of settings tiles.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children, this.border});

  final List<Widget> children;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border:
            border ??
            Border.all(
              color: context.flickOutlineColor(AppColors.glassBorder),
              width: 1,
            ),
      ),
      child: Column(children: children),
    );
  }
}

/// Divider used between settings tiles.
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.only(left: 56 + AppConstants.spacingMd),
      color: AppColors.glassBorder,
    );
  }
}

/// Toggle row with a custom switch.
class ToggleSetting extends StatelessWidget {
  const ToggleSetting({
    super.key,
    required this.icon,
    this.iconAsset,
    this.iconAssetColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String? iconAsset;
  final Color? iconAssetColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Optional action for tapping the row itself. When provided, the row opens
  /// details instead of toggling; the switch remains the toggle control.
  final VoidCallback? onTap;

  /// When false, the row and switch are non-interactive and dimmed.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchAnchor(
      titles: [title],
      child: _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled
            ? () {
                AppHaptics.tap();
                final tap = onTap;
                if (tap != null) {
                  tap();
                } else {
                  onChanged(!value);
                }
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(
                icon: icon,
                asset: iconAsset,
                assetColor: iconAssetColor,
                color: enabled ? null : context.adaptiveTextTertiary,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: enabled
                            ? context.adaptiveTextPrimary
                            : context.adaptiveTextTertiary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              IgnorePointer(
                ignoring: !enabled,
                child: Opacity(
                  opacity: enabled ? 1 : 0.5,
                  child: CustomSwitch(value: value, onChanged: onChanged),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Row that shows a chevron and navigates to another screen.
class NavigationSetting extends StatelessWidget {
  const NavigationSetting({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchAnchor(
      titles: [title],
      child: _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.tap();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(icon: icon),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: context.adaptiveTextTertiary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Read-only row that displays information without a navigation affordance.
class InfoSetting extends StatelessWidget {
  const InfoSetting({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchAnchor(
      titles: [title],
      child: _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        children: [
          SettingsIcon(icon: icon),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Card that opens a bottom sheet explaining how a feature handles data.
class SettingsInfoBanner extends StatelessWidget {
  const SettingsInfoBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.warning = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool warning;

  static const _warningColor = Color(0xFFD4A030);

  @override
  Widget build(BuildContext context) {
    final accent = warning ? _warningColor : context.adaptiveTextSecondary;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(
            color: warning
                ? _warningColor.withValues(alpha: 0.35)
                : context.flickOutlineColor(AppColors.glassBorder),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
                const SizedBox(width: AppConstants.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: context.adaptiveTextPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextTertiary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: context.adaptiveTextTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row with a radio-like selection indicator. Disabled when [onTap] is null.
class SelectionSetting extends StatelessWidget {
  const SelectionSetting({
    super.key,
    required this.icon,
    this.iconAsset,
    this.iconAssetColor,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.tag,
    this.onTap,
  });

  final IconData icon;
  final String? iconAsset;
  final Color? iconAssetColor;
  final String title;
  final String subtitle;

  /// Optional status tag rendered beside [title], e.g. "Experimental".
  final String? tag;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchAnchor(
      titles: [title],
      child: _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(
                icon: icon,
                asset: iconAsset,
                assetColor: iconAssetColor,
                color: onTap == null
                    ? context.adaptiveTextTertiary
                    : null,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: onTap == null
                                ? context.adaptiveTextTertiary
                                : context.adaptiveTextPrimary,
                          ),
                        ),
                        if (tag != null) SettingsTag(tag!),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                color: onTap == null
                    ? context.adaptiveTextTertiary
                    : selected
                        ? context.adaptiveTextPrimary
                        : context.adaptiveTextTertiary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Action button row without a trailing switch/chevron.
class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.progress,
    this.showProgress = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final double? progress;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchAnchor(
      titles: [title],
      child: _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap != null
            ? () {
                AppHaptics.tap();
                onTap!();
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(
                icon: icon,
                color:
                    onTap != null
                        ? context.adaptiveTextSecondary
                        : context.adaptiveTextTertiary,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color:
                            onTap != null
                                ? context.adaptiveTextPrimary
                                : context.adaptiveTextTertiary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    if (showProgress) ...[
                      const SizedBox(height: AppConstants.spacingSm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusRound,
                        ),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: AppColors.glassBorder,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            onTap != null
                                ? context.adaptiveAccent
                                : context.adaptiveTextTertiary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom animated switch.
class CustomSwitch extends StatelessWidget {
  const CustomSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: AppConstants.animationFast,
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: value
                  ? AppColors.textPrimary.withValues(alpha: 0.9)
                  : AppColors.glassBackgroundStrong,
          border: Border.all(
            color: value
                ? Colors.transparent
                : context.flickOutlineColor(AppColors.glassBorderStrong),
            width: 1,
          ),
        ),
        child: AnimatedAlign(
          duration: AppConstants.animationFast,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? AppColors.background : AppColors.textTertiary,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row with a slider for continuous or stepped values.
class SliderSetting extends StatelessWidget {
  const SliderSetting({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.displayValue,
    required this.min,
    required this.max,
    this.divisions,
    this.onChanged,
    this.onDisplayTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double value;
  final String displayValue;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final VoidCallback? onDisplayTap;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchAnchor(
      titles: [title],
      child: _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        AppConstants.spacingMd,
        AppConstants.spacingMd,
        AppConstants.spacingSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SettingsIcon(icon: icon),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDisplayTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.glassBackgroundStrong,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayValue,
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.adaptiveTextSecondary,
                        ),
                      ),
                      if (onDisplayTap != null) ...[
                        const SizedBox(width: 4),
                        Icon(
                          LucideIcons.penLine,
                          size: 11,
                          color: context.adaptiveTextTertiary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppColors.textPrimary.withValues(alpha: 0.9),
              inactiveTrackColor: AppColors.glassBackgroundStrong,
              thumbColor: AppColors.textPrimary,
              overlayColor: AppColors.textPrimary.withValues(alpha: 0.15),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small icon container used by every settings tile.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon({
    super.key,
    required this.icon,
    this.asset,
    this.color,
    this.assetColor,
  });

  final IconData icon;
  final String? asset;
  final Color? color;
  final Color? assetColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: context.scaleSize(AppConstants.containerSizeMd),
      height: context.scaleSize(AppConstants.containerSizeMd),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.glassBackgroundStrong,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      ),
      child: asset != null
          ? BrandIcon(
              asset: asset!,
              size: context.responsiveIcon(AppConstants.iconSizeLg),
              color: color ?? assetColor,
            )
          : Icon(
              icon,
              color: color ?? context.adaptiveTextSecondary,
              size: context.responsiveIcon(AppConstants.iconSizeLg),
            ),
    );
  }
}

/// Icon container with a colored background — used for the main settings menu.
class ColoredSettingsIcon extends StatelessWidget {
  const ColoredSettingsIcon({
    super.key,
    required this.icon,
    this.asset,
    this.assetColor,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final String? asset;
  final Color? assetColor;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: context.scaleSize(AppConstants.containerSizeMd),
      height: context.scaleSize(AppConstants.containerSizeMd),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: asset != null
          ? BrandIcon(
              asset: asset!,
              size: context.responsiveIcon(AppConstants.iconSizeLg),
              color: assetColor,
            )
          : Icon(
              icon,
              color: iconColor,
              size: context.responsiveIcon(AppConstants.iconSizeLg),
            ),
    );
  }
}

/// Standard settings sub-screen scaffold with a scrollable body.
/// Each instance gets its own [AmbientBackground], but the global cache
/// and synchronous init prevent any black flash on navigation.
class SettingsScaffold extends ConsumerWidget {
  const SettingsScaffold({
    super.key,
    required this.title,
    required this.body,
    this.initialSection,
    this.pinnedHeader,
    this.footer,
    this.actions = const <Widget>[],
  });

  final String title;
  final Widget body;
  final String? initialSection;

  /// Optional content that stays visible above the scrollable body.
  final Widget? pinnedHeader;

  /// Optional actions that stay visible below the scrollable body.
  final Widget? footer;

  /// Optional controls shown at the trailing edge of the header.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentSong = ref.watch(currentSongProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.backgroundGradient,
            ),
          ),
          Positioned.fill(
            child: AmbientBackground(song: currentSong),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SettingsBackHeader(title: title, actions: actions),
                const SizedBox(height: AppConstants.spacingMd),
                ?pinnedHeader,
                Expanded(
                  child: SettingsScrollTarget(
                    initialSection: initialSection,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        AppConstants.spacingMd,
                        0,
                        AppConstants.spacingMd,
                        (footer == null
                                ? MediaQuery.paddingOf(context).bottom
                                : 0) +
                            AppConstants.spacingLg,
                      ),
                      child: body,
                    ),
                  ),
                ),
                ?footer,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Header with a back button for sub-screens.
class _SettingsBackHeader extends StatelessWidget {
  const _SettingsBackHeader({
    required this.title,
    this.actions = const <Widget>[],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: AppConstants.spacingMd,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              AppHaptics.tap();
              Navigator.of(context).pop();
            },
            icon: Icon(
              LucideIcons.chevronLeft,
              color: context.adaptiveTextPrimary,
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextPrimary,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
