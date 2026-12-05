import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/features/settings/data/language_options.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';

/// Dedicated app-language picker. The choice applies as soon as it is saved
/// and the screen closes; Back leaves the current language untouched.
class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({super.key});

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends State<LanguagePickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  bool _saving = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _searching = !_searching;
      if (!_searching) _searchController.clear();
    });
  }

  Future<void> _choose(Locale? locale) async {
    if (_saving) return;
    if (locale == LocaleController.instance.value) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _saving = true);
    final saved = await LocaleController.instance.trySelect(locale);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.englishForFilipino.languageSaveFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: LocaleController.instance,
      builder: (context, selectedLocale, _) {
        final l10n = context.l10n.englishForFilipino;
        final query = _searchController.text.trim();
        final languages = kLanguageOptions
            .where((option) => languageOptionMatches(option, query, l10n))
            .toList(growable: false);
        final showSystem = languageSystemMatches(query, l10n);
        final noMatches = languages.isEmpty && !showSystem;

        return SettingsScaffold(
          title: l10n.language,
          actions: [
            IconButton(
              tooltip: _searching
                  ? MaterialLocalizations.of(context).closeButtonTooltip
                  : l10n.languageSearchHint,
              onPressed: _toggleSearch,
              icon: Icon(
                _searching ? LucideIcons.x : LucideIcons.search,
                color: context.adaptiveTextPrimary,
              ),
            ),
          ],
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_searching) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppConstants.spacingXs,
                    right: AppConstants.spacingXs,
                    bottom: AppConstants.spacingLg,
                  ),
                  child: Text(
                    l10n.languageSectionDescription,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                ),
              ] else ...[
                _LanguageSearchField(
                  controller: _searchController,
                  hintText: l10n.languageSearchHint,
                  onChanged: (_) => setState(() {}),
                  onClear: () => setState(_searchController.clear),
                ),
                const SizedBox(height: AppConstants.spacingLg),
              ],
              if (showSystem) ...[
                SettingsCard(
                  children: [
                    SelectionSetting(
                      icon: LucideIcons.smartphone,
                      title: l10n.languageSystemDefault,
                      subtitle: l10n.languageSystemDefaultDescription(
                        languageAutonym(LocaleController.instance.deviceLocale),
                      ),
                      selected: selectedLocale == null,
                      onTap: () => _choose(null),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingLg),
              ],
              if (noMatches)
                _EmptyLanguageSearch(message: l10n.languageNoMatches)
              else if (languages.isNotEmpty) ...[
                SettingsSectionHeader(l10n.languageAvailable),
                SettingsCard(
                  children: [
                    for (var index = 0; index < languages.length; index++) ...[
                      if (index > 0) const SettingsDivider(),
                      SelectionSetting(
                        icon: LucideIcons.languages,
                        title: languages[index].autonym,
                        subtitle: languageSubtitle(l10n, languages[index]),
                        selected: selectedLocale == languages[index].locale,
                        onTap: () => _choose(languages[index].locale),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: AppConstants.navBarHeight + 40),
            ],
          ),
        );
      },
    );
  }
}

class _LanguageSearchField extends StatelessWidget {
  const _LanguageSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      borderSide: BorderSide(
        color: context.flickOutlineColor(AppColors.glassBorder),
      ),
    );
    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      style: Theme.of(
        context,
      ).textTheme.bodyLarge?.copyWith(color: context.adaptiveTextPrimary),
      decoration: InputDecoration(
        isDense: true,
        hintText: hintText,
        hintStyle: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: context.adaptiveTextTertiary),
        prefixIcon: Icon(
          LucideIcons.search,
          size: 18,
          color: context.adaptiveTextTertiary,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                onPressed: onClear,
                icon: Icon(
                  LucideIcons.x,
                  size: 18,
                  color: context.adaptiveTextTertiary,
                ),
              ),
        filled: true,
        fillColor: AppColors.surface.withValues(alpha: 0.6),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: AppConstants.spacingMd,
        ),
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          borderSide: BorderSide(color: context.adaptiveTextSecondary),
        ),
      ),
    );
  }
}

class _EmptyLanguageSearch extends StatelessWidget {
  const _EmptyLanguageSearch({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppConstants.spacingXl,
        horizontal: AppConstants.spacingLg,
      ),
      child: Column(
        children: [
          Icon(
            LucideIcons.search,
            size: 28,
            color: context.adaptiveTextTertiary,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
