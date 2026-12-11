import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/utils/string_sort_utils.dart';
import '../data/repositories/song_repository.dart';
import '../models/song.dart';
import 'album_art_service.dart';
import 'player_service.dart';
import 'sources/network_source_service.dart';
import 'package:flick/l10n/english_l10n.dart';

class AlbumArtImportException implements Exception {
  const AlbumArtImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AlbumArtCandidate {
  const AlbumArtCandidate({
    required this.previewUrl,
    required this.imageUrl,
    required this.title,
    required this.artist,
    required this.sourceLabel,
    this.releaseDate,
  });

  final String previewUrl;
  final String imageUrl;
  final String title;
  final String artist;
  final String sourceLabel;
  final String? releaseDate;
}

enum AlbumArtScope { wholeAlbum, songOnly }

class AlbumArtUpdateResult {
  const AlbumArtUpdateResult({
    required this.albumName,
    required this.albumArtist,
    required this.albumArtPath,
    required this.filePaths,
  });

  final String albumName;
  final String albumArtist;
  final String? albumArtPath;
  final List<String> filePaths;
}

class AlbumArtImportService {
  AlbumArtImportService({SongRepository? songRepository, http.Client? client})
    : _songRepository = songRepository ?? SongRepository(),
      _client = client ?? http.Client();

  static final AlbumArtImportService instance = AlbumArtImportService();
  static const String _customArtworkDirectoryName = 'album_art_overrides';
  static const Duration _requestTimeout = Duration(seconds: 12);
  static const String _musicBrainzHost = 'musicbrainz.org';
  static const String _coverArtHost = 'coverartarchive.org';

  final SongRepository _songRepository;
  final http.Client _client;
  final _cache = <(String, String), List<AlbumArtCandidate>>{};
  final _cooldowns = <String, DateTime>{};
  DateTime? _nextMusicBrainzRequest;

  bool isCustomArtworkPath(String? path) {
    if (path == null || path.isEmpty) {
      return false;
    }

    final normalized = path.replaceAll('\\', '/');
    return normalized.contains('/$_customArtworkDirectoryName/');
  }

  /// Emit a warm snapshot synchronously, then publish each successful lookup.
  /// A failed refresh must never replace known results with a negative entry.
  Future<void> searchOnlineCandidates({
    required String album,
    required String artist,
    required void Function(List<AlbumArtCandidate>) onResults,
    required bool Function() isCurrent,
  }) async {
    if (album.isEmpty) return;
    final key = (album.toLowerCase(), artist.toLowerCase());
    final cached = _cache[key] ?? const <AlbumArtCandidate>[];
    if (cached.isNotEmpty) onResults(cached);
    final fresh = <String, AlbumArtCandidate>{};
    Object? failure;

    int score(AlbumArtCandidate c) => _matchScore(
      title: c.title,
      artist: c.artist,
      album: album,
      expectedArtist: artist,
    );

    void publish({bool includeCache = true}) {
      if (!isCurrent()) return;
      final merged = {
        if (includeCache)
          for (final c in cached) c.imageUrl: c,
        ...fresh,
      };
      final ranked = merged.values.toList()
        ..sort((a, b) {
          final byScore = score(b).compareTo(score(a));
          return byScore != 0 ? byScore : a.imageUrl.compareTo(b.imageUrl);
        });
      final snapshot = List<AlbumArtCandidate>.unmodifiable(ranked.take(12));
      if (snapshot.isNotEmpty) {
        _cache.remove(key);
        _cache[key] = snapshot;
        if (_cache.length > 32) _cache.remove(_cache.keys.first);
      }
      onResults(snapshot);
    }

    Future<void> collect(Future<List<AlbumArtCandidate>> request) async {
      try {
        final items = await request;
        if (!isCurrent() || items.isEmpty) return;
        for (final item in items) {
          final previous = fresh[item.imageUrl];
          if (previous == null || score(item) > score(previous)) {
            fresh[item.imageUrl] = item;
          }
        }
        publish();
      } catch (error) {
        failure ??= error;
      }
    }

    Future<void> archive() async {
      for (final group in [true, false]) {
        if (!isCurrent() ||
            fresh.values.where((c) => score(c) >= 120).length >= 12) {
          return;
        }
        try {
          final matches = await _searchMusicBrainz(
            entityType: group ? 'release-group' : 'release',
            titleField: group ? 'releasegroup' : 'release',
            album: album,
            artist: artist,
            isCurrent: isCurrent,
          );
          if (!isCurrent()) return;
          await Future.wait(
            matches
                .take(4)
                .map(
                  (match) => collect(_loadCoverArtCandidatesForMatch(match)),
                ),
          );
        } catch (error) {
          failure ??= error;
          if (error is TimeoutException ||
              _cooldowns.containsKey(_musicBrainzHost)) {
            return;
          }
        }
      }
    }

    Future<void> stores() async {
      await Future.wait([
        collect(_searchITunes(album: album, artist: artist)),
        collect(_searchDeezer(album: album, artist: artist)),
      ]);
      // A compilation or incorrect artist tag can exclude the right album.
      if (isCurrent() &&
          artist.isNotEmpty &&
          !fresh.values.any((c) => score(c) >= 70)) {
        await collect(_searchITunes(album: album, artist: ''));
      }
    }

    await Future.wait([archive(), stores()]);
    if (!isCurrent()) return;
    if (fresh.isEmpty && failure != null) throw _asImportException(failure!);
    if (cached.isNotEmpty && failure == null) {
      if (fresh.isEmpty) _cache.remove(key);
      publish(includeCache: false);
    }
  }

  Future<AlbumArtUpdateResult> applyOnlineCandidate({
    required Song song,
    required AlbumArtCandidate candidate,
  }) async {
    final response = await _client
        .get(Uri.parse(candidate.imageUrl), headers: _downloadHeaders())
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AlbumArtImportException(
        l10n.failedToDownloadAlbumArt(response.statusCode),
      );
    }

    return applyImageBytes(song: song, bytes: response.bodyBytes);
  }

  Future<AlbumArtUpdateResult> applyOnlineCandidateToSong({
    required Song song,
    required AlbumArtCandidate candidate,
  }) async {
    final response = await _client
        .get(Uri.parse(candidate.imageUrl), headers: _downloadHeaders())
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AlbumArtImportException(
        l10n.failedToDownloadAlbumArt(response.statusCode),
      );
    }

    return applyImageBytesToSong(song: song, bytes: response.bodyBytes);
  }

  Future<AlbumArtUpdateResult> applyImageBytes({
    required Song song,
    required Uint8List bytes,
  }) async {
    if (!_looksLikeImage(bytes)) {
      throw AlbumArtImportException(l10n.selectedFileIsNotASupported);
    }

    final group = await _resolveAlbumGroup(song);
    final filePaths = _albumFilePaths(group);
    final file = await _writeCustomArtwork(group.key, bytes, filePaths);

    return AlbumArtUpdateResult(
      albumName: group.albumName,
      albumArtist: group.albumArtist,
      albumArtPath: file.path,
      filePaths: filePaths,
    );
  }

  Future<AlbumArtUpdateResult> removeCustomArtwork(Song song) async {
    final group = await _resolveAlbumGroup(song);
    final filePaths = _albumFilePaths(group);
    final customPaths = group.songs
        .map((entry) => entry.albumArt)
        .whereType<String>()
        .where(isCustomArtworkPath)
        .toSet();

    if (customPaths.isEmpty) {
      throw AlbumArtImportException(l10n.noCustomAlbumArtIsSet);
    }

    await _songRepository.updateAlbumArtPaths(filePaths, null);

    await _cleanOverrides(customPaths);

    return AlbumArtUpdateResult(
      albumName: group.albumName,
      albumArtist: group.albumArtist,
      albumArtPath: null,
      filePaths: filePaths,
    );
  }

  Future<AlbumArtUpdateResult> applyImageBytesToSong({
    required Song song,
    required Uint8List bytes,
  }) async {
    if (!_looksLikeImage(bytes)) {
      throw AlbumArtImportException(l10n.selectedFileIsNotASupported);
    }

    final filePath = song.filePath;
    if (filePath == null || filePath.isEmpty) {
      throw AlbumArtImportException(l10n.songHasNoFilePath);
    }

    final file = await _writeCustomArtwork(filePath, bytes, [filePath]);

    return AlbumArtUpdateResult(
      albumName: song.album ?? song.title,
      albumArtist: song.albumArtist ?? song.artist,
      albumArtPath: file.path,
      filePaths: [filePath],
    );
  }

  Future<AlbumArtUpdateResult> removeCustomArtworkForSong(Song song) async {
    final filePath = song.filePath;
    if (filePath == null || filePath.isEmpty) {
      throw AlbumArtImportException(l10n.songHasNoFilePath);
    }

    final currentPath = song.albumArt;
    if (currentPath == null || !isCustomArtworkPath(currentPath)) {
      throw AlbumArtImportException(l10n.noCustomAlbumArtIsSet);
    }

    await _songRepository.updateAlbumArtPath(filePath, null);

    await _cleanOverrides({currentPath});

    return AlbumArtUpdateResult(
      albumName: song.album ?? song.title,
      albumArtist: song.albumArtist ?? song.artist,
      albumArtPath: null,
      filePaths: [filePath],
    );
  }

  /// Clears auto-resolved artwork for an album and re-derives it from the
  /// files themselves. Custom (user-picked) artwork is left untouched.
  Future<AlbumArtUpdateResult> resetArtwork(Song song) async {
    final group = await _resolveAlbumGroup(song);
    return _resetArtworkEntries(
      albumName: group.albumName,
      albumArtist: group.albumArtist,
      songs: group.songs,
    );
  }

  /// Like [resetArtwork] but only for [song].
  Future<AlbumArtUpdateResult> resetArtworkForSong(Song song) async {
    return _resetArtworkEntries(
      albumName: song.album ?? song.title,
      albumArtist: song.albumArtist ?? song.artist,
      songs: [song],
    );
  }

  Future<AlbumArtUpdateResult> _resetArtworkEntries({
    required String albumName,
    required String albumArtist,
    required List<Song> songs,
  }) async {
    final filePaths = <String>[];
    for (final entry in songs) {
      final path = entry.filePath;
      if (path == null || path.isEmpty) continue;
      if (isCustomArtworkPath(entry.albumArt)) continue;
      // Network songs keep their server cover marker in the DB; re-resolving
      // without it would drop the artwork instead of refreshing it.
      if (isSupportedNetworkProtocol(Uri.tryParse(path)?.scheme)) continue;
      filePaths.add(path);
    }

    if (filePaths.isEmpty) {
      throw AlbumArtImportException(l10n.noLibraryFilesForThisAlbum);
    }

    for (final path in filePaths) {
      await _songRepository.updateAlbumArtPath(path, null);
    }

    // Drop stale in-memory artwork first so a reset is visible immediately,
    // then re-derive per file (a successful resolve syncs on its own).
    PlayerService().syncAlbumArtPaths(filePaths: filePaths, albumArtPath: null);

    final artService = AlbumArtService.instance;
    for (final path in filePaths) {
      artService.evictFolderCoverCache(path);
      try {
        await artService.resolveArtworkPath(audioSourcePath: path);
      } catch (_) {
        // Best effort: CachedImageWidget retries on the next build.
      }
    }

    return AlbumArtUpdateResult(
      albumName: albumName,
      albumArtist: albumArtist,
      albumArtPath: null,
      filePaths: filePaths,
    );
  }

  Future<List<_MusicBrainzMatch>> _searchMusicBrainz({
    required String entityType,
    required String titleField,
    required String album,
    required String artist,
    required bool Function() isCurrent,
  }) async {
    // Serialize MusicBrainz starts, including searches from reopened sheets.
    while (_nextMusicBrainzRequest?.isAfter(DateTime.now()) ?? false) {
      await Future<void>.delayed(
        _nextMusicBrainzRequest!.difference(DateTime.now()),
      );
      if (!isCurrent()) return const [];
    }
    _nextMusicBrainzRequest = DateTime.now().add(const Duration(seconds: 1));
    final query = _buildMusicBrainzQuery(
      titleField: titleField,
      album: album,
      artist: artist,
    );
    final response = await _getJson(
      Uri.https(_musicBrainzHost, '/ws/2/$entityType', {
        'query': query,
        'fmt': 'json',
        'limit': '8',
      }),
    );

    final listKey = entityType == 'release-group'
        ? 'release-groups'
        : 'releases';
    final entries = response[listKey];
    if (entries is! List) {
      return const [];
    }

    final matches = <_MusicBrainzMatch>[];
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) {
        continue;
      }

      final id = (entry['id'] as String?)?.trim();
      final title = (entry['title'] as String?)?.trim();
      if (id == null || id.isEmpty || title == null || title.isEmpty) {
        continue;
      }

      final resultArtist = _artistCreditLabel(entry['artist-credit']);
      final releaseDate =
          ((entry['first-release-date'] ?? entry['date']) as String?)?.trim();
      final primaryType = (entry['primary-type'] as String?)?.trim();
      final score = _matchScore(
        title: title,
        artist: resultArtist,
        album: album,
        expectedArtist: artist,
        primaryType: primaryType,
      );

      matches.add(
        _MusicBrainzMatch(
          id: id,
          entityType: entityType,
          title: title,
          artist: resultArtist,
          releaseDate: releaseDate,
          score: score,
        ),
      );
    }

    matches.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) {
        return scoreCompare;
      }
      return compareCaseInsensitive(a.title, b.title);
    });

    return matches;
  }

  Future<List<AlbumArtCandidate>> _searchITunes({
    required String album,
    required String artist,
  }) async {
    final query = '$album $artist'.trim();
    final response = await _getJson(
      Uri.https('itunes.apple.com', '/search', {
        'term': query,
        'entity': 'album',
        'limit': '10',
        'country': 'US',
      }),
    );

    final results = response['results'];
    if (results is! List || results.isEmpty) {
      return const [];
    }

    final candidates = <AlbumArtCandidate>[];
    for (final result in results.take(8)) {
      if (result is! Map<String, dynamic>) {
        continue;
      }

      final title = (result['collectionName'] as String?)?.trim();
      if (title == null || title.isEmpty) {
        continue;
      }

      final itunesArtist = (result['artistName'] as String?)?.trim() ?? '';
      final releaseDate = (result['releaseDate'] as String?)?.trim();
      final artworkUrl = (result['artworkUrl100'] as String?)?.trim();
      if (artworkUrl == null || artworkUrl.isEmpty) {
        continue;
      }

      final previewUrl = artworkUrl.replaceAll('100x100bb', '600x600bb');
      final imageUrl = artworkUrl.replaceAll('100x100bb', '3000x3000bb');

      candidates.add(
        AlbumArtCandidate(
          previewUrl: previewUrl,
          imageUrl: imageUrl,
          title: title,
          artist: itunesArtist,
          sourceLabel: 'iTunes',
          releaseDate: releaseDate,
        ),
      );
    }

    return candidates;
  }

  Future<List<AlbumArtCandidate>> _searchDeezer({
    required String album,
    required String artist,
  }) async {
    final query = [
      'album:"${_escapeQueryValue(album)}"',
      if (artist.isNotEmpty) 'artist:"${_escapeQueryValue(artist)}"',
    ].join(' ');
    final response = await _getJson(
      Uri.https('api.deezer.com', '/search/album', {'q': query, 'limit': '10'}),
    );

    if (response['error'] != null) {
      throw AlbumArtImportException(l10n.failedToSearchAlbumArtOnline);
    }
    final data = response['data'];
    if (data is! List || data.isEmpty) {
      return const [];
    }

    final candidates = <AlbumArtCandidate>[];
    for (final item in data.take(8)) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      final title = (item['title'] as String?)?.trim();
      if (title == null || title.isEmpty) {
        continue;
      }

      final deezerArtist = item['artist'] is Map<String, dynamic>
          ? ((item['artist'] as Map<String, dynamic>)['name'] as String?)
                    ?.trim() ??
                ''
          : '';
      final releaseDate = (item['release_date'] as String?)?.trim();
      final coverUrl = (item['cover_big'] as String?)?.trim();
      if (coverUrl == null || coverUrl.isEmpty) {
        continue;
      }

      candidates.add(
        AlbumArtCandidate(
          previewUrl: coverUrl,
          imageUrl: coverUrl,
          title: title,
          artist: deezerArtist,
          sourceLabel: 'Deezer',
          releaseDate: releaseDate,
        ),
      );
    }

    return candidates;
  }

  Future<List<AlbumArtCandidate>> _loadCoverArtCandidatesForMatch(
    _MusicBrainzMatch match,
  ) async {
    try {
      final response = await _getJson(
        Uri.https(_coverArtHost, '/${match.entityType}/${match.id}'),
      );
      final images = response['images'];
      if (images is! List || images.isEmpty) {
        return const [];
      }

      final frontImages = images.whereType<Map<String, dynamic>>().where((
        image,
      ) {
        return image['front'] == true;
      }).toList();
      final preferredImages = frontImages.isNotEmpty
          ? frontImages
          : images.whereType<Map<String, dynamic>>().take(1).toList();

      final candidates = <AlbumArtCandidate>[];
      for (final image in preferredImages.take(2)) {
        final imageUrl = (image['image'] as String?)?.trim();
        if (imageUrl == null || imageUrl.isEmpty) {
          continue;
        }

        final thumbnails = image['thumbnails'];
        final previewUrl = thumbnails is Map<String, dynamic>
            ? ((thumbnails['500'] ?? thumbnails['250']) as String?)?.trim() ??
                  imageUrl
            : imageUrl;

        candidates.add(
          AlbumArtCandidate(
            previewUrl: previewUrl,
            imageUrl: imageUrl,
            title: match.title,
            artist: match.artist,
            sourceLabel: match.entityType == 'release-group'
                ? 'MusicBrainz release group'
                : 'MusicBrainz release',
            releaseDate: match.releaseDate,
          ),
        );
      }

      return candidates;
    } on _AlbumArtHttpException catch (error) {
      if (error.statusCode == 404) {
        return const [];
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    if (_cooldowns[uri.host]?.isAfter(DateTime.now()) ?? false) {
      throw AlbumArtImportException(l10n.artworkLookupTemporarilyUnavailable);
    }
    _cooldowns.remove(uri.host);
    final response = await _client
        .get(uri, headers: _jsonHeaders())
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 429 || response.statusCode == 503) {
        final retry = response.headers['retry-after'] ?? '';
        _cooldowns[uri.host] = DateTime.now().add(
          Duration(seconds: int.tryParse(retry) ?? 30),
        );
      }
      throw _AlbumArtHttpException(
        statusCode: response.statusCode,
        message: 'HTTP ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw AlbumArtImportException(l10n.artworkLookupInvalidData);
    }

    return decoded;
  }

  Map<String, String> _jsonHeaders() {
    return const {
      'Accept': 'application/json',
      'User-Agent': 'FlickPlayer/0.12.0 (album-art-lookup)',
    };
  }

  Map<String, String> _downloadHeaders() {
    return const {'User-Agent': 'FlickPlayer/0.12.0 (album-art-lookup)'};
  }

  Future<AlbumGroup> _resolveAlbumGroup(Song song) async {
    final group = await _songRepository.getAlbumGroupForSong(song);
    if (group == null || group.songs.isEmpty) {
      throw AlbumArtImportException(l10n.couldNotResolveTheAlbum);
    }
    return group;
  }

  List<String> _albumFilePaths(AlbumGroup group) {
    final filePaths = group.songs
        .map((entry) => entry.filePath)
        .whereType<String>()
        .where((path) => path.isNotEmpty)
        .toSet()
        .toList();
    if (filePaths.isEmpty) {
      throw AlbumArtImportException(l10n.noLibraryFilesForThisAlbum);
    }
    return filePaths;
  }

  Future<void> _cleanOverrides(Set<String> paths) async {
    final overrides = paths.where(isCustomArtworkPath).toSet();
    if (overrides.isEmpty) return;
    try {
      overrides.removeAll(await _songRepository.getReferencedAlbumArtPaths());
      for (final path in overrides) {
        await File(path).delete();
      }
    } catch (_) {
      // Cleanup is best effort after a successful commit.
    }
  }

  Future<File> _writeCustomArtwork(
    String albumKey,
    Uint8List bytes,
    List<String> paths,
  ) async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final artworkDirectory = Directory(
      '${documentsDirectory.path}${Platform.pathSeparator}$_customArtworkDirectoryName',
    );
    if (!await artworkDirectory.exists()) {
      await artworkDirectory.create(recursive: true);
    }

    // A new path keeps the previous file intact until Isar commits and gives
    // the player and Flutter image cache a fresh identity for replacements.
    final digest = md5
        .convert(
          utf8.encode('$albumKey:${DateTime.now().microsecondsSinceEpoch}'),
        )
        .toString();
    final file = File(
      '${artworkDirectory.path}${Platform.pathSeparator}$digest.cover',
    );
    await file.create(exclusive: true);
    try {
      await file.writeAsBytes(bytes, flush: true);
      final previous = await _songRepository.replaceArtwork(paths, file.path);
      await _cleanOverrides(previous);
    } catch (_) {
      try {
        await file.delete();
      } on FileSystemException {
        // Preserve the original failure.
      }
      rethrow;
    }
    return file;
  }

  String _buildMusicBrainzQuery({
    required String titleField,
    required String album,
    required String artist,
  }) {
    final clauses = <String>['$titleField:"${_escapeQueryValue(album)}"'];
    if (artist.trim().isNotEmpty) {
      clauses.add('artist:"${_escapeQueryValue(artist)}"');
    }
    return clauses.join(' AND ');
  }

  String _escapeQueryValue(String value) {
    return value.replaceAll('"', ' ').trim();
  }

  String _artistCreditLabel(Object? artistCredit) {
    if (artistCredit is! List) {
      return '';
    }

    final parts = <String>[];
    for (final item in artistCredit) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      final name = (item['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) {
        parts.add(name);
      }

      final joinPhrase = item['joinphrase'] as String?;
      if (joinPhrase != null && joinPhrase.isNotEmpty) {
        parts.add(joinPhrase);
      }
    }

    return parts.join();
  }

  int _matchScore({
    required String title,
    required String artist,
    required String album,
    required String expectedArtist,
    String? primaryType,
  }) {
    final normalizedTitle = _normalize(title);
    final normalizedAlbum = _normalize(album);
    final normalizedArtist = _normalize(artist);
    final normalizedExpectedArtist = _normalize(expectedArtist);

    var score = 0;
    if (normalizedAlbum.isEmpty || normalizedTitle.isEmpty) return 0;
    if (normalizedTitle == normalizedAlbum) {
      score += 120;
    } else if (normalizedTitle.contains(normalizedAlbum) ||
        normalizedAlbum.contains(normalizedTitle)) {
      score += 70;
    }

    if (normalizedExpectedArtist.isNotEmpty && normalizedArtist.isNotEmpty) {
      if (normalizedArtist == normalizedExpectedArtist) {
        score += 60;
      } else if (normalizedArtist.contains(normalizedExpectedArtist) ||
          normalizedExpectedArtist.contains(normalizedArtist)) {
        score += 30;
      }
    }

    if ((primaryType ?? '').toLowerCase() == 'album') {
      score += 10;
    }

    return score;
  }

  String _normalize(String value) {
    return value.toLowerCase().replaceAll(_punctuation, ' ').trim();
  }

  static final _punctuation = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

  bool _looksLikeImage(Uint8List bytes) {
    if (bytes.isEmpty) {
      return false;
    }

    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }

    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return true;
    }

    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }

    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return true;
    }

    if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }

    return false;
  }

  AlbumArtImportException _asImportException(Object error) {
    if (error is AlbumArtImportException) {
      return error;
    }
    if (error is _AlbumArtHttpException) {
      if (error.statusCode == 503 || error.statusCode == 429) {
        return AlbumArtImportException(
          l10n.artworkLookupTemporarilyUnavailable,
        );
      }
      return AlbumArtImportException(
        l10n.artworkLookupFailed(error.statusCode),
      );
    }
    return AlbumArtImportException(l10n.failedToSearchAlbumArtOnline);
  }
}

class _MusicBrainzMatch {
  const _MusicBrainzMatch({
    required this.id,
    required this.entityType,
    required this.title,
    required this.artist,
    required this.releaseDate,
    required this.score,
  });

  final String id;
  final String entityType;
  final String title;
  final String artist;
  final String? releaseDate;
  final int score;
}

class _AlbumArtHttpException implements Exception {
  const _AlbumArtHttpException({
    required this.statusCode,
    required this.message,
  });

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}
