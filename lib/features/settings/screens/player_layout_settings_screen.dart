import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/features/player/widgets/diffuse_install_sheet.dart';
import 'package:flick/features/player/widgets/player_layout_profile_editor.dart';
import 'package:flick/features/player/widgets/player_layout_profile_preview.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/models/immersive_background_style.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/providers/providers.dart';

class PlayerLayoutSettingsScreen extends ConsumerStatefulWidget {
  const PlayerLayoutSettingsScreen({super.key, this.initialSection});

  final String? initialSection;

  @override
  ConsumerState<PlayerLayoutSettingsScreen> createState() =>
      _PlayerLayoutSettingsScreenState();
}

class _PlayerLayoutSettingsScreenState
    extends ConsumerState<PlayerLayoutSettingsScreen> {
  PlayerScreenMode? _editMode;
  PlayerLayoutOrientation? _editOrientation;

  PlayerScreenMode? get _linkedMode => switch (widget.initialSection) {
    'immersive' => PlayerScreenMode.immersive,
    'artworkCard' => PlayerScreenMode.artworkCard,
    _ => null,
  };

  Future<void> _setArtworkCardFluid(bool value) async {
    if (value && !await ensureDiffuseForFluidBackground(context)) return;
    if (!mounted) return;
    await ref
        .read(appPreferencesProvider.notifier)
        .setArtworkCardFluidEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final appPrefs = ref.watch(appPreferencesProvider);
    final prefsNotifier = ref.read(appPreferencesProvider.notifier);
    final playerScreenMode = ref.watch(playerScreenModeProvider);
    final diffuseAvailable =
        ref.watch(diffuseWallpaperAvailableProvider).value ?? false;
    final editMode = _editMode ?? _linkedMode ?? playerScreenMode;
    final editOrientation =
        _editOrientation ??
        PlayerLayoutOrientation.forSize(MediaQuery.sizeOf(context));
    final editProfile = appPrefs.playerLayoutProfileFor(
      editMode,
      editOrientation,
    );
    final isArtworkCard = editMode == PlayerScreenMode.artworkCard;
    final backgroundStyle = ImmersiveBackgroundStyleX.fromStorageValue(
      appPrefs.immersiveBackgroundStyle,
    );
    final copy = l10n;

    return SettingsScaffold(
      title: copy.playerLayout,
      initialSection: widget.initialSection,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlayerLayoutPreviewTile(
            mode: editMode,
            orientation: editOrientation,
            profile: editProfile,
            song: ref.watch(currentSongProvider),
            useFluid: isArtworkCard
                ? appPrefs.artworkCardFluidEnabled
                : backgroundStyle == ImmersiveBackgroundStyle.fluid,
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(copy.layoutMode, sectionId: 'layoutMode'),
          SettingsCard(
            children: [
              SelectionSetting(
                icon: Icons.fit_screen_rounded,
                title: PlayerScreenMode.immersive.labelFor(copy),
                subtitle: PlayerScreenMode.immersive.descriptionFor(copy),
                selected: playerScreenMode == PlayerScreenMode.immersive,
                onTap: () => ref
                    .read(playerScreenModeProvider.notifier)
                    .setMode(PlayerScreenMode.immersive),
              ),
              const SettingsDivider(),
              SelectionSetting(
                icon: Icons.rounded_corner_rounded,
                title: PlayerScreenMode.artworkCard.labelFor(copy),
                subtitle: PlayerScreenMode.artworkCard.descriptionFor(copy),
                selected: playerScreenMode == PlayerScreenMode.artworkCard,
                onTap: () => ref
                    .read(playerScreenModeProvider.notifier)
                    .setMode(PlayerScreenMode.artworkCard),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            'Customize layout',
            sectionId: _linkedMode == null
                ? 'customize'
                : widget.initialSection,
          ),
          SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<PlayerScreenMode>(
                      segments: [
                        for (final mode in PlayerScreenMode.values)
                          ButtonSegment(
                            value: mode,
                            label: Text(mode.labelFor(copy)),
                          ),
                      ],
                      selected: {editMode},
                      onSelectionChanged: (selection) =>
                          setState(() => _editMode = selection.single),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<PlayerLayoutOrientation>(
                      segments: [
                        ButtonSegment(
                          value: PlayerLayoutOrientation.portrait,
                          label: Text(copy.portrait),
                        ),
                        ButtonSegment(
                          value: PlayerLayoutOrientation.landscape,
                          label: Text(copy.landscape),
                        ),
                      ],
                      selected: {editOrientation},
                      onSelectionChanged: (selection) =>
                          setState(() => _editOrientation = selection.single),
                    ),
                  ],
                ),
              ),
              const SettingsDivider(),
              if (isArtworkCard) ...[
                ToggleSetting(
                  icon: LucideIcons.waves,
                  title: copy.fluidBackground,
                  subtitle: copy.fluidBackgroundSubtitle,
                  value: appPrefs.artworkCardFluidEnabled,
                  onChanged: (value) => unawaited(_setArtworkCardFluid(value)),
                ),
                if (!diffuseAvailable) ...[
                  const SettingsDivider(),
                  NavigationSetting(
                    icon: LucideIcons.download,
                    title: copy.installDiffuse,
                    subtitle: copy.installDiffuseSubtitle,
                    onTap: () => showDiffuseInstallSheet(context),
                  ),
                ],
                const SettingsDivider(),
                ToggleSetting(
                  icon: LucideIcons.shieldCheck,
                  title: copy.bitPerfectCapsule,
                  subtitle: copy.replaceAlbumNameWithAVerified,
                  value: appPrefs.replaceAlbumWithBitPerfectCapsule,
                  onChanged: prefsNotifier.setReplaceAlbumWithBitPerfectCapsule,
                ),
              ] else
                SliderSetting(
                  icon: LucideIcons.clock,
                  title: copy.autoFullView,
                  subtitle: copy.autoShowFullViewAfterInactivity,
                  value: appPrefs.immersiveAutoFullViewSeconds.toDouble(),
                  displayValue: appPrefs.immersiveAutoFullViewSeconds == 0
                      ? copy.off
                      : '${appPrefs.immersiveAutoFullViewSeconds}s',
                  min: 0,
                  max: 15,
                  divisions: 15,
                  onChanged: (value) => prefsNotifier
                      .setImmersiveAutoFullViewSeconds(value.round()),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PlayerLayoutProfileEditor(
              profile: editProfile,
              mode: editMode,
              onChanged: (next) => unawaited(
                prefsNotifier.setPlayerLayoutProfile(
                  editMode,
                  editOrientation,
                  next,
                ),
              ),
              onReset: () => unawaited(
                prefsNotifier.resetPlayerLayoutProfile(
                  editMode,
                  editOrientation,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.navBarHeight + 40),
        ],
      ),
    );
  }
}
