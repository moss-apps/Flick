import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('long press on artwork invokes the lyrics shortcut', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var longPresses = 0;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: kFallbackLocale,
          supportedLocales: kSupportedLocales,
          localizationsDelegates: kAppLocalizationsDelegates,
          home: Scaffold(
            body: Center(
              child: AlbumArtBox(
                song: const Song(
                  id: 'song',
                  title: 'Track',
                  artist: 'Artist',
                  duration: Duration(minutes: 3),
                  fileType: 'FLAC',
                ),
                size: 240,
                showFrame: false,
                motionArtEnabled: false,
                onLongPress: () => longPresses++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.longPress(find.byType(AlbumArtBox));
    await tester.pump();

    expect(longPresses, 1);
  });
}
