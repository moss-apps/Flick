import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flick/widgets/common/floating_scan_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final controller = ScanSessionController.instance;
    controller.end();
    controller.completed.value = false;
  });

  testWidgets('shows active network sync indeterminate progress and cancel', (
    tester,
  ) async {
    var cancelled = false;
    final job = NetworkSyncJobSnapshot(
      serverId: 2,
      status: NetworkSyncStatus.running,
      stage: NetworkSyncStage.discovering,
      mode: NetworkSyncMode.full,
      protocol: 'webdav',
      generation: 1,
      queuedAt: DateTime(2026, 1, 1),
      startedAt: DateTime(2026, 1, 1),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: FloatingScanProgress(
            networkSyncJob: job,
            onCancelNetworkSync: () => cancelled = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('floating_scan_bubble')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('floating_scan_bubble')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('floating_scan_card')), findsOneWidget);
    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, isNull);

    await tester.tap(find.byType(TextButton).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(cancelled, isTrue);
  });
}
