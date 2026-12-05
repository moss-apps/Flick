// Technical checks do not certify the French wording or native-speaker review.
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
  final fr = _loadArb('fr');
  final messageKeys = en.keys.where((key) => !key.startsWith('@')).toSet();
  final french = lookupAppLocalizations(const Locale('fr'));

  test('French has every current message and no obsolete keys', () {
    expect(fr['@@locale'], 'fr');
    expect(fr.keys.where((key) => !key.startsWith('@')).toSet(), messageKeys);
    for (final key in messageKeys) {
      expect(fr[key], isA<String>(), reason: key);
      expect((fr[key] as String).trim(), isNotEmpty, reason: key);
    }
  });

  test('French preserves source metadata and every declared argument', () {
    Set<String> metadataKeys(Map<String, dynamic> arb) => arb.keys
        .where((key) => key.startsWith('@') && !key.startsWith('@@'))
        .toSet();

    expect(metadataKeys(fr), metadataKeys(en));
    for (final key in messageKeys) {
      expect(fr['@$key'], en['@$key'], reason: key);
      final metadata = en['@$key'] as Map<String, dynamic>?;
      final placeholders = metadata?['placeholders'] as Map<String, dynamic>?;
      for (final name in placeholders?.keys ?? <String>[]) {
        final argument = RegExp(r'\{' + RegExp.escape(name) + r'\s*[,}]');
        expect(
          argument.hasMatch(fr[key] as String),
          isTrue,
          reason: '$key lost the {$name} argument',
        );
      }
    }
  });

  test('new tutorial and artist information strings are translated', () {
    final newKeys = <String>{
      ...messageKeys.where((key) => key.startsWith('tour')),
      'onlineArtistAlbumInformation',
      'showAppleMusicBiographiesRecommendationsAnd',
    };
    for (final key in newKeys) {
      expect(fr[key], isNot(en[key]), reason: key);
    }
    expect(french.tourStart, 'Démarrer le guide');
    expect(french.tourOutputBody, contains('n’active aucun mode'));
    expect(
      french.tourOutputBody,
      contains('ne garantit pas une sortie bit-perfect'),
    );
    expect(french.tourDspBody, contains('modifie le signal'));
    expect(french.tourDspBody, contains('sans rien activer'));
  });

  test('French labels the language as Français', () {
    expect(french.french, 'Français');
    expect(french.language, 'Langue');
  });

  test('audio terms and action labels retain their meaning', () {
    expect(
      french.addSongsToPlaylist(2),
      'Ajouter 2 chansons à la liste de lecture',
    );
    expect(french.pcmFrames, 'Trames PCM');
    expect(french.release, 'Relâchement');
    expect(
      french.tidalUnsupportedFormat('42'),
      contains('La piste 42 utilise un format Tidal non pris en charge'),
    );
    expect(
      french.experimentalDownTunePlaybackBy432,
      contains('abaisse l’accord de la lecture de 440 à 432 Hz'),
    );
    expect(
      french.experimentalDownTunePlaybackBy432,
      contains('désactive la transmission directe bit-perfect'),
    );
    expect(
      french.matchByArtistAlbumAndTrack(1),
      'Identifier 1 fichier selon l’artiste, l’album et la durée',
    );
    expect(
      french.matchByArtistAlbumAndTrack(2),
      'Identifier 2 fichiers selon l’artiste, l’album et la durée',
    );
  });

  test('bit-perfect and Latch terminology is consistent', () {
    expect(french.bitPerfect, 'BIT-PERFECT');
    expect(french.bitPerfect2, 'Bit-perfect');
    expect(french.bitPerfectDapInternal, 'Bit-perfect (DAP interne)');
    expect(french.bitPerfectUsbDac, 'Bit-perfect (DAC USB)');
    expect(french.manualBitPerfectCapsule, 'Capsule bit-perfect');
    expect(
      french.autoBitPerfectForUsbDacs,
      'Bit-perfect automatique pour les DAC USB',
    );
    expect(french.passthrough, 'Transmission directe');
    expect(french.backToLocker, 'Retour à Latch');
    expect(french.openedFromLocker, 'Ouvert depuis Latch');
    expect(french.flickCanReceivePlaybackHandoffsFrom, contains('Latch'));

    for (final message in fr.values.whereType<String>()) {
      expect(message, isNot(contains('Locker')));
      expect(message, isNot(contains('casier')));
      expect(message, isNot(contains('Bit-parfait')));
      expect(message, isNot(contains('joueur')));
    }
  });

  test('media and playlist copy uses natural French', () {
    expect(french.yourLibrary, 'Votre bibliothèque');
    expect(french.playerLayout, 'Disposition du lecteur');
    expect(french.playNext, 'Lire ensuite');
    expect(french.waveformSeekbar, 'Barre de progression avec forme d’onde');
  });

  test('identification agrees with zero, one and multiple songs', () {
    expect(french.identified(0, ''), '0 titre identifié.');
    expect(french.identified(1, ''), '1 titre identifié.');
    expect(french.identified(2, ''), '2 titres identifiés.');
    expect(
      french.identified(1, ' · pochette mise à jour'),
      '1 titre identifié · pochette mise à jour.',
    );
  });

  test('DAC messages agree with zero, one and multiple devices', () {
    expect(french.dacWillBeOfferedAgain(0), '0 DAC sera à nouveau proposé.');
    expect(french.dacWillBeOfferedAgain(1), '1 DAC sera à nouveau proposé.');
    expect(french.dacWillBeOfferedAgain(2), '2 DAC seront à nouveau proposés.');
  });

  test('playlist sync and skipped entries preserve French agreement', () {
    expect(
      french.syncedPlaylistFromServers(0),
      '0 liste de lecture synchronisée depuis les serveurs',
    );
    expect(
      french.syncedPlaylistFromServers(1),
      '1 liste de lecture synchronisée depuis les serveurs',
    );
    expect(
      french.syncedPlaylistFromServers(2),
      '2 listes de lecture synchronisées depuis les serveurs',
    );
    expect(french.skippedUnmatchedEntr(0), ' 0 entrée non reconnue ignorée.');
    expect(french.skippedUnmatchedEntr(1), ' 1 entrée non reconnue ignorée.');
    expect(
      french.skippedUnmatchedEntr(2),
      ' 2 entrées non reconnues ignorées.',
    );
  });

  test('library counts follow French plural rules', () {
    expect(french.songsCount(0), '0 titre');
    expect(french.songsCount(1), '1 titre');
    expect(french.songsCount(2), '2 titres');
    expect(french.songsIn(4, 2), contains('4 titres'));
    expect(french.songsIn(4, 2), contains('2 dossiers'));
    expect(french.musicImportFound(0), '0 morceau trouvé');
    expect(french.musicImportFound(1), '1 morceau trouvé');
    expect(french.musicImportFound(2), '2 morceaux trouvés');
    expect(
      french.musicImportLibraryCount(0),
      'Aucun morceau dans votre bibliothèque pour le moment.',
    );
  });

  test(
    'queue selection and removal avoid agreement on object placeholders',
    () {
      expect(french.selectedOfSong(0, 0), '0 sélectionnés sur 0 titre');
      expect(french.selectedOfSong(1, 1), '1 sélectionnés sur 1 titre');
      expect(french.selectedOfSong(1, 2), '1 sélectionnés sur 2 titres');
      expect(
        french.readyToRemoveSongKeepingIn(1, 1),
        'Prêt à retirer 1 titre — total conservé : 1.',
      );
      expect(
        french.readyToRemoveSongKeepingIn(2, 2),
        'Prêt à retirer 2 titres — total conservé : 2.',
      );
    },
  );

  test(
    'duplicate cleanup pluralizes both counts without promising deletion',
    () {
      for (final kept in [0, 1, 2]) {
        for (final removed in [0, 1, 2]) {
          // French CLDR treats zero as singular, so the one branch also
          // covers a count of zero.
          final versions = kept <= 1
              ? 'la version cochée'
              : 'les $kept versions cochées';
          final copies = removed <= 1
              ? 'l’autre copie'
              : 'les $removed autres copies';
          expect(
            french.weLlKeepYourCheckedVersion(kept, removed),
            'Nous conserverons $versions et retirerons $copies de votre '
            'bibliothèque. Les fichiers audio sur le disque ne seront pas '
            'supprimés.',
          );
        }
      }
    },
  );
}
