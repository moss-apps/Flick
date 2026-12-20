import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/online_lyrics_parser.dart';

void main() {
  group('OnlineLyricsParser TTML', () {
    test('converts line and word timings to enhanced LRC', () {
      final parsed = OnlineLyricsParser.parseTtml('''
<tt xmlns="http://www.w3.org/ns/ttml">
  <body><div>
    <p begin="1.0s" end="4.0s">
      <span begin="1.0s" end="1.5s">Hello</span>
      <span begin="1.5s" end="2.0s">world</span>
    </p>
    <p begin="00:00:05.500" end="00:00:07.000">
      <span begin="00:00:05.500">Second</span>
      <span begin="00:00:06.000">line</span>
    </p>
  </div></body>
</tt>
''');

      expect(parsed.plainLyrics, 'Hello world\nSecond line');
      expect(parsed.syncedLyrics, contains('[00:01.00]'));
      expect(parsed.syncedLyrics, contains('<00:01.00>Hello'));
      expect(parsed.syncedLyrics, contains('<00:01.50>world'));
      expect(parsed.syncedLyrics, contains('[00:05.50]'));
    });

    test('keeps line-synced lyrics when words have no timing', () {
      final parsed = OnlineLyricsParser.parseTtml('''
<tt><body><div>
  <p begin="2s">Just a line</p>
</div></body></tt>
''');

      expect(parsed.syncedLyrics, '[00:02.00]Just a line');
      expect(parsed.plainLyrics, 'Just a line');
    });

    test('keeps untimed TTML as plain lyrics', () {
      final parsed = OnlineLyricsParser.parseTtml('''
<tt><body><div>
  <p>Just a line</p>
</div></body></tt>
''');

      expect(parsed.syncedLyrics, isNull);
      expect(parsed.plainLyrics, 'Just a line');
    });

    test('does not insert spaces between CJK word spans', () {
      final parsed = OnlineLyricsParser.parseTtml('''
<tt><body><div>
  <p begin="1s">
    <span begin="1s">星</span><span begin="1.5s">光</span>
  </p>
</div></body></tt>
''');

      expect(parsed.plainLyrics, '星光');
      expect(parsed.syncedLyrics, contains('<00:01.50>光'));
    });

    test('returns empty for malformed TTML', () {
      final parsed = OnlineLyricsParser.parseTtml('<tt><body>');
      expect(parsed.isEmpty, isTrue);
    });

    test('ignores non-finite, negative, or overflowing TTML timestamps', () {
      final parsed = OnlineLyricsParser.parseTtml('''
<tt><body><div>
  <p begin="NaN">First</p>
  <p begin="Infinity">Second</p>
  <p begin="1e308s">Third</p>
  <p begin="-1.5s">Negative</p>
  <p begin="00:-01.00">Negative clock</p>
  <p begin="1e18s">Overflowing</p>
  <p begin="2s">Fourth</p>
</div></body></tt>
''');

      expect(
        parsed.plainLyrics,
        'First\nSecond\nThird\nNegative\nNegative clock\nOverflowing\nFourth',
      );
      expect(
        parsed.syncedLyrics,
        'First\nSecond\nThird\nNegative\nNegative clock\nOverflowing\n'
        '[00:02.00]Fourth',
      );
    });
  });

  group('OnlineLyricsParser QRC', () {
    test('converts QRC words into enhanced LRC', () {
      final parsed = OnlineLyricsParser.parseQrc('''
<QrcInfos><LyricInfo><Lyric_1 LyricType="1"
LyricContent="[1000,500]Hello [1500,500]world&#10;[3000,500]Second [3500,500]line" />
</LyricInfo></QrcInfos>
''');

      expect(parsed.plainLyrics, contains('Hello world'));
      expect(parsed.syncedLyrics, contains('[00:01.00]'));
      expect(parsed.syncedLyrics, contains('<00:01.00>Hello'));
      expect(parsed.syncedLyrics, contains('<00:03.00>Second'));
    });

    test('handles an escaped newline in raw QRC content', () {
      final parsed = OnlineLyricsParser.parseQrc(
        r'[0,400]One [500,400]two\n[2000,400]Three',
      );

      expect(parsed.plainLyrics, 'One two\nThree');
      expect(parsed.syncedLyrics, contains('[00:02.00]'));
    });

    test('converts QQ Music postfix timings and keeps Korean spacing', () {
      final parsed = OnlineLyricsParser.parseQrc(
        '(4151,220)make (4371,212)this\n'
        'Ah (16102,3317)돌 (19419,200)중에',
      );

      expect(parsed.plainLyrics, 'make this\nAh 돌 중에');
      expect(parsed.syncedLyrics, contains('[00:16.10]'));
      expect(
        parsed.syncedLyrics,
        contains('<00:16.10>Ah <00:19.41>돌 <00:19.61>중에'),
      );
    });

    test('extracts QQ XML with prefixed line timings', () {
      final parsed = OnlineLyricsParser.parseQrc('''
<?xml version="1.0" encoding="utf-8"?>
<QrcInfos><LyricInfo><Lyric_1 LyricType="1"
LyricContent="[ti:YES or YES]&#10;[ar:TWICE]&#10;[0,270]YES(0,30) (30,30)or(60,30) (90,30)YES&#10;[38125,1755]다 (38125,400)놀라 (38525,400)다" />
</LyricInfo></QrcInfos>
''');

      expect(parsed.syncedLyrics, isNot(contains('QrcInfos')));
      expect(parsed.syncedLyrics, isNot(contains('[0,270]')));
      expect(parsed.syncedLyrics, isNot(contains('[38125,1755]')));
      expect(parsed.syncedLyrics, startsWith('[00:00.00]<00:00.00>YES'));
      expect(parsed.syncedLyrics, contains('[00:38.12]'));
      expect(parsed.plainLyrics, 'YES or YES\n다 놀라 다');
    });
  });

  group('OnlineLyricsParser LRC', () {
    test('keeps line-synced LRC and derives plain text', () {
      final parsed = OnlineLyricsParser.parseLrc(
        '[ti:Song]\n[00:01.00]First line\n[00:03.50]Second line',
      );

      expect(parsed.syncedLyrics, contains('[00:01.00]First line'));
      expect(parsed.plainLyrics, 'First line\nSecond line');
    });

    test('returns plain text when no timestamps are present', () {
      final parsed = OnlineLyricsParser.parseLrc('First line\nSecond line');
      expect(parsed.plainLyrics, 'First line\nSecond line');
      expect(parsed.syncedLyrics, isNull);
    });
  });
}
