import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/l10n/settings_l10n.dart';

/// One offline Flick Insights topic.
///
/// As with the manual, the structure is `const` and the copy is resolved
/// through functions so every locale is read at runtime instead of freezing
/// the English source into the list.
class InsightTopic {
  final String id;
  final IconData icon;
  final String Function(AppLocalizations) titleOf;
  final String Function(AppLocalizations) shortAnswerOf;
  final String Function(AppLocalizations) howItWorksOf;
  final String Function(AppLocalizations) inPracticeOf;
  final String Function(AppLocalizations) evidenceOf;

  const InsightTopic({
    required this.id,
    required this.icon,
    required this.titleOf,
    required this.shortAnswerOf,
    required this.howItWorksOf,
    required this.inPracticeOf,
    required this.evidenceOf,
  });

  String title(AppLocalizations l10n) => titleOf(l10n);
  String shortAnswer(AppLocalizations l10n) => shortAnswerOf(l10n);
  String howItWorks(AppLocalizations l10n) => howItWorksOf(l10n);
  String inPractice(AppLocalizations l10n) => inPracticeOf(l10n);
  String evidence(AppLocalizations l10n) => evidenceOf(l10n);
}

final List<InsightTopic> kInsightTopics = [
  InsightTopic(
    id: 'lossless',
    icon: LucideIcons.disc3,
    titleOf: (l10n) => l10n.insightLosslessTitle,
    shortAnswerOf: (l10n) => l10n.insightLosslessShort,
    howItWorksOf: (l10n) => l10n.insightLosslessHow,
    inPracticeOf: (l10n) => l10n.insightLosslessPractice,
    evidenceOf: (l10n) => l10n.insightLosslessEvidence,
  ),
  InsightTopic(
    id: 'hi_res',
    icon: LucideIcons.audioLines,
    titleOf: (l10n) => l10n.insightHiResTitle,
    shortAnswerOf: (l10n) => l10n.insightHiResShort,
    howItWorksOf: (l10n) => l10n.insightHiResHow,
    inPracticeOf: (l10n) => l10n.insightHiResPractice,
    evidenceOf: (l10n) => l10n.insightHiResEvidence,
  ),
  InsightTopic(
    id: 'bit_perfect',
    icon: LucideIcons.usb,
    titleOf: (l10n) => l10n.insightBitPerfectTitle,
    shortAnswerOf: (l10n) => l10n.insightBitPerfectShort,
    howItWorksOf: (l10n) => l10n.insightBitPerfectHow,
    inPracticeOf: (l10n) => l10n.insightBitPerfectPractice,
    evidenceOf: (l10n) => l10n.insightBitPerfectEvidence,
  ),
  InsightTopic(
    id: 'sample_rates',
    icon: LucideIcons.activity,
    titleOf: (l10n) => l10n.insightSampleRatesTitle,
    shortAnswerOf: (l10n) => l10n.insightSampleRatesShort,
    howItWorksOf: (l10n) => l10n.insightSampleRatesHow,
    inPracticeOf: (l10n) => l10n.insightSampleRatesPractice,
    evidenceOf: (l10n) => l10n.insightSampleRatesEvidence,
  ),
  InsightTopic(
    id: 'bit_depth',
    icon: LucideIcons.layers,
    titleOf: (l10n) => l10n.insightBitDepthTitle,
    shortAnswerOf: (l10n) => l10n.insightBitDepthShort,
    howItWorksOf: (l10n) => l10n.insightBitDepthHow,
    inPracticeOf: (l10n) => l10n.insightBitDepthPractice,
    evidenceOf: (l10n) => l10n.insightBitDepthEvidence,
  ),
  InsightTopic(
    id: 'eq',
    icon: LucideIcons.slidersHorizontal,
    titleOf: (l10n) => l10n.insightEqTitle,
    shortAnswerOf: (l10n) => l10n.insightEqShort,
    howItWorksOf: (l10n) => l10n.insightEqHow,
    inPracticeOf: (l10n) => l10n.insightEqPractice,
    evidenceOf: (l10n) => l10n.insightEqEvidence,
  ),
  InsightTopic(
    id: 'bluetooth',
    icon: LucideIcons.bluetooth,
    titleOf: (l10n) => l10n.insightBluetoothTitle,
    shortAnswerOf: (l10n) => l10n.insightBluetoothShort,
    howItWorksOf: (l10n) => l10n.insightBluetoothHow,
    inPracticeOf: (l10n) => l10n.insightBluetoothPractice,
    evidenceOf: (l10n) => l10n.insightBluetoothEvidence,
  ),
  InsightTopic(
    id: 'dacs',
    icon: LucideIcons.headphones,
    titleOf: (l10n) => l10n.insightDacsTitle,
    shortAnswerOf: (l10n) => l10n.insightDacsShort,
    howItWorksOf: (l10n) => l10n.insightDacsHow,
    inPracticeOf: (l10n) => l10n.insightDacsPractice,
    evidenceOf: (l10n) => l10n.insightDacsEvidence,
  ),
  InsightTopic(
    id: 'dsd',
    icon: LucideIcons.radio,
    titleOf: (l10n) => l10n.insightDsdTitle,
    shortAnswerOf: (l10n) => l10n.insightDsdShort,
    howItWorksOf: (l10n) => l10n.insightDsdHow,
    inPracticeOf: (l10n) => l10n.insightDsdPractice,
    evidenceOf: (l10n) => l10n.insightDsdEvidence,
  ),
  InsightTopic(
    id: 'loudness',
    icon: LucideIcons.volume2,
    titleOf: (l10n) => l10n.insightLoudnessTitle,
    shortAnswerOf: (l10n) => l10n.insightLoudnessShort,
    howItWorksOf: (l10n) => l10n.insightLoudnessHow,
    inPracticeOf: (l10n) => l10n.insightLoudnessPractice,
    evidenceOf: (l10n) => l10n.insightLoudnessEvidence,
  ),
];

InsightTopic? insightTopicById(String id) {
  for (final topic in kInsightTopics) {
    if (topic.id == id) return topic;
  }
  return null;
}
