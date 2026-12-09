import 'dart:async';

import 'package:flick/data/database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('close waits for tracked watcher subscriptions to cancel', () async {
    final source = StreamController<void>();
    final subscription = Database.trackWatcher(source.stream).listen((_) {});

    var closed = false;
    final closeFuture = Database.close().then((_) => closed = true);

    await Future<void>.delayed(Duration.zero);
    expect(closed, isFalse);

    await subscription.cancel();
    await closeFuture;
    expect(closed, isTrue);

    await source.close();
  });
}
