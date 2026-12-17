import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flick/widgets/common/music_folder_import_panel.dart';
import 'package:flick/widgets/common/scan_progress_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _DashboardImport extends MusicFolderImportNotifier {
  int? _generation;

  @override
  MusicFolderImportState build() => const MusicFolderImportState();

  @override
  Future<void> chooseFolder() async {
    final session = ScanSessionController.instance;
    final generation = _generation = session.begin(
      title: 'Music',
      kind: ScanSessionKind.scan,
      onCancel: () {},
    );
    final progress = ScanProgress(
      songsFound: 2,
      filesProcessed: 2,
      totalFiles: 3,
      currentFolder: 'Music',
    );
    session.update(generation, progress);
    session.overlayDismissed(generation);
    state = MusicFolderImportState(
      status: MusicFolderImportStatus.scanning,
      folderUri: 'content://music/tree/primary%3AMusic',
      folderName: 'Music',
      progress: progress,
    );
  }

  void complete() {
    final session = ScanSessionController.instance;
    final generation = _generation;
    if (generation != null && session.isCurrent(generation)) {
      session.markCompleted();
      session.end(generation);
    }
    state = const MusicFolderImportState(
      status: MusicFolderImportStatus.imported,
      folderUri: 'content://music/tree/primary%3AMusic',
      folderName: 'Music',
    );
  }
}

Future<void> _pumpHost(
  WidgetTester tester,
  _DashboardImport importer,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        musicFolderImportProvider.overrideWith(() => importer),
        librarySongCountProvider.overrideWith((ref) async => 0),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showMusicFolderImport(context),
              child: const Text('start'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  final session = ScanSessionController.instance;

  setUp(() {
    session.end();
    session.completed.value = false;
  });

  tearDown(() {
    session.end();
    session.completed.value = false;
  });

  testWidgets(
    'folder import hands off to the shared dashboard and minimizes to the pill',
    (tester) async {
      final importer = _DashboardImport();
      await _pumpHost(tester, importer);
      final copy = lookupFlickLocalizations(const Locale('en'));

      await tester.tap(find.text('start'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(ScanProgressDashboard), findsOneWidget);
      expect(find.text(copy.files(2, 3)), findsOneWidget);
      expect(find.byType(MusicFolderImportPanel), findsNothing);
      expect(session.isVisible, isTrue);

      await tester.ensureVisible(find.text(copy.minimize));
      await tester.pump();
      await tester.tap(find.text(copy.minimize));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ScanProgressDashboard), findsNothing);
      expect(session.isActive, isTrue);
      expect(session.isVisible, isTrue);
    },
  );

  testWidgets('completed import closes the dashboard without a second card', (
    tester,
  ) async {
    final importer = _DashboardImport();
    await _pumpHost(tester, importer);

    await tester.tap(find.text('start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ScanProgressDashboard), findsOneWidget);

    importer.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ScanProgressDashboard), findsNothing);
    expect(find.byType(MusicFolderImportPanel), findsNothing);
    expect(session.isActive, isFalse);
    expect(session.completed.value, isTrue);
  });
}
