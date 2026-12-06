import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/lyrics_romanization_service.dart';

void main() {
  test('romanizes Hangul with Revised Romanization and liaison', () {
    final service = LyricsRomanizationService();
    expect(service.romanizeLine('안녕하세요'), 'annyeonghaseyo');
    expect(service.romanizeLine('사랑해'), 'saranghae');
    expect(service.romanizeLine('한국어'), 'hangugeo');
    expect(service.romanizeLine('좋아'), 'joa');
  });

  test('romanizes kana and keeps kanji untouched', () {
    final service = LyricsRomanizationService();
    expect(service.romanizeLine('カタカナ'), 'katakana');
    expect(service.romanizeLine('きょう'), 'kyou');
    expect(service.romanizeLine('まっちゃ'), 'matcha');
    expect(service.romanizeLine('君の名前'), '君no名前');
  });

  test('returns null when there is no supported script', () {
    final service = LyricsRomanizationService();
    expect(service.romanizeLine('你好'), isNull);
    expect(service.romanizeLine('Hello world'), isNull);
    expect(service.romanizeLine(''), isNull);
  });

  test('uses Kuromoji readings for Japanese lines with kanji', () async {
    final service = LyricsRomanizationService(
      japaneseReader: (texts) async => [
        for (final text in texts)
          text == '上手く返事できたか？ グルグルグルする' ? 'ウマクヘンジデキタカ？ グルグルグルスル' : 'キミノナマエ',
      ],
    );

    expect(await service.romanizeLines(['上手く返事できたか？ グルグルグルする']), [
      'umakuhenjidekitaka？ gurugurugurusuru',
    ]);
    expect(await service.romanizeLines(['君の名前']), ['kiminonamae']);
  });

  test(
    'uses Kuromoji readings for kanji-only lines in Japanese lyrics',
    () async {
      final service = LyricsRomanizationService(
        japaneseReader: (texts) async => [
          for (final text in texts) text == '東京' ? 'トウキョウ' : 'キミノナマエ',
        ],
      );

      expect(await service.romanizeLines(['君の名前', '東京']), [
        'kiminonamae',
        'toukyou',
      ]);
    },
  );

  test('uses Mandarin Pinyin for Chinese-only text', () async {
    var japaneseCalls = 0;
    var chineseCalls = 0;
    final service = LyricsRomanizationService(
      japaneseReader: (texts) async {
        japaneseCalls++;
        return texts;
      },
      chineseReader: (texts) async {
        chineseCalls++;
        return [
          for (final text in texts) text == '你好' ? 'nǐ hǎo' : 'chóng qìng',
        ];
      },
    );

    expect(await service.romanizeLines(['你好', '重庆']), ['nǐ hǎo', 'chóng qìng']);
    expect(japaneseCalls, 0);
    expect(chineseCalls, 1);
  });

  test(
    'does not cache a sync partial before Chinese Pinyin resolves',
    () async {
      final service = LyricsRomanizationService(
        chineseReader: (texts) async => ['nǐ hǎo'],
      );

      expect(service.romanizeLine('你好'), isNull);
      expect(await service.romanizeLines(['你好']), ['nǐ hǎo']);
    },
  );

  test('kanji-only Japanese lines resolve after a sync partial read', () async {
    final service = LyricsRomanizationService(
      japaneseReader: (texts) async => [
        for (final text in texts) text == '東京' ? 'トウキョウ' : 'キミノナマエ',
      ],
    );

    expect(service.romanizeLine('東京'), isNull);
    expect(await service.romanizeLines(['東京', '君の名前']), [
      'toukyou',
      'kiminonamae',
    ]);
  });

  test(
    'falls back to the kana-only result when the host reader fails',
    () async {
      final service = LyricsRomanizationService(
        japaneseReader: (texts) async => throw StateError('no tokenizer'),
      );

      expect(await service.romanizeLines(['君の名前']), ['君no名前']);
    },
  );

  test('caches Kuromoji readings across calls', () async {
    var calls = 0;
    final service = LyricsRomanizationService(
      japaneseReader: (texts) async {
        calls++;
        return ['キミノナマエ'];
      },
    );

    await service.romanizeLines(['君の名前']);
    await service.romanizeLines(['君の名前']);

    expect(calls, 1);
  });
}
