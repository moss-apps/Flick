import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/widgets/common/music_folder_import_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Import extends MusicFolderImportNotifier {
  @override
  MusicFolderImportState build() => const MusicFolderImportState();

  void show(MusicFolderImportStatus status, {ScanIssue? issue}) {
    state = MusicFolderImportState(
      status: status,
      folderUri: 'content://music',
      folderName: 'Music',
      issue: issue,
      progress: ScanProgress(
        songsFound: 2,
        filesProcessed: 2,
        totalFiles: 3,
        issues: issue == null ? const [] : [issue],
      ),
    );
  }
}

void main() {
  testWidgets('every import state keeps recovery reachable with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final importer = _Import();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          musicFolderImportProvider.overrideWith(() => importer),
          librarySongCountProvider.overrideWith((ref) async => 0),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(
            body: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: MusicFolderImportPanel(),
              ),
            ),
          ),
        ),
      ),
    );
    final copy = lookupFlickLocalizations(const Locale('zh'));
    for (final status in MusicFolderImportStatus.values) {
      importer.show(status);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: status.name);
      if (status == MusicFolderImportStatus.scanning) {
        expect(find.text(copy.stop), findsOneWidget);
        final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bar.value, closeTo(2 / 3, .001));
      } else if ({
        MusicFolderImportStatus.failed,
        MusicFolderImportStatus.cancelled,
        MusicFolderImportStatus.unavailable,
        MusicFolderImportStatus.interrupted,
        MusicFolderImportStatus.busy,
      }.contains(status)) {
        expect(find.text(copy.retry), findsOneWidget);
      } else if (status == MusicFolderImportStatus.idle) {
        expect(
          find.widgetWithText(FilledButton, copy.musicImportChooseFolder),
          findsOneWidget,
        );
      } else if (status == MusicFolderImportStatus.picking ||
          status == MusicFolderImportStatus.stopping) {
        expect(find.byType(TextButton), findsNothing);
      }
      for (final finder in [
        ...find
            .byType(TextButton)
            .evaluate()
            .map((button) => find.byWidget(button.widget)),
        ...find
            .byType(FilledButton)
            .evaluate()
            .map((button) => find.byWidget(button.widget)),
      ]) {
        await tester.ensureVisible(finder);
        expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
        expect(finder.hitTestable(), findsOneWidget);
      }
      if ({
        MusicFolderImportStatus.idle,
        MusicFolderImportStatus.imported,
        MusicFolderImportStatus.empty,
        MusicFolderImportStatus.failed,
        MusicFolderImportStatus.cancelled,
        MusicFolderImportStatus.unavailable,
        MusicFolderImportStatus.interrupted,
        MusicFolderImportStatus.busy,
      }.contains(status)) {
        expect(find.byType(FilledButton), findsOneWidget, reason: status.name);
      }
    }
  });

  testWidgets('lost folder permission offers restore instead of a stale retry', (
    tester,
  ) async {
    final importer = _Import();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          musicFolderImportProvider.overrideWith(() => importer),
          librarySongCountProvider.overrideWith((ref) async => 0),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MusicFolderImportPanel()),
        ),
      ),
    );
    final copy = lookupFlickLocalizations(const Locale('zh'));
    importer.show(
      MusicFolderImportStatus.unavailable,
      issue: ScanIssue(
        kind: ScanIssueKind.permission,
        message: 'Folder access was lost',
        folderName: 'Music',
      ),
    );
    await tester.pump();

    expect(find.text(copy.retry), findsNothing);
    expect(
      find.widgetWithText(FilledButton, copy.restoreFolderAccess),
      findsOneWidget,
    );
  });
}
