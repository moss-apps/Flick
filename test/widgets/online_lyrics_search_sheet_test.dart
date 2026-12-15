import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/player/widgets/online_lyrics_search_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/online_lyrics_service.dart';

const _headers = {'content-type': 'application/json; charset=utf-8'};

const _song = Song(
  id: 'progressive-test',
  title: 'Progressive Song 7af3',
  artist: 'Progressive Artist 7af3',
  duration: Duration(minutes: 3, seconds: 30),
  fileType: 'FLAC',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('GoogleSansFlex')
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Bold.ttf')))
        .load();
  });

  testWidgets('shows the first result while slower sources are still loading', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1200);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final searchCompleter = Completer<http.Response>();
    final lyricsPlusCompleter = Completer<http.Response>();

    final service = OnlineLyricsService(
      client: MockClient((request) async {
        if (request.url.host == 'lrclib.net') {
          if (request.url.path == '/api/get') {
            return http.Response(
              jsonEncode({
                'id': 8101,
                'trackName': _song.title,
                'artistName': _song.artist,
                'duration': 210,
                'instrumental': false,
                'plainLyrics':
                    'First progressive line\nSecond progressive line',
                'syncedLyrics':
                    '[00:01.00]First progressive line\n'
                    '[00:02.00]Second progressive line',
              }),
              200,
              headers: _headers,
            );
          }
          if (request.url.path == '/api/search') {
            return searchCompleter.future;
          }
        }
        if (request.url.host == 'lyricsplus.prjktla.my.id') {
          return lyricsPlusCompleter.future;
        }
        throw StateError('Unexpected request: ${request.url}');
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: kFallbackLocale,
        supportedLocales: kSupportedLocales,
        localizationsDelegates: kAppLocalizationsDelegates,
        builder: (context, child) {
          LocaleController.instance.bind(AppLocalizations.of(context));
          return child!;
        },
        home: Scaffold(
          body: SizedBox(
            height: 1000,
            child: OnlineLyricsSearchSheet(
              song: _song,
              lyricsService: LyricsService(),
              onlineService: service,
            ),
          ),
        ),
      ),
    );

    // LRCLIB exact resolves immediately; the catalog search and LyricsPlus stay
    // pending, so the sheet must already be showing results and the footer.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('results-skeleton')), findsNothing);
    expect(find.byKey(const ValueKey('results-list')), findsOneWidget);
    expect(find.textContaining('First progressive line'), findsWidgets);
    expect(find.text(l10n.searchingOtherLyricsSources), findsOneWidget);

    searchCompleter.complete(
      http.Response(
        jsonEncode([
          {
            'id': 8102,
            'trackName': 'Progressive Song (Live)',
            'artistName': _song.artist,
            'albumName': 'Progressive Live',
            'duration': 215,
            'instrumental': false,
            'plainLyrics': 'A live line',
            'syncedLyrics': '[00:01.00]A live line',
          },
        ]),
        200,
        headers: _headers,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Progressive Song (Live)'), findsOneWidget);
    // LyricsPlus is still in flight.
    expect(find.text(l10n.searchingOtherLyricsSources), findsOneWidget);

    lyricsPlusCompleter.complete(
      http.Response(
        jsonEncode({
          'ttml':
              '<tt><body><div><p begin="1s">'
              '<span begin="1s">LyricsPlus</span> '
              '<span begin="2s">line</span>'
              '</p></div></body></tt>',
        }),
        200,
        headers: _headers,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('<00:02.00>line'), findsOneWidget);
    expect(find.text(l10n.searchingOtherLyricsSources), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cached lyrics render immediately without any network request', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1200);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // The previous test populated every auto-mode lane in the static cache.
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        throw StateError(
          'Cached search must not hit the network: ${request.url}',
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: kFallbackLocale,
        supportedLocales: kSupportedLocales,
        localizationsDelegates: kAppLocalizationsDelegates,
        builder: (context, child) {
          LocaleController.instance.bind(AppLocalizations.of(context));
          return child!;
        },
        home: Scaffold(
          body: SizedBox(
            height: 1000,
            child: OnlineLyricsSearchSheet(
              song: _song,
              lyricsService: LyricsService(),
              onlineService: service,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('results-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('results-skeleton')), findsNothing);
    expect(find.text(l10n.searchingOtherLyricsSources), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
