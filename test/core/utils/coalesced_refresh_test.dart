import 'dart:async';

import 'package:flick/core/utils/coalesced_refresh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('runs at most one refresh at a time and coalesces trailing triggers', () async {
    final first = Completer<void>();
    final second = Completer<void>();
    final starts = <int>[];
    final refresh = CoalescedRefresh(
      run: () {
        starts.add(starts.length);
        return starts.length == 1 ? first.future : second.future;
      },
    );
    addTearDown(refresh.dispose);

    refresh.trigger();
    await pumpEventQueue();
    expect(starts, [0]);
    expect(refresh.isRunning, isTrue);

    refresh.trigger();
    refresh.trigger();
    refresh.trigger();
    await pumpEventQueue();
    expect(starts, [0]);

    first.complete();
    await pumpEventQueue();
    expect(starts, [0, 1]);

    second.complete();
    await pumpEventQueue();
    expect(starts, [0, 1]);
    expect(refresh.isRunning, isFalse);
    expect(refresh.hasPending, isFalse);
  });

  testWidgets('debounces a burst into one trailing run', (tester) async {
    var runs = 0;
    final refresh = CoalescedRefresh(
      delay: const Duration(milliseconds: 200),
      run: () async {
        runs++;
      },
    );
    addTearDown(refresh.dispose);

    refresh.trigger();
    await tester.pump(const Duration(milliseconds: 100));
    refresh.trigger();
    await tester.pump(const Duration(milliseconds: 100));
    expect(runs, 0);

    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    expect(runs, 1);

    await tester.pump(const Duration(milliseconds: 300));
    expect(runs, 1);
  });

  test('dispose drops pending work and ignores later triggers', () async {
    final gate = Completer<void>();
    var runs = 0;
    final refresh = CoalescedRefresh(
      run: () async {
        runs++;
        await gate.future;
      },
    );

    refresh.trigger();
    await pumpEventQueue();
    refresh.trigger();
    refresh.dispose();
    gate.complete();
    await pumpEventQueue();
    refresh.trigger();
    await pumpEventQueue();

    expect(runs, 1);
  });
}
