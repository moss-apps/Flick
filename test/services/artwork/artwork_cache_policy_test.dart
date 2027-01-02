import 'package:flick/services/artwork/artwork_cache_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ArtworkCacheCandidate candidate(
    String path,
    int bytes,
    int minute, {
    bool referenced = true,
  }) {
    return ArtworkCacheCandidate(
      path: path,
      bytes: bytes,
      lastModified: DateTime(2026, 1, 1, 0, minute),
      referenced: referenced,
    );
  }

  test('unlimited or within budget evicts nothing', () {
    final items = [candidate('a', 100, 1), candidate('b', 100, 2)];
    expect(
      ArtworkCachePolicy.selectEvictions(candidates: items, limitBytes: -1),
      isEmpty,
    );
    expect(
      ArtworkCachePolicy.selectEvictions(candidates: items, limitBytes: 200),
      isEmpty,
    );
  });

  test(
    'unreferenced entries are reclaimed even under the limit or unlimited',
    () {
      final items = [
        candidate('referenced', 100, 1),
        candidate('orphan', 100, 2, referenced: false),
      ];
      expect(
        ArtworkCachePolicy.selectEvictions(
          candidates: items,
          limitBytes: 10_000,
        ),
        ['orphan'],
      );
      expect(
        ArtworkCachePolicy.selectEvictions(candidates: items, limitBytes: -1),
        ['orphan'],
      );
    },
  );

  test('unreferenced entries go before referenced and stop at 85% target', () {
    final items = [
      candidate('referenced-old', 100, 1),
      candidate('referenced-new', 100, 2),
      candidate('orphan-old', 100, 3, referenced: false),
      candidate('orphan-new', 100, 4, referenced: false),
    ];
    final evicted = ArtworkCachePolicy.selectEvictions(
      candidates: items,
      limitBytes: 250,
    );
    // Total 400, target floor(250 * .85)=212: delete orphan-old (300) then
    // orphan-new (200) to get below target.
    expect(evicted, ['orphan-old', 'orphan-new']);
  });

  test(
    'never evicts protected paths and reports soft ceiling via remainder',
    () {
      final items = [candidate('pinned', 1000, 1), candidate('old', 100, 2)];
      final evicted = ArtworkCachePolicy.selectEvictions(
        candidates: items,
        limitBytes: 500,
        protectedPaths: {'pinned'},
      );
      expect(evicted, ['old']);
    },
  );

  test('trim target is 85 percent of the limit', () {
    expect(ArtworkCachePolicy.trimTargetBytes(1000), 850);
    expect(ArtworkCachePolicy.trimTargetBytes(-1), 0);
  });
}
