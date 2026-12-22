import 'dart:async';

import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements SongRepository {
  final changes = StreamController<void>.broadcast();
  int count = 3;

  @override
  Future<int> getSongCount() async => count;

  @override
  Future<int> countSongsForSource(dynamic source) async => count;

  @override
  Stream<void> watchSongs() => changes.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FilteredSongs extends SongsNotifier {
  @override
  Future<SongsState> build() async => SongsState();
}

void main() {
  testWidgets('readiness uses the repository, not a filtered songs list', (
    tester,
  ) async {
    final repository = _Repository();
    final container = ProviderContainer(
      overrides: [
        songRepositoryProvider.overrideWithValue(repository),
        songsProvider.overrideWith(_FilteredSongs.new),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await repository.changes.close();
    });
    final listener = container.listen(librarySongCountProvider, (_, _) {});
    addTearDown(listener.close);
    expect(await container.read(librarySongCountProvider.future), 3);
    await container.read(songsProvider.future);
    expect(container.read(songCountProvider), 0);
    repository.count = 7;
    repository.changes.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(await container.read(librarySongCountProvider.future), 7);
  });
}
