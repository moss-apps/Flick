import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/duplicate_cleaner_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSongRepository implements SongRepository {
  _FakeSongRepository(this._songs);

  final List<SongEntity> _songs;

  @override
  Future<List<SongEntity>> getAllSongEntities() async => _songs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SongEntity _song({
  required int id,
  required String title,
  required String artist,
  int bitrate = 320,
}) {
  return SongEntity()
    ..id = id
    ..filePath = '/music/$id.flac'
    ..title = title
    ..artist = artist
    ..bitrate = bitrate
    ..dateAdded = DateTime(2025, 1, 1);
}

void main() {
  test('does not collapse distinct non-ASCII songs into duplicate groups', () async {
    final repo = _FakeSongRepository([
      _song(id: 1, title: '夜に駆ける', artist: 'YOASOBI'),
      _song(id: 2, title: '群青', artist: 'YOASOBI'),
      _song(id: 3, title: 'Группа крови', artist: 'Кино'),
      _song(id: 4, title: 'Звезда по имени Солнце', artist: 'Кино'),
    ]);

    final result = await DuplicateCleanerService(songRepository: repo).scanForDuplicates();

    expect(result.duplicateGroups, isEmpty);
    expect(result.totalDuplicates, 0);
  });

  test('matches real Unicode and punctuation-variant duplicates', () async {
    final repo = _FakeSongRepository([
      _song(id: 1, title: '夜に駆ける', artist: 'YOASOBI', bitrate: 1000),
      _song(id: 2, title: '夜に駆ける!', artist: 'yoasobi', bitrate: 320),
      _song(id: 3, title: 'Love - Story', artist: 'Artist', bitrate: 320),
      _song(id: 4, title: 'Love Story', artist: 'Artist', bitrate: 192),
    ]);

    final result = await DuplicateCleanerService(songRepository: repo).scanForDuplicates();

    expect(result.totalGroups, 2);
    expect(result.totalDuplicates, 2);
  });
}
