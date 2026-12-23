import 'package:flick/data/entities/network_server_entity.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/playlist.dart';
import 'package:flick/services/network_playback_reporting_service.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/sources/network_server_capabilities.dart';
import 'package:flick/services/sources/upnp_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('capabilities preserve tri-state and extensions through JSON', () {
    const caps = NetworkServerCapabilities(
      serverType: 'navidrome',
      openSubsonic: true,
      extensions: {'reportPlayback'},
      playlists: NetworkCapabilityState.supported,
      editablePlaylists: NetworkCapabilityState.supported,
      favorites: NetworkCapabilityState.supported,
      playbackReporting: NetworkCapabilityState.unknown,
      rangeRequests: NetworkCapabilityState.unsupported,
      differentialSync: NetworkCapabilityState.unsupported,
    );
    final round = NetworkServerCapabilities.fromJson(caps.toJson());
    expect(round.openSubsonic, isTrue);
    expect(round.supportsEditablePlaylists, isTrue);
    expect(round.playbackReporting, NetworkCapabilityState.unknown);
    expect(round.supportsRangeRequests, isFalse);
    expect(round.hasExtension('reportPlayback'), isTrue);
  });

  test(
    'delta reconciliation requires a completed checkpoint and explicit ids',
    () {
      final server = NetworkServerEntity()
        ..id = 1
        ..label = 'S'
        ..protocol = 'webdav'
        ..baseUrl = 'https://example.com';
      final missing = NetworkSyncContext(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.incremental,
      );
      expect(() => missing.markDelta(), throwsStateError);

      final ctx = NetworkSyncContext(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.incremental,
        hasCompletedCheckpoint: true,
      );
      ctx.markDelta(
        deletedRemoteIds: ['a', 'a', ''],
        deletedPrefixes: ['/music/album/', '/music/album/', ''],
      );
      expect(ctx.reconciliation, NetworkSyncReconciliation.delta);
      expect(ctx.deltaDeletedRemoteIds, ['a']);
      expect(ctx.deltaDeletedPrefixes, ['/music/album/']);
    },
  );

  test(
    'listing merge refreshes UPnP resource urls and preserves enriched tags',
    () {
      SongEntity listing() => SongEntity()
        ..filePath = 'upnp://1/object:1'
        ..title = 'Path Title'
        ..artist = 'Path Artist'
        ..sourceType = 'upnp'
        ..remoteId = 'object:1'
        ..remoteServerId = 1
        ..networkResourceUrl = 'http://h/new.flac'
        ..networkResourceUrls = ['http://h/new.flac', 'http://h/backup.flac'];
      final existing = listing()
        ..title = 'Enriched Title'
        ..artist = 'Enriched Artist'
        ..networkResourceUrl = 'http://old/file.flac'
        ..networkResourceUrls = ['http://old/file.flac']
        ..remoteMetadataRevision = 'rev-1';
      final merged = SongRepository.mergeNetworkListing(
        listing(),
        existing,
        preserveRemoteTags: true,
      );
      expect(merged.title, 'Enriched Title');
      expect(merged.artist, 'Enriched Artist');
      expect(merged.networkResourceUrl, 'http://h/new.flac');
      expect(merged.networkResourceUrls, [
        'http://h/new.flac',
        'http://h/backup.flac',
      ]);
    },
  );

  test('playlist schemes preserve Subsonic ids and support Jellyfin', () {
    final subsonic = Playlist(
      id: 'subsonic:2/p',
      name: 'S',
      createdAt: DateTime(2020),
      sourcePath: 'subsonic://2/p',
    );
    expect(subsonic.isNetworkSource, isTrue);
    expect(subsonic.networkScheme, 'subsonic');
    expect(subsonic.networkServerId, 2);
    expect(subsonic.networkRemoteId, 'p');

    final jelly = Playlist(
      id: 'jellyfin:3/q',
      name: 'J',
      createdAt: DateTime(2020),
      sourcePath: 'jellyfin://3/q',
    );
    expect(jelly.isNetworkSource, isTrue);
    expect(jelly.networkScheme, 'jellyfin');
    expect(jelly.networkServerId, 3);
    expect(jelly.networkRemoteId, 'q');
  });

  test('reporting eligibility requires half the track or four minutes', () {
    expect(
      NetworkPlaybackReportingService.isEligibleListen(
        listenedSeconds: 29,
        trackDurationSeconds: 60,
      ),
      isFalse,
    );
    expect(
      NetworkPlaybackReportingService.isEligibleListen(
        listenedSeconds: 30,
        trackDurationSeconds: 60,
      ),
      isTrue,
    );
    expect(
      NetworkPlaybackReportingService.isEligibleListen(
        listenedSeconds: 240,
        trackDurationSeconds: 3600,
      ),
      isTrue,
    );
  });

  test('UPnP prefers original quality and never falls back to transcoded', () {
    const didl =
        '<?xml version="1.0"?>'
        '<DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" '
        'xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">'
        '<item id="obj-1"><dc:title>Track</dc:title>'
        '<upnp:class>object.item.audioItem.musicTrack</upnp:class>'
        '<res protocolInfo="http-get:*:audio/mpeg:DLNA.ORG_CI=1" size="100">'
        'http://h/transcode.mp3</res>'
        '<res protocolInfo="http-get:*:audio/flac:*" size="1000" '
        'sampleFrequency="96000" bitsPerSample="24">http://h/orig.flac</res>'
        '</item></DIDL-Lite>';
    final items = UpnpService.parseDidlItemsForTest(didl);
    expect(items, hasLength(1));
    expect(items.single.resUrl, 'http://h/orig.flac');
    expect(items.single.fileType, 'flac');

    const onlyTranscoded =
        '<?xml version="1.0"?>'
        '<DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" '
        'xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">'
        '<item id="obj-2"><dc:title>Track</dc:title>'
        '<upnp:class>object.item.audioItem.musicTrack</upnp:class>'
        '<res protocolInfo="http-get:*:audio/mpeg:DLNA.ORG_CI=1">'
        'http://h/transcode.mp3</res>'
        '</item></DIDL-Lite>';
    expect(UpnpService.parseDidlItemsForTest(onlyTranscoded), isEmpty);
  });
}
