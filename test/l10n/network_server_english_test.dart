// Network server UI and errors are English in the Taglish locale.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/data/entities/network_server_entity.dart';
import 'package:flick/features/settings/widgets/network_sync_status.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/sources/network_credential_store.dart';
import 'package:flick/services/sources/network_endpoint_policy.dart';
import 'package:flick/services/sources/smb_failure.dart';

void main() {
  setUp(() {
    LocaleController.instance.bindLocale(kFilipinoLocale);
  });

  tearDown(() {
    LocaleController.instance.bindLocale(kFallbackLocale);
  });

  test('network sync labels use English under Taglish', () {
    final english = lookupFlickLocalizations(kFallbackLocale);
    final taglish = lookupFlickLocalizations(kFilipinoLocale);

    expect(
      networkSyncStatusLabel(NetworkSyncStatus.failed),
      english.networkSyncFailed,
    );
    expect(
      networkSyncStatusLabel(NetworkSyncStatus.failed),
      isNot(taglish.networkSyncFailed),
    );
    expect(
      networkSyncStageLabel(NetworkSyncStage.authenticating),
      english.networkSyncStageAuthenticating,
    );
    expect(
      networkSyncModeLabel(NetworkSyncMode.incremental),
      english.networkSyncModeIncremental,
    );
    expect(networkSyncFailureLabel('auth'), english.networkSyncFailureAuth);
    expect(
      networkSyncFailureLabel('auth'),
      isNot(taglish.networkSyncFailureAuth),
    );
  });

  test('network credential errors use English under Taglish', () {
    final english = lookupFlickLocalizations(kFallbackLocale);
    final taglish = lookupFlickLocalizations(kFilipinoLocale);
    final server = NetworkServerEntity()
      ..label = 'Home'
      ..protocol = 'subsonic'
      ..baseUrl = 'http://music.local';

    expect(
      () => NetworkEndpointPolicy.requireAllowed(server),
      throwsA(
        isA<NetworkCredentialException>().having(
          (error) => error.message,
          'message',
          english.serverRequiresHttps,
        ),
      ),
    );
    expect(english.serverRequiresHttps, isNot(taglish.serverRequiresHttps));

    final failure = const SmbFailure('connect', 'auth');
    expect(failure.message, english.smbAuthFailed);
    expect(failure.message, isNot(taglish.smbAuthFailed));
  });

  testWidgets('network sync widgets use English under Taglish', (tester) async {
    final english = lookupFlickLocalizations(kFallbackLocale);
    final taglish = lookupFlickLocalizations(kFilipinoLocale);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Column(
            children: [
              const NetworkSyncStatusChip(status: NetworkSyncStatus.failed),
              NetworkSyncProgressSummary(
                job: NetworkSyncJobSnapshot(
                  serverId: 1,
                  status: NetworkSyncStatus.running,
                  stage: NetworkSyncStage.fetchingTracks,
                  mode: NetworkSyncMode.full,
                  protocol: 'subsonic',
                  generation: 1,
                  queuedAt: DateTime.utc(2026),
                  startedAt: DateTime.utc(2026),
                  totalItems: 10,
                  itemsProcessed: 4,
                  songsProcessed: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text(english.networkSyncFailed), findsOneWidget);
    expect(find.text(taglish.networkSyncFailed), findsNothing);
    expect(find.text(english.networkSyncStageFetchingTracks), findsOneWidget);
    expect(find.text(taglish.networkSyncStageFetchingTracks), findsNothing);
    expect(find.text(english.networkSyncProgressCount(4, 10)), findsOneWidget);
  });
}
