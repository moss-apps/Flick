import 'package:flutter/material.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/audio_path_summary.dart';

/// Plain-language "Your audio path" summary shown at the top of the Audio
/// Signal Path sheet for every route, including when diagnostics are missing.
class AudioPathSummaryCard extends StatelessWidget {
  final AudioPathSummary summary;

  const AudioPathSummaryCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final explanation = _explanationText(summary.explanation);
    final scope = _scopeText(summary.evidenceScope);
    final identity = _identityText(summary);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.audioPathSummaryTitle,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.adaptiveTextPrimary,
            ),
          ),
          const SizedBox(height: 7),
          _buildRow(context, l10n.source, _sourceText()),
          _buildRow(
            context,
            l10n.audioPathProcessing,
            _processingText(summary.processing),
          ),
          _buildRow(context, l10n.output, _outputText()),
          const SizedBox(height: 6),
          Text(
            explanation,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              height: 1.35,
              color: context.adaptiveTextSecondary,
            ),
          ),
          if (summary.checkState == AudioPathCheckState.directUsbPassed ||
              summary.checkState == AudioPathCheckState.directUsbIncomplete ||
              summary.checkState ==
                  AudioPathCheckState.directUsbBitPerfectOff) ...[
            const SizedBox(height: 7),
            _buildEvidenceLine(
              context,
              icon: summary.checkState == AudioPathCheckState.directUsbPassed
                  ? Icons.check_circle_outline_rounded
                  : Icons.info_outline_rounded,
              color: summary.checkState == AudioPathCheckState.directUsbPassed
                  ? Colors.green.shade400
                  : Colors.amber.shade400,
              text: switch (summary.checkState) {
                AudioPathCheckState.directUsbPassed =>
                  l10n.audioPathChecksPassed,
                AudioPathCheckState.directUsbBitPerfectOff =>
                  l10n.audioPathChecksBitPerfectOff,
                _ => l10n.audioPathChecksIncomplete,
              },
            ),
          ],
          if (scope != null) ...[
            const SizedBox(height: 3),
            Text(
              '${l10n.evidenceScope}: $scope',
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 11,
                color: context.adaptiveTextSecondary,
              ),
            ),
          ],
          const SizedBox(height: 3),
          Text(
            '${l10n.sourceToWireIdentity}: $identity',
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 11,
              color: context.adaptiveTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 12,
                color: context.adaptiveTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidenceLine(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  String _sourceText() {
    final parts = <String>[];
    if (summary.sourceFormat != null) parts.add(summary.sourceFormat!);
    if (summary.isDsd) {
      if (summary.sourceDsdRateLabel != null) {
        parts.add(summary.sourceDsdRateLabel!);
      }
    } else {
      if (summary.sourceBitDepth != null) {
        parts.add('${summary.sourceBitDepth}-bit');
      }
      if (summary.sourceSampleRate != null) {
        parts.add(_formatHz(summary.sourceSampleRate!));
      }
    }
    if (parts.isEmpty) return l10n.unknown;
    return parts.join(' · ');
  }

  String _processingText(AudioPathProcessingState state) {
    switch (state) {
      case AudioPathProcessingState.bypassed:
        return l10n.audioProcessingBypassed;
      case AudioPathProcessingState.resampling:
        return l10n.audioProcessingResampling;
      case AudioPathProcessingState.dsdNative:
        return l10n.nativeDsd;
      case AudioPathProcessingState.dsdDop:
        return l10n.dop;
      case AudioPathProcessingState.dsdToPcm:
        return l10n.audioProcessingDsdToPcm;
      case AudioPathProcessingState.volumeOnly:
        return l10n.audioProcessingVolumeOnly;
      case AudioPathProcessingState.dspActive:
        return l10n.audioProcessingDspActive;
      case AudioPathProcessingState.fallback:
        return l10n.audioProcessingFallback;
      case AudioPathProcessingState.notReported:
        return l10n.audioProcessingNotReported;
      case AudioPathProcessingState.unknown:
        return l10n.unknown;
    }
  }

  String _outputText() {
    final parts = <String>[];
    if (summary.outputDeviceLabel != null) {
      parts.add(summary.outputDeviceLabel!);
    }
    if (summary.outputRouteLabel != null &&
        summary.outputRouteLabel != summary.outputDeviceLabel) {
      parts.add(summary.outputRouteLabel!);
    }
    final reported = summary.displayOutputSampleRate;
    if (reported != null) {
      parts.add(_formatHz(reported));
    } else if (summary.requestedOutputSampleRate != null) {
      parts.add(
        '${l10n.requestedOutputRate}: ${_formatHz(summary.requestedOutputSampleRate!)}',
      );
    }
    if (parts.isEmpty) return l10n.unknown;
    return parts.join(' · ');
  }

  String? _scopeText(BitPerfectEvidenceScope? scope) {
    switch (scope) {
      case BitPerfectEvidenceScope.directUsbConfigurationAndHealth:
        return l10n.configurationPlusHealth;
      case BitPerfectEvidenceScope.managedConfigurationOnly:
        return l10n.configurationOnly;
      case BitPerfectEvidenceScope.unavailable:
      case null:
        return null;
    }
  }

  String _identityText(AudioPathSummary summary) {
    switch (summary.identityState) {
      case AudioPathIdentityState.notMeasured:
        return l10n.notMeasured;
      case AudioPathIdentityState.reported:
        final trimmed = summary.sourceToWireIdentity?.trim();
        return trimmed == null || trimmed.isEmpty ? l10n.unknown : trimmed;
      case AudioPathIdentityState.unknown:
        return l10n.unknown;
    }
  }

  String _explanationText(AudioPathExplanation explanation) {
    switch (explanation) {
      case AudioPathExplanation.directUsbPassed:
        return l10n.audioPathExplanationDirectUsbPassed;
      case AudioPathExplanation.directUsbIncomplete:
        return l10n.audioPathExplanationDirectUsbIncomplete;
      case AudioPathExplanation.resampling:
        return l10n.audioPathExplanationResampling;
      case AudioPathExplanation.dsdNative:
        return l10n.audioPathExplanationDsdNative;
      case AudioPathExplanation.dsdDop:
        return l10n.audioPathExplanationDsdDop;
      case AudioPathExplanation.dsdToPcm:
        return l10n.audioPathExplanationDsdToPcm;
      case AudioPathExplanation.volumeOnly:
        return l10n.audioPathExplanationVolumeOnly;
      case AudioPathExplanation.dspActive:
        return l10n.audioPathExplanationDspActive;
      case AudioPathExplanation.fallback:
        return l10n.audioPathExplanationFallback;
      case AudioPathExplanation.managedConfigurationOnly:
        return l10n.audioPathExplanationManaged;
      case AudioPathExplanation.androidManagedShared:
        return l10n.audioPathExplanationAndroidShared;
      case AudioPathExplanation.noDiagnostics:
        return l10n.audioPathExplanationNoDiagnostics;
    }
  }

  static String _formatHz(int rate) {
    if (rate >= 1000000) {
      return l10n.mhz((rate / 1000000).toStringAsFixed(2));
    } else if (rate >= 1000) {
      return l10n.khz2((rate / 1000).toStringAsFixed(1));
    }
    return l10n.hz(rate);
  }
}
