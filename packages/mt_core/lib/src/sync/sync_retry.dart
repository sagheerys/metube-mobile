import 'dart:async';

/// Runs a sync again by itself after a failed run. A file the sync program
/// held a moment too long, or a drive that woke late, then clears without
/// waiting for the next change here or in the folder, and the failure line
/// goes with it. A few tries, further apart each time, then it waits for
/// the next change or "Sync now": a folder whose permission was taken back
/// must not keep the device busy for ever.
class SyncRetry {
  SyncRetry({
    this.waits = defaultWaits,
    Timer Function(Duration wait, void Function() run)? timer,
  }) : _timer = timer ?? Timer.new;

  static const defaultWaits = [
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
  ];

  final List<Duration> waits;
  final Timer Function(Duration wait, void Function() run) _timer;
  Timer? _pending;
  var _tries = 0;

  /// Whether a run waits to be tried again.
  bool get waiting => _pending?.isActive ?? false;

  /// After a failed run: [run] once more after the next wait, while one is
  /// left.
  void failed(void Function() run) {
    _pending?.cancel();
    _pending = null;
    if (_tries >= waits.length) return;
    _pending = _timer(waits[_tries++], run);
  }

  /// After a run that went through: a later failure starts again from the
  /// first wait.
  void succeeded() {
    _pending?.cancel();
    _pending = null;
    _tries = 0;
  }

  void dispose() => _pending?.cancel();
}
