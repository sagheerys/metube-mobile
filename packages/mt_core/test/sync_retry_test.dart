import 'dart:async';

import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

/// A timer the test fires by hand, noting the wait it was set for.
class _Timers {
  final waits = <Duration>[];
  final _runs = <void Function()>[];
  final _all = <_HandTimer>[];

  Timer make(Duration wait, void Function() run) {
    waits.add(wait);
    _runs.add(run);
    final t = _HandTimer();
    _all.add(t);
    return t;
  }

  /// Fires the last timer set, as its wait running out would.
  void fireLast() {
    _all.last.active = false;
    _runs.last();
  }
}

class _HandTimer implements Timer {
  bool active = true;
  @override
  bool get isActive => active;
  @override
  int get tick => 0;
  @override
  void cancel() => active = false;
}

void main() {
  test('**the guard**: a failed run is tried again by itself, further apart '
      'each time, and then left for the next change', () {
    final timers = _Timers();
    final retry = SyncRetry(timer: timers.make);
    var runs = 0;
    void run() {
      runs++;
      retry.failed(run);
    }

    retry.failed(run);
    expect(retry.waiting, isTrue);
    for (var i = 0; i < 5; i++) {
      if (retry.waiting) timers.fireLast();
    }
    expect(runs, SyncRetry.defaultWaits.length);
    expect(timers.waits, SyncRetry.defaultWaits);
    expect(retry.waiting, isFalse);
  });

  test('a run that goes through stops the tries and starts them over', () {
    final timers = _Timers();
    final retry = SyncRetry(timer: timers.make);
    retry.failed(() {});
    retry.failed(() {});
    retry.succeeded();
    expect(retry.waiting, isFalse);
    retry.failed(() {});
    expect(timers.waits.last, SyncRetry.defaultWaits.first);
  });

  test('closing cancels a try still waiting', () {
    final timers = _Timers();
    final retry = SyncRetry(timer: timers.make)..failed(() {});
    retry.dispose();
    expect(retry.waiting, isFalse);
  });
}
