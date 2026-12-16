import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'songs_provider.dart';

/// Emits the number of songs still awaiting background metadata extraction
/// (`metadataComplete == false`).
///
/// Yields the current count first, then re-emits whenever the coalesced library
/// revision fires. A value of `0` means the library is warm. Naturally
/// Android-only in practice: on other platforms the scan sets
/// `metadataComplete` inline, so the count is 0 from the start and the notice
/// never appears.
final libraryWarmupProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(songRepositoryProvider);
  final controller = StreamController<int>();
  var running = false;
  var pending = false;

  Future<void> publish() async {
    if (running) {
      pending = true;
      return;
    }
    running = true;
    do {
      pending = false;
      try {
        final count = await repo.countIncompleteMetadataSongs();
        if (!controller.isClosed) controller.add(count);
      } catch (_) {
        // A transient database read failure must not permanently silence the
        // warmup notice; the next coalesced library revision retries.
      }
    } while (pending && !controller.isClosed);
    running = false;
  }

  ref.listen(libraryChangeRevisionProvider, (previous, next) {
    if (next.hasValue) unawaited(publish());
  });
  unawaited(publish());

  ref.onDispose(() {
    controller.close();
  });
  return controller.stream;
});
