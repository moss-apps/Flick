import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The same recovery actions and live progress in onboarding and the app.
class MusicFolderImportPanel extends ConsumerWidget {
  const MusicFolderImportPanel({
    super.key,
    this.foreground,
    this.accent,
    this.accentForeground,
    this.showLibraryCount = false,
    this.showActions = true,
    this.showProgress = true,
  });

  final Color? foreground;
  final Color? accent;
  final Color? accentForeground;
  final bool showLibraryCount;
  final bool showActions;
  final bool showProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(musicFolderImportProvider);
    final notifier = ref.read(musicFolderImportProvider.notifier);
    final l10n = context.l10n.englishForFilipino;
    final color = foreground ?? Theme.of(context).colorScheme.onSurface;
    final actionColor = accent ?? Theme.of(context).colorScheme.primary;
    final onAction =
        accentForeground ??
        (accent == null
            ? Theme.of(context).colorScheme.onPrimary
            : ThemeData.estimateBrightnessForColor(actionColor) ==
                  Brightness.dark
            ? Colors.white
            : Colors.black);
    final count = showLibraryCount
        ? ref.watch(librarySongCountProvider).value
        : null;
    final message = switch (state.status) {
      MusicFolderImportStatus.idle =>
        count != null && count > 0
            ? l10n.musicImportLibraryCount(count)
            : l10n.musicImportPrivacy,
      MusicFolderImportStatus.picking => l10n.musicImportPicking,
      MusicFolderImportStatus.scanning => l10n.musicImportScanning,
      MusicFolderImportStatus.stopping => l10n.musicImportStopping,
      MusicFolderImportStatus.imported => l10n.musicImportLibraryCount(
        count ?? state.progress?.songsFound ?? 0,
      ),
      MusicFolderImportStatus.empty => l10n.musicImportEmpty,
      MusicFolderImportStatus.cancelled => l10n.musicImportCancelled,
      MusicFolderImportStatus.unavailable =>
        state.progress?.unavailableMessage ??
            state.progress?.primaryIssue?.message ??
            state.issue?.message ??
            l10n.musicImportUnavailable,
      MusicFolderImportStatus.failed =>
        state.issue?.message ?? l10n.musicImportFailed,
      MusicFolderImportStatus.overlapping => l10n.musicImportOverlapping,
      MusicFolderImportStatus.busy => l10n.musicImportBusy,
      MusicFolderImportStatus.interrupted => l10n.musicImportInterrupted,
    };
    final canRetry =
        state.folderUri != null &&
        {
          MusicFolderImportStatus.failed,
          MusicFolderImportStatus.unavailable,
          MusicFolderImportStatus.cancelled,
          MusicFolderImportStatus.interrupted,
          MusicFolderImportStatus.busy,
        }.contains(state.status);
    final scanning = state.status == MusicFolderImportStatus.scanning;
    final progress = state.progress;
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: actionColor,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      alignment: AlignmentDirectional.centerStart,
    );
    final chooseStyle = FilledButton.styleFrom(
      backgroundColor: actionColor,
      foregroundColor: onAction,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: accent == null
          ? null
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
    );

    return DefaultTextStyle.merge(
      style: TextStyle(color: color, fontSize: 15, height: 1.4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(liveRegion: true, child: Text(message)),
          if (state.folderName != null) ...[
            const SizedBox(height: 6),
            Text(state.folderName!),
          ],
          if (scanning && showProgress) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progress != null && progress.totalFiles > 0
                  ? progress.progressFraction
                  : null,
              color: actionColor,
              backgroundColor: color.withValues(alpha: .18),
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              Text(
                progress.phase ?? l10n.musicImportFound(progress.songsFound),
              ),
              if (progress.totalFiles > 0)
                Text(
                  l10n.musicImportProcessed(
                    progress.filesProcessed,
                    progress.totalFiles,
                  ),
                ),
              if (progress.availableTracks != null &&
                  progress.availableTracks! > 0)
                Text(
                  state.scanProgress != null ||
                          progress.isEnrichmentRunning
                      ? l10n.scanTracksAvailableEnriching(
                          progress.availableTracks!,
                        )
                      : l10n.scanTracksAvailable(progress.availableTracks!),
                ),
            ],
          ],
          if (showActions) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (scanning)
                  TextButton(
                    style: buttonStyle,
                    onPressed: notifier.stop,
                    child: Text(l10n.stop),
                  )
                else if (!state.isBusy) ...[
                  if (canRetry)
                    TextButton(
                      style: buttonStyle,
                      onPressed: notifier.retry,
                      child: Text(l10n.retry),
                    ),
                  FilledButton(
                    style: chooseStyle,
                    onPressed: notifier.chooseFolder,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.folderOpen, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            state.status == MusicFolderImportStatus.empty ||
                                    state.status ==
                                        MusicFolderImportStatus.imported
                                ? l10n.musicImportChooseAnother
                                : l10n.musicImportChooseFolder,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens a bounded, scrollable status surface before launching Android's picker.
/// Dismissing it never cancels an import.
Future<void> showMusicFolderImport(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final state = container.read(musicFolderImportProvider);
  final notifier = container.read(musicFolderImportProvider.notifier);
  final sheet = showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.englishForFilipino.onboardingLibraryTitle
                          .replaceAll('\n', ' '),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.close,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const MusicFolderImportPanel(showLibraryCount: true),
            ],
          ),
        ),
      ),
    ),
  );
  if ({
    MusicFolderImportStatus.idle,
    MusicFolderImportStatus.cancelled,
    MusicFolderImportStatus.empty,
    MusicFolderImportStatus.imported,
  }.contains(state.status)) {
    unawaited(notifier.chooseFolder());
  }
  await sheet;
}
