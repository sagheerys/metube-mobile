part of 'ai_queue.dart';

/// The daily cap on automatic work: how many automatic jobs started today,
/// and the ones held past the cap until the user says yes.
extension AiQueueAuto on AiQueue {
  /// Counts one more automatic job started today, unless [cap] of them
  /// already have; false then. The day is the user's own, not UTC: the
  /// cap is "per day" as they read it.
  Future<bool> takeAutoSlot(int cap) async {
    await _load();
    final day = _dayOf(now);
    if (_autoDay != day) {
      _autoDay = day;
      _autoCount = 0;
    }
    if (_autoCount >= cap) return false;
    _autoCount++;
    await _save();
    return true;
  }

  /// Automatic jobs started today.
  Future<int> autoToday() async {
    await _load();
    return _autoDay == _dayOf(now) ? _autoCount : 0;
  }

  /// The jobs over the daily cap, waiting for the user's yes.
  Future<List<AiJob>> held() async => [
    for (final j in await _load())
      if (j.held && j.active) j,
  ];

  /// The user's yes to every held job: they run, beyond the cap. Returns
  /// how many.
  Future<int> approveHeld() async {
    final jobs = await _load();
    var count = 0;
    for (var i = 0; i < jobs.length; i++) {
      if (!jobs[i].held) continue;
      jobs[i] = jobs[i].copyWith(
        held: false,
        approved: true,
        clearFailure: true,
      );
      count++;
    }
    if (count > 0) await _save();
    return count;
  }

  /// The user's no to every held job: they are let go, and nothing is sent
  /// for them. Returns how many.
  Future<int> skipHeld() async {
    final jobs = await _load();
    final before = jobs.length;
    jobs.removeWhere((j) => j.held && j.active);
    final count = before - jobs.length;
    if (count > 0) await _save();
    return count;
  }
}

String _dayOf(DateTime at) => '${at.year}-${at.month}-${at.day}';
