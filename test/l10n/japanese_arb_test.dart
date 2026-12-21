// Technical checks do not certify the Japanese wording or native-speaker review.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/l10n/generated/app_localizations.dart';

Map<String, dynamic> _loadArb(String locale) =>
    json.decode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final en = _loadArb('en');
  final ja = _loadArb('ja');
  final messageKeys = en.keys.where((key) => !key.startsWith('@')).toSet();
  final japanese = lookupAppLocalizations(const Locale('ja'));

  test('Japanese has every current message and no obsolete keys', () {
    expect(ja['@@locale'], 'ja');
    expect(ja.keys.where((key) => !key.startsWith('@')).toSet(), messageKeys);
    for (final key in messageKeys) {
      expect(ja[key], isA<String>(), reason: key);
      expect((ja[key] as String).trim(), isNotEmpty, reason: key);
    }
  });

  test('Japanese preserves source metadata and every declared argument', () {
    Set<String> metadataKeys(Map<String, dynamic> arb) => arb.keys
        .where((key) => key.startsWith('@') && !key.startsWith('@@'))
        .toSet();

    expect(metadataKeys(ja), metadataKeys(en));
    for (final key in messageKeys) {
      expect(ja['@$key'], en['@$key'], reason: key);
      final metadata = en['@$key'] as Map<String, dynamic>?;
      final placeholders = metadata?['placeholders'] as Map<String, dynamic>?;
      for (final name in placeholders?.keys ?? <String>[]) {
        final argument = RegExp(r'\{' + RegExp.escape(name) + r'\s*[,}]');
        expect(
          argument.hasMatch(ja[key] as String),
          isTrue,
          reason: '$key lost the {$name} argument',
        );
      }
    }
  });

  test('Japanese remains visibly marked as awaiting native-speaker review', () {
    expect(japanese.japaneseDraftDescription, contains('日本語'));
    expect(japanese.japaneseDraftDescription, contains('ネイティブスピーカー'));
    expect(japanese.japaneseDraftDescription, contains('校閲待ち'));
    expect(japanese.language, '言語');
  });

  test('library terminology uses the music-library sense', () {
    expect(japanese.library, 'ライブラリ');
    expect(japanese.yourLibrary, 'あなたのライブラリ');
    expect(japanese.searchYourLibrary, 'ライブラリを検索');
    for (final message in ja.values.whereType<String>()) {
      expect(message, isNot(contains('図書館')));
    }
  });

  test('no machine-translated ICU plural syntax remains', () {
    for (final entry in ja.entries.where(
      (entry) => !entry.key.startsWith('@'),
    )) {
      final message = entry.value as String;
      expect(message, isNot(contains('複数形')), reason: entry.key);
    }
  });

  test('identification and count-dependent messages read naturally', () {
    expect(japanese.musicImportFound(0), '0曲が見つかりました');
    expect(japanese.musicImportFound(1), '1曲が見つかりました');
    expect(japanese.musicImportFound(2), '2曲が見つかりました');
    expect(japanese.identified(0, ''), '0曲を特定しました。');
    expect(japanese.identified(1, ''), '1曲を特定しました。');
    expect(japanese.identified(2, ''), '2曲を特定しました。');
    expect(japanese.identified(1, ' · アートワークを更新'), '1曲を特定しました · アートワークを更新。');
    expect(japanese.inYourLibrary(2), 'ライブラリ内の2曲');
    expect(japanese.files2(2), '2 ファイル');
    expect(japanese.song2(2), '2曲');
    expect(japanese.song3(2, 'server'), '2曲 · server');
    expect(japanese.songsIn(4, 2), '2フォルダ内の4曲');
    expect(japanese.songsInRotation(2), 'ローテーション中の2曲');
    expect(
      japanese.matchByArtistAlbumAndTrack(1),
      'アーティスト、アルバム、トラック長で1ファイルを照合',
    );
    expect(
      japanese.matchByArtistAlbumAndTrack(2),
      'アーティスト、アルバム、トラック長で2ファイルを照合',
    );
    expect(japanese.pitchSemitones(2), '2 半音');
    expect(japanese.dacWillBeOfferedAgain(2), '2 台の DAC が再び提示されます。');
    expect(japanese.syncedPlaylistFromServers(2), 'サーバーから2件のプレイリストを同期しました');
    expect(japanese.skippedUnmatchedEntr(2), ' 2件の一致しないエントリをスキップしました。');
    expect(japanese.audioAnalysisClippingCount(1), 'フルスケール以上のサンプル：1個');
  });

  test('unit strings do not duplicate the count rendered beside them', () {
    expect(japanese.songUnit(1), '曲');
    expect(japanese.songUnit(2), '曲');
    expect(japanese.artistUnit(2), 'アーティスト');
    expect(japanese.dayUnit(2), '日');
    expect(japanese.hourUnit(2), '時間');
  });

  test('queue selection and duplicate cleanup preserve every count', () {
    expect(japanese.selectedOfSong(1, 2), '2曲中1曲を選択');
    expect(
      japanese.readyToRemoveSongKeepingIn(2, 2),
      '2曲を削除する準備ができました — 合計2曲を保持します。',
    );
    expect(
      japanese.weLlKeepTheBestQuality(2),
      '各グループで最高品質のバージョン（アルバムアートがあるもの、次にビットレートが最も高いもの）を保持し、2個のコピーを削除します。ディスク上のファイルは削除されません。',
    );
    expect(
      japanese.weLlKeepYourCheckedVersion(1, 2),
      '1個のチェック済みバージョンを保持し、残りの2個のコピーをライブラリから削除します。ディスク上のオーディオファイルは削除されません。',
    );
  });

  test('key new feature labels are translated', () {
    expect(japanese.bitPerfectBadge, 'ビットパーフェクト');
    expect(japanese.listeningLab, 'リスニングラボ');
    expect(japanese.flickInsights, 'Flick インサイト');
    expect(japanese.tvListeningTitle, 'TV リスニング');
    expect(japanese.startupTab, '起動時のタブ');
    expect(japanese.spectrogramInspectorTitle, 'スペクトログラムインスペクター');
  });
}
