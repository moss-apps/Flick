import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/providers/artist_separation_provider.dart';
import 'package:flick/services/artist_name_parser.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/l10n/settings_l10n.dart';

/// Controls how Flick recognises several artists in one display credit.
///
/// This is a library-organisation setting only: the scanner never rewrites
/// tags, and changing a separator re-groups existing rows without a rescan.
class ArtistSeparationSettingsScreen extends ConsumerWidget {
  const ArtistSeparationSettingsScreen({super.key, this.initialSection});

  final String? initialSection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(artistSeparationSettingsProvider);
    final notifier = ref.read(artistSeparationSettingsProvider.notifier);

    return SettingsScaffold(
      title: l10n.englishForFilipino.multiArtistSupport,
      initialSection: initialSection,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(
            l10n.englishForFilipino.artistGrouping,
            sectionId: 'artistGrouping',
          ),
          SettingsCard(
            children: [
              ToggleSetting(
                icon: LucideIcons.users,
                title: l10n.englishForFilipino.recognizeMultipleArtists,
                subtitle:
                    l10n.englishForFilipino.recognizeMultipleArtistsSubtitle,
                value: settings.enabled,
                onChanged: notifier.setEnabled,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            l10n.englishForFilipino.artistSeparators,
            sectionId: 'artistSeparators',
          ),
          SettingsCard(
            children: [
              for (
                var index = 0;
                index < ArtistSeparator.values.length;
                index++
              ) ...[
                if (index > 0) const SettingsDivider(),
                ToggleSetting(
                  icon: _separatorIcon(ArtistSeparator.values[index]),
                  title: _separatorLabel(ArtistSeparator.values[index]),
                  subtitle: l10n.englishForFilipino.artistSeparatorsSubtitle,
                  value: settings.separators.contains(
                    ArtistSeparator.values[index],
                  ),
                  onChanged: (value) => notifier.setSeparator(
                    ArtistSeparator.values[index],
                    value,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            l10n.englishForFilipino.customSeparators,
            sectionId: 'customSeparators',
          ),
          SettingsCard(
            children: [
              ActionButton(
                icon: LucideIcons.plus,
                title: l10n.englishForFilipino.addCustomSeparator,
                subtitle: l10n.englishForFilipino.customSeparatorsSubtitle,
                onTap: () => _addCustomSeparator(context, notifier),
              ),
              if (settings.customSeparators.isEmpty)
                _EmptyNote(text: l10n.englishForFilipino.noCustomSeparators)
              else
                _ChipWrap(
                  values: settings.customSeparators,
                  onRemove: notifier.removeCustomSeparator,
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            l10n.englishForFilipino.artistNameExceptions,
            sectionId: 'artistNameExceptions',
          ),
          SettingsCard(
            children: [
              ActionButton(
                icon: LucideIcons.tag,
                title: l10n.englishForFilipino.addArtistNameException,
                subtitle: l10n.englishForFilipino.artistNameExceptionsSubtitle,
                onTap: () => _addException(context, notifier),
              ),
              if (settings.exceptions.isEmpty)
                _EmptyNote(text: l10n.englishForFilipino.noArtistNameExceptions)
              else
                _ChipWrap(
                  values: settings.exceptions,
                  onRemove: notifier.removeException,
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.reset, sectionId: 'reset'),
          SettingsCard(
            children: [
              ActionButton(
                icon: LucideIcons.rotateCcw,
                title: l10n.englishForFilipino.resetMultiArtistSettings,
                subtitle:
                    l10n.englishForFilipino.resetMultiArtistSettingsSubtitle,
                onTap: () => _reset(context, notifier),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingXs,
            ),
            child: Text(
              l10n.englishForFilipino.multiArtistLibraryOnly,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.navBarHeight + 40),
        ],
      ),
    );
  }

  Future<void> _addCustomSeparator(
    BuildContext context,
    ArtistSeparationNotifier notifier,
  ) async {
    final value = await FlickDialogs.input(
      context,
      title: l10n.englishForFilipino.addCustomSeparator,
      hintText: l10n.englishForFilipino.customSeparatorHint,
      icon: LucideIcons.plus,
      confirmLabel: l10n.add,
      validator: (value) => value.trim().isEmpty
          ? l10n.englishForFilipino.customSeparatorHint
          : null,
    );
    if (value != null) await notifier.addCustomSeparator(value);
  }

  Future<void> _addException(
    BuildContext context,
    ArtistSeparationNotifier notifier,
  ) async {
    final value = await FlickDialogs.input(
      context,
      title: l10n.englishForFilipino.addArtistNameException,
      hintText: l10n.englishForFilipino.artistNameExceptionHint,
      icon: LucideIcons.tag,
      confirmLabel: l10n.add,
      textCapitalization: TextCapitalization.words,
      validator: (value) => value.trim().isEmpty
          ? l10n.englishForFilipino.artistNameExceptionHint
          : null,
    );
    if (value != null) await notifier.addException(value);
  }

  Future<void> _reset(
    BuildContext context,
    ArtistSeparationNotifier notifier,
  ) async {
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.englishForFilipino.resetMultiArtistSettings,
      message: l10n.englishForFilipino.resetMultiArtistSettingsMessage,
      confirmLabel: l10n.reset,
      icon: LucideIcons.rotateCcw,
    );
    if (confirmed) await notifier.reset();
  }

  static String _separatorLabel(ArtistSeparator separator) {
    switch (separator) {
      case ArtistSeparator.semicolon:
        return l10n.englishForFilipino.separatorSemicolon;
      case ArtistSeparator.comma:
        return l10n.englishForFilipino.separatorComma;
      case ArtistSeparator.featuring:
        return l10n.englishForFilipino.separatorFeaturing;
      case ArtistSeparator.ampersand:
        return l10n.englishForFilipino.separatorAmpersand;
      case ArtistSeparator.slash:
        return l10n.englishForFilipino.separatorSlash;
      case ArtistSeparator.plus:
        return l10n.englishForFilipino.separatorPlus;
    }
  }

  static IconData _separatorIcon(ArtistSeparator separator) {
    switch (separator) {
      case ArtistSeparator.semicolon:
      case ArtistSeparator.comma:
        return LucideIcons.textCursorInput;
      case ArtistSeparator.featuring:
        return LucideIcons.users;
      case ArtistSeparator.ampersand:
        return LucideIcons.link;
      case ArtistSeparator.slash:
        return LucideIcons.divide;
      case ArtistSeparator.plus:
        return LucideIcons.plus;
    }
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.values, required this.onRemove});

  final List<String> values;
  final Future<void> Function(String value) onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        AppConstants.spacingXs,
        AppConstants.spacingLg,
        AppConstants.spacingLg,
      ),
      child: Wrap(
        spacing: AppConstants.spacingXs,
        runSpacing: AppConstants.spacingXs,
        children: [
          for (final value in values)
            _ValueChip(value: value, onRemove: () => onRemove(value)),
        ],
      ),
    );
  }
}

class _ValueChip extends StatelessWidget {
  const _ValueChip({required this.value, required this.onRemove});

  final String value;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 4, top: 5, bottom: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppConstants.radiusRound),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.adaptiveTextPrimary),
          ),
          const SizedBox(width: 2),
          IconButton(
            onPressed: onRemove,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            iconSize: 15,
            icon: Icon(LucideIcons.x, color: context.adaptiveTextTertiary),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        0,
        AppConstants.spacingLg,
        AppConstants.spacingLg,
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.adaptiveTextTertiary),
      ),
    );
  }
}
