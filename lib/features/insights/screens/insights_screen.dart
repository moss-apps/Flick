import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/features/insights/data/insights_data.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';

/// Optional, offline index of plain-language audio explanations.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: l10n.flickInsights,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingXs,
            ),
            child: Text(
              l10n.insightsIntro,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.adaptiveTextSecondary,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsCard(
            children: [
              for (var i = 0; i < kInsightTopics.length; i++) ...[
                if (i > 0) const SettingsDivider(),
                _InsightTopicTile(topic: kInsightTopics[i]),
              ],
            ],
          ),
          const SizedBox(height: AppConstants.navBarHeight + 40),
        ],
      ),
    );
  }
}

class _InsightTopicTile extends StatelessWidget {
  const _InsightTopicTile({required this.topic});

  final InsightTopic topic;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.tap();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => InsightDetailScreen(topic: topic),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SettingsIcon(icon: topic.icon),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title(l10n),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      topic.shortAnswer(l10n),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  LucideIcons.chevronRight,
                  color: context.adaptiveTextTertiary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One topic rendered as four calm, readable sections.
class InsightDetailScreen extends StatelessWidget {
  const InsightDetailScreen({super.key, required this.topic});

  final InsightTopic topic;

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: l10n.flickInsights,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingXs,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    topic.icon,
                    size: 24,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Expanded(
                  child: Text(
                    topic.title(l10n),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: context.adaptiveTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          _InsightSection(
            title: l10n.insightShortAnswer,
            body: topic.shortAnswer(l10n),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          _InsightSection(
            title: l10n.insightHowItWorks,
            body: topic.howItWorks(l10n),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          _InsightSection(
            title: l10n.insightInPractice,
            body: topic.inPractice(l10n),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          _InsightSection(
            title: l10n.insightEvidence,
            body: topic.evidence(l10n),
          ),
          const SizedBox(height: AppConstants.navBarHeight + 40),
        ],
      ),
    );
  }
}

class _InsightSection extends StatelessWidget {
  const _InsightSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(title),
        SettingsCard(
          children: [
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Text(
                  body,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: context.adaptiveTextPrimary,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
