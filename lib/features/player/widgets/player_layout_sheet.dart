import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/immersive_background_style.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/features/player/widgets/diffuse_install_sheet.dart';
import 'package:flick/features/player/widgets/player_layout_profile_editor.dart';
import 'package:flick/features/player/widgets/player_layout_profile_preview.dart';

import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/l10n/english_l10n.dart';

class PlayerLayoutSheet extends ConsumerStatefulWidget {
  final PlayerService playerService;
  final PlayerScreenMode initialMode;
  final Future<void> Function(PlayerScreenMode) onModeChanged;
  final Song? song;

  const PlayerLayoutSheet({
    super.key,
    required this.playerService,
    required this.initialMode,
    required this.onModeChanged,
    required this.song,
  });

  static Future<void> show(
    BuildContext context, {
    required PlayerService playerService,
    required PlayerScreenMode currentMode,
    required Future<void> Function(PlayerScreenMode) onModeChanged,
    required Song? song,
  }) {
    return showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PlayerLayoutSheet(
        playerService: playerService,
        initialMode: currentMode,
        onModeChanged: onModeChanged,
        song: song,
      ),
    );
  }

  @override
  ConsumerState<PlayerLayoutSheet> createState() => _PlayerLayoutSheetState();
}

class _PlayerLayoutSheetState extends ConsumerState<PlayerLayoutSheet> {
  late PlayerScreenMode _mode = widget.initialMode;

  Future<void> _setArtworkCardFluid(bool value) async {
    final prefs = ref.read(appPreferencesProvider.notifier);
    if (!value) {
      unawaited(prefs.setArtworkCardFluidEnabled(false));
      return;
    }
    if (!await ensureDiffuseForFluidBackground(context)) return;
    unawaited(prefs.setArtworkCardFluidEnabled(true));
  }

  Future<void> _setImmersiveBackgroundStyle(
    ImmersiveBackgroundStyle style,
  ) async {
    final prefs = ref.read(appPreferencesProvider.notifier);
    if (style == ImmersiveBackgroundStyle.fluid &&
        !await ensureDiffuseForFluidBackground(context)) {
      return;
    }
    unawaited(prefs.setImmersiveBackgroundStyle(style.storageValue));
  }

  @override
  Widget build(BuildContext context) {
    final colorMode = ref.watch(albumColorModeProvider);
    final appPrefs = ref.watch(appPreferencesProvider);
    final prefsNotifier = ref.read(appPreferencesProvider.notifier);
    final immersiveBackgroundStyle = ImmersiveBackgroundStyleX.fromStorageValue(
      appPrefs.immersiveBackgroundStyle,
    );
    return AppBottomSheetSurface(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide =
              MediaQuery.sizeOf(context).width >
              MediaQuery.sizeOf(context).height;
          final orientation = PlayerLayoutOrientation.forSize(
            MediaQuery.sizeOf(context),
          );
          final activeProfile = appPrefs.playerLayoutProfileFor(
            _mode,
            orientation,
          );
          final header = Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Icon(
                  Icons.dashboard_customize_rounded,
                  size: 20,
                  color: context.adaptiveTextSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.playerLayout,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: context.adaptiveTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
          final preview = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: PlayerLayoutPreviewTile(
              mode: _mode,
              orientation: orientation,
              profile: activeProfile,
              song:
                  widget.song ?? widget.playerService.currentSongNotifier.value,
              useFluid: _mode == PlayerScreenMode.artworkCard
                  ? appPrefs.artworkCardFluidEnabled
                  : immersiveBackgroundStyle == ImmersiveBackgroundStyle.fluid,
              blurArtwork:
                  immersiveBackgroundStyle ==
                  ImmersiveBackgroundStyle.blurGradient,
            ),
          );
          final settings = SingleChildScrollView(
            // Surface reaches the bottom edge; content clears the system
            // gesture/navigation inset.
            padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PlayerLayoutOptionTile(
                  title: PlayerScreenMode.immersive.labelFor(l10n),
                  subtitle: PlayerScreenMode.immersive.descriptionFor(l10n),
                  icon: Icons.fit_screen_rounded,
                  isSelected: _mode == PlayerScreenMode.immersive,
                  onTap: () {
                    unawaited(widget.onModeChanged(PlayerScreenMode.immersive));
                    setState(() => _mode = PlayerScreenMode.immersive);
                  },
                ),
                const SizedBox(height: 12),
                _PlayerLayoutOptionTile(
                  title: PlayerScreenMode.artworkCard.labelFor(l10n),
                  subtitle: PlayerScreenMode.artworkCard.descriptionFor(l10n),
                  icon: Icons.rounded_corner_rounded,
                  isSelected: _mode == PlayerScreenMode.artworkCard,
                  onTap: () {
                    unawaited(
                      widget.onModeChanged(PlayerScreenMode.artworkCard),
                    );
                    setState(() => _mode = PlayerScreenMode.artworkCard);
                  },
                ),
                if (_mode == PlayerScreenMode.immersive) ...[
                  _PlayerBackgroundStyleSelector(
                    currentValue: immersiveBackgroundStyle,
                    onChanged: (style) =>
                        unawaited(_setImmersiveBackgroundStyle(style)),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  _PlayerCustomizationToggle(
                    title: l10n.fluidBackground,
                    subtitle: l10n.fluidBackgroundSubtitle,
                    value: appPrefs.artworkCardFluidEnabled,
                    onChanged: (value) =>
                        unawaited(_setArtworkCardFluid(value)),
                  ),
                  const SizedBox(height: 12),
                ],
                PlayerLayoutProfileEditor(
                  profile: activeProfile,
                  mode: _mode,
                  orientation: orientation,
                  inlineActionChips: true,
                  onChanged: (next) => unawaited(
                    prefsNotifier.setPlayerLayoutProfile(
                      _mode,
                      orientation,
                      next,
                    ),
                  ),
                  onReset: () => unawaited(
                    prefsNotifier.resetPlayerLayoutProfile(_mode, orientation),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(
                      Icons.palette_outlined,
                      size: 20,
                      color: context.adaptiveTextSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.albumColors,
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: context.adaptiveTextPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AlbumColorMode.values.map((mode) {
                    final isSelected = colorMode == mode;
                    return GestureDetector(
                      onTap: () {
                        ref.read(albumColorModeProvider.notifier).setMode(mode);
                      },
                      child: AnimatedContainer(
                        duration: AppConstants.animationFast,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.accent.withValues(alpha: 0.14)
                              : AppColors.glassBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.accent.withValues(alpha: 0.6)
                                : context.flickOutlineColor(
                                    AppColors.glassBorder,
                                  ),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          mode.labelFor(l10n),
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? AppColors.textPrimary
                                : context.adaptiveTextSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              header,
              const SizedBox(height: 12),
              Flexible(
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: math.min(340.0, constraints.maxWidth * 0.38),
                            child: SingleChildScrollView(child: preview),
                          ),
                          Expanded(child: settings),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          preview,
                          const SizedBox(height: 12),
                          Divider(height: 1, color: AppColors.glassBorder),
                          Flexible(child: settings),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlayerLayoutOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlayerLayoutOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: isSelected
                ? AppColors.accent.withValues(alpha: 0.14)
                : AppColors.surfaceLight,
            border: Border.all(
              color: isSelected
                  ? AppColors.accent.withValues(alpha: 0.6)
                  : context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isSelected
                      ? AppColors.accent
                      : context.adaptiveTextSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 13,
                        height: 1.4,
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.circle_outlined,
                color: isSelected
                    ? AppColors.accent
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

class _PlayerCustomizationToggle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PlayerCustomizationToggle({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 11,
                      color: context.adaptiveTextSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.accent,
          ),
        ],
      ),
    );
  }
}

class _PlayerBackgroundStyleSelector extends StatelessWidget {
  final ImmersiveBackgroundStyle currentValue;
  final ValueChanged<ImmersiveBackgroundStyle> onChanged;

  const _PlayerBackgroundStyleSelector({
    required this.currentValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const values = ImmersiveBackgroundStyle.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.background,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.adaptiveTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: values.map((style) {
            final isSelected = style == currentValue;
            return GestureDetector(
              onTap: () => onChanged(style),
              child: AnimatedContainer(
                duration: AppConstants.animationFast,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accent.withValues(alpha: 0.18)
                      : AppColors.glassBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accent.withValues(alpha: 0.6)
                        : context.flickOutlineColor(AppColors.glassBorder),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      switch (style) {
                        ImmersiveBackgroundStyle.colorGradient =>
                          Icons.gradient_rounded,
                        ImmersiveBackgroundStyle.blurGradient =>
                          Icons.blur_on_rounded,
                        ImmersiveBackgroundStyle.fluid => Icons.waves_rounded,
                      },
                      size: 14,
                      color: isSelected
                          ? AppColors.accent
                          : context.adaptiveTextSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        style.labelFor(l10n),
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? AppColors.textPrimary
                              : context.adaptiveTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (currentValue == ImmersiveBackgroundStyle.fluid) ...[
          const SizedBox(height: 6),
          Text(
            l10n.fluidBackgroundSubtitle,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              color: context.adaptiveTextSecondary,
            ),
          ),
        ],
        const SizedBox(height: 6),
      ],
    );
  }
}
