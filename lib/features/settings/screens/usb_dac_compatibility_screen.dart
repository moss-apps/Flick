import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/widgets/common/brand_icon.dart';

import '../widgets/settings_external_link.dart';
import '../widgets/settings_scroll_target.dart';
import '../widgets/settings_widgets.dart';

class UsbDacCompatibilityScreen extends StatelessWidget {
  const UsbDacCompatibilityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Keep reports alphabetical by model. Sources: user reports from the
    // Discord compatibility board, confirmed fixes in GitHub issues, and
    // docs/audio/playback-fidelity.md.
    final reports = [
      const _CompatibilityReport('FiiO E10K-TC'),
      const _CompatibilityReport('FiiO JadeAudio JA11'),
      const _CompatibilityReport('Fosi Audio DS2 2024'),
      const _CompatibilityReport('iBasso DC04U'),
      const _CompatibilityReport('iFi hip-dac 3'),
      const _CompatibilityReport('JCALLY JM45'),
      const _CompatibilityReport('JCALLY JM6'),
      const _CompatibilityReport('JCALLY JM7'),
      _CompatibilityReport(
        'KT-Micro KT-384/32 HI-FI',
        l10n.usbDacCompatibilityReportedOn('Redmi 12C · Android 14'),
      ),
      const _CompatibilityReport(
        'MoKo KM-HIFI-384KHZ',
        'CX31993 DAC + MAX97220 amp',
      ),
      _CompatibilityReport(
        'MOONDROP Dawn Pro',
        l10n.usbDacCompatibilityStereoReport(
          'DoP (DSD64)',
          'Nothing Phone (1)',
        ),
      ),
      const _CompatibilityReport('MOONDROP Dawn Pro 2'),
      const _CompatibilityReport('MOONDROP ECHO-A'),
      const _CompatibilityReport('SMSL SU-1'),
      _CompatibilityReport(
        'TRN Black Pearl',
        l10n.usbDacCompatibilityReportedOn(
          'Samsung Galaxy A52s · Huawei P40 Pro',
        ),
      ),
      _CompatibilityReport(
        'UGREEN CM720',
        l10n.usbDacCompatibilityReportedOn('Honor 70 · Android 14'),
      ),
      _CompatibilityReport(
        'UGREEN CM721',
        l10n.usbDacCompatibilityReportedOn('OnePlus 15 · Android 17'),
      ),
      const _CompatibilityReport('Yunji CS43198PRO'),
    ];
    final textTheme = Theme.of(context).textTheme;
    final bodyStyle = textTheme.bodyMedium?.copyWith(
      color: context.adaptiveTextSecondary,
      height: 1.45,
    );
    final detailStyle = textTheme.bodySmall?.copyWith(
      color: context.adaptiveTextSecondary,
      height: 1.45,
    );

    return SettingsScaffold(
      title: l10n.usbDacCompatibility,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingXs,
            ),
            child: Text(l10n.usbDacCompatibilityScope, style: bodyStyle),
          ),
          const SizedBox(height: AppConstants.spacingXl),
          SettingsSectionHeader(l10n.usbDacCompatibilityReportedWorking),
          SettingsCard(
            children: [
              for (final (index, report) in reports.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: AppConstants.spacingLg,
                    color: AppColors.glassBorder,
                  ),
                _CompatibilityReportTile(
                  model: report.model,
                  setup: report.setup,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppConstants.spacingXl),
          SettingsSectionHeader(l10n.usbDacCompatibilityShareResult),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingXs,
            ),
            child: Text(
              l10n.usbDacCompatibilityReportDetails,
              style: detailStyle,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          SettingsCard(
            children: [
              _ReportLink(
                asset: BrandAssets.github,
                title: l10n.usbDacCompatibilityGitHubDiscussions,
                subtitle: l10n.usbDacCompatibilityMyDacWorks,
                url: '$flickGitHubUrl/discussions',
              ),
              const SettingsDivider(),
              _ReportLink(
                asset: BrandAssets.discord,
                title: l10n.discord,
                subtitle: l10n.usbDacCompatibilityMyDacWorks,
                url: flickDiscordUrl,
              ),
              const SettingsDivider(),
              _ReportLink(
                asset: BrandAssets.github,
                title: l10n.usbDacCompatibilityGitHubIssues,
                subtitle: l10n.usbDacCompatibilityMyDacDoesNotWork,
                url: '$flickGitHubUrl/issues/new/choose',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompatibilityReport {
  const _CompatibilityReport(this.model, [this.setup]);

  final String model;
  final String? setup;
}

class _CompatibilityReportTile extends StatelessWidget {
  const _CompatibilityReportTile({required this.model, this.setup});

  final String model;
  final String? setup;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final detail = setup;

    return SettingsSearchAnchor(
      titles: [model],
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingLg,
          vertical: AppConstants.spacingMd,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    model,
                    style: textTheme.titleMedium?.copyWith(
                      color: context.adaptiveTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppConstants.spacingSm),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const ExcludeSemantics(
                child: Icon(
                  LucideIcons.check,
                  size: 14,
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportLink extends StatelessWidget {
  const _ReportLink({
    required this.asset,
    required this.title,
    required this.subtitle,
    required this.url,
  });

  final String asset;
  final String title;
  final String subtitle;
  final String url;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.tap();
          openSettingsExternalLink(context, url);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingLg,
            vertical: AppConstants.spacingMd,
          ),
          child: Row(
            children: [
              SettingsIcon(icon: LucideIcons.messageCircle, asset: asset),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Icon(
                LucideIcons.externalLink,
                size: 18,
                color: context.adaptiveTextTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
