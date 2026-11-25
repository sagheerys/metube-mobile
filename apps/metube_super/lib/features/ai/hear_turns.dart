import 'dart:async';

/// A clip's place in the line of hearings: [ready] completes when its turn
/// comes, and [release] hands the turn on, at once and only once.
typedef HearTurn = ({bool now, Future<void> ready, void Function() release});

/// **One hearing at a time.** The phone's speech model serves one clip and
/// refuses a second while it works; the sound cutter serves one too, and
/// stopping either stops whatever it is doing. So a second clip waits for
/// its turn rather than failing or breaking the first.
final class HearTurns {
  Future<void> _last = Future.value();
  var _held = 0;

  /// Whether a hearing holds the turn or waits for it.
  bool get busy => _held > 0;

  /// The next place in the line. [HearTurn.now] says nobody was ahead.
  HearTurn take() {
    final now = _held == 0;
    final before = _last;
    final done = Completer<void>();
    _last = done.future;
    _held++;
    return (
      now: now,
      ready: before,
      release: () {
        if (done.isCompleted) return;
        _held--;
        done.complete();
      },
    );
  }
}
