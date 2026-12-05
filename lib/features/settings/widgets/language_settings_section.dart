import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/features/settings/data/language_options.dart';
import 'package:flick/features/settings/screens/language_picker_screen.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';

/// The language summary row and the Taglish-only Baybayin preference.
///
/// The list itself lives in [LanguagePickerScreen] so adding languages never
/// makes the Interface screen longer.
class LanguageSettingsSection extends StatelessWidget {
  const LanguageSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: LocaleController.instance,
      builder: (context, selectedLocale, _) {
        final l10n = context.l10n.englishForFilipino;
        final summary = selectedLocale == null
            ? '${l10n.languageSystemDefault} · '
                  '${languageAutonym(LocaleController.instance.deviceLocale)}'
            : languageAutonym(selectedLocale);
        final taglishActive =
            Localizations.localeOf(context).languageCode == 'tl';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsCard(
              children: [
                NavigationSetting(
                  icon: LucideIcons.languages,
                  title: l10n.languageChoose,
                  subtitle: summary,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LanguagePickerScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            if (taglishActive) ...[
              const SizedBox(height: AppConstants.spacingSm),
              SettingsCard(
                children: [
                  ToggleSetting(
                    icon: LucideIcons.type,
                    title: l10n.baybayinHeadings,
                    subtitle: l10n.baybayinHeadingsDescription,
                    value: LocaleController.instance.baybayinHeadings,
                    onChanged: LocaleController.instance.setBaybayinHeadings,
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
