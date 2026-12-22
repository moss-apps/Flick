import 'package:flick/features/songs/widgets/song_fast_index_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('fast index maps taps to the letter under the pointer', (
    tester,
  ) async {
    final tokens = SongFastIndexOverlay.defaultTokens;
    final tokenToIndex = {
      for (var i = 0; i < tokens.length; i++) tokens[i]: i,
    };
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 26,
              height: 600,
              child: SongFastIndexOverlay(
                tokenToIndex: tokenToIndex,
                onSelect: (token, animate) => selected = token,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    for (final token in tokens) {
      await tester.tapAt(tester.getCenter(find.text(token)));
      await tester.pump();
      expect(selected, token, reason: 'tap centered on $token');
    }
  });
}
