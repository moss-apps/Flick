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

  Future<void> _confirmResetLayouts() => confirmResetAllPlayerLayouts(
    context,
    () => ref
        .read(appPreferencesProvider.notifier)
        .resetAllPlayerLayoutProfiles(),
  );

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

    final preview = PlayerLayoutPreviewTile(
      mode: editMode,
      orientation: editOrientation,
      profile: editProfile,
      song: ref.watch(currentSongProvider),
      useFluid: isArtworkCard
          ? appPrefs.artworkCardFluidEnabled
          : backgroundStyle == ImmersiveBackgroundStyle.fluid,
      blurArtwork: backgroundStyle == ImmersiveBackgroundStyle.blurGradient,
    );
    final choices = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(l10n.layoutMode, sectionId: 'layoutMode'),
        _LayoutChoiceRow<PlayerScreenMode>(
          choices: [
            (
              PlayerScreenMode.immersive,
              l10n.immersive,
              Icons.fit_screen_rounded,
            ),
            (
              PlayerScreenMode.artworkCard,
              l10n.artworkCard,
              Icons.photo_outlined,
            ),
          ],
          selected: editMode,
          onChanged: (mode) => setState(() => _editMode = mode),
        ),
        const SizedBox(height: 8),
        _LayoutChoiceRow<PlayerLayoutOrientation>(
          choices: [
            (
              PlayerLayoutOrientation.portrait,
              l10n.portrait,
              Icons.crop_portrait_rounded,
            ),
            (
              PlayerLayoutOrientation.landscape,
              l10n.landscape,
              Icons.crop_landscape_rounded,
            ),
          ],
          selected: editOrientation,
          onChanged: (orientation) =>
              setState(() => _editOrientation = orientation),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                editMode.descriptionFor(l10n),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(width: 12),
            if (editMode == playerScreenMode)
              TextButton.icon(
                onPressed: null,
                style: TextButton.styleFrom(
                  disabledForegroundColor: Colors.white70,
                ),
                icon: const Icon(Icons.check, size: 18),
                label: Text(l10n.active),
              )
            else
              FilledButton(
                onPressed: () => ref
                    .read(playerScreenModeProvider.notifier)
                    .setMode(editMode),
                child: Text(l10n.apply),
              ),
          ],
        ),
      ],
    );

    return SettingsScaffold(
      title: l10n.playerLayout,
      initialSection: widget.initialSection,
      actions: [
        IconButton(
          tooltip: l10n.resetToDefaults,
          icon: const Icon(LucideIcons.rotateCcw),
          onPressed: _confirmResetLayouts,
        ),
      ],
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SettingsCard(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 640) {
                          return Row(
                            children: [
                              Expanded(child: choices),
                              const SizedBox(width: 24),
                              Expanded(child: preview),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            choices,
                            const Divider(height: 24),
                            preview,
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingLg),
              if (isArtworkCard)
                SettingsSectionHeader(
                  l10n.artworkCard,
                  sectionId: 'artworkCard',
                )
              else
                SettingsSectionHeader(l10n.immersive, sectionId: 'immersive'),
              SettingsCard(
                children: [
                  if (isArtworkCard) ...[
                    ToggleSetting(
                      icon: LucideIcons.waves,
                      title: l10n.fluidBackground,
                      subtitle: l10n.fluidBackgroundSubtitle,
                      value: appPrefs.artworkCardFluidEnabled,
                      onChanged: (value) =>
                          unawaited(_setArtworkCardFluid(value)),
                    ),
                    if (!diffuseAvailable) ...[
                      const SettingsDivider(),
                      NavigationSetting(
                        icon: LucideIcons.download,
                        title: l10n.installDiffuse,
                        subtitle: l10n.installDiffuseSubtitle,
                        onTap: () => showDiffuseInstallSheet(context),
                      ),
                    ],
                    const SettingsDivider(),
                    ToggleSetting(
                      icon: LucideIcons.shieldCheck,
                      title: l10n.bitPerfectCapsule,
                      subtitle: l10n.replaceAlbumNameWithAVerified,
                      value: appPrefs.replaceAlbumWithBitPerfectCapsule,
                      onChanged:
                          prefsNotifier.setReplaceAlbumWithBitPerfectCapsule,
                    ),
                  ] else
                    SliderSetting(
                      icon: LucideIcons.clock,
                      title: l10n.autoFullView,
                      subtitle: l10n.autoShowFullViewAfterInactivity,
                      value: appPrefs.immersiveAutoFullViewSeconds.toDouble(),
                      displayValue: appPrefs.immersiveAutoFullViewSeconds == 0
                          ? l10n.off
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
                  orientation: editOrientation,
                  onChanged: (next) => unawaited(
                    prefsNotifier.setPlayerLayoutProfile(
                      editMode,
                      editOrientation,
                      next,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.navBarHeight + 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _LayoutChoiceRow<T> extends StatelessWidget {
  const _LayoutChoiceRow({
    required this.choices,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String, IconData)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      segments: [
        for (final (value, label, icon) in choices)
          ButtonSegment(
            value: value,
            icon: Icon(icon, size: 18),
            label: Text(label, textAlign: TextAlign.center),
          ),
      ],
      selected: {selected},
      onSelectionChanged: (values) => onChanged(values.single),
    );
  }
}
