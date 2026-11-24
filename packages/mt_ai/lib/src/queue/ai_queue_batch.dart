part of 'ai_queue.dart';

/// Library batches: many clips asked for at once, each an ordinary job, the
/// batch only grouping them for its progress line, its pause and its stop.
extension AiQueueBatches on AiQueue {
  /// A batch of [urls], one job each. A clip already waiting or running
  /// for the same thing is left to that job and not counted again.
  Future<AiBatch> addBatch({
    required String task,
    required String scope,
    required String label,
    required String language,
    required String host,
    required String model,
    required List<String> urls,
    bool trial = false,
  }) async {
    final jobs = await _load();
    final id = _newId();
    final busy = {
      for (final j in jobs)
        if (j.active) j.key,
    };
    var added = 0;
    for (final url in urls) {
      final job = AiJob(
        id: _newId(),
        task: task,
        canonicalUrl: url,
        language: language,
        host: host,
        model: model,
        createdAt: now,
        batch: id,
      );
      if (!busy.add(job.key)) continue;
      // A failed job for the same clip is replaced, as a single request
      // replaces it.
      jobs.removeWhere((j) => j.key == job.key);
      jobs.add(job);
      added++;
    }
    final batch = AiBatch(
      id: id,
      task: task,
      scope: scope,
      label: label,
      language: language,
      total: added,
      createdAt: now,
      trial: trial,
    );
    _batches.add(batch);
    await _save();
    return batch;
  }

  Future<List<AiBatch>> batches() async {
    await _load();
    return List.unmodifiable(_batches);
  }

  /// [id]'s progress, or null when there is no such batch.
  Future<AiBatchCounts?> batchCounts(String id) async {
    final jobs = await _load();
    final batch = _batches.where((b) => b.id == id).firstOrNull;
    if (batch == null) return null;
    var waiting = 0, failed = 0, cancelled = 0;
    for (final j in jobs) {
      if (j.batch != id) continue;
      switch (j.state) {
        case AiJobState.waiting || AiJobState.running:
          waiting++;
        case AiJobState.failed:
          failed++;
        case AiJobState.cancelled:
          cancelled++;
        case AiJobState.done:
          break;
      }
    }
    return (
      total: batch.total,
      done: batch.done,
      waiting: waiting,
      failed: failed,
      cancelled: cancelled,
    );
  }

  /// Holds [id]'s jobs, or lets them run again.
  Future<void> pauseBatch(String id, {required bool paused}) async {
    await _load();
    final i = _batches.indexWhere((b) => b.id == id);
    if (i < 0) return;
    _batches[i] = _batches[i].copyWith(paused: paused);
    await _save();
  }

  /// Lets go of what is left of [id]: its waiting jobs leave the queue and
  /// what finished stays. Returns the job still running, if one is, for
  /// the runner to cancel.
  Future<String?> cancelBatch(String id) async {
    final jobs = await _load();
    String? running;
    jobs.removeWhere((j) {
      if (j.batch != id) return false;
      if (j.state == AiJobState.running) {
        running = j.id;
        return false;
      }
      return j.state == AiJobState.waiting;
    });
    await _save();
    return running;
  }

  /// Forgets a finished batch, with the jobs of it that failed: the user
  /// has read how it ended.
  Future<void> dismissBatch(String id) async {
    final jobs = await _load();
    jobs.removeWhere((j) => j.batch == id && !j.active);
    _batches.removeWhere((b) => b.id == id);
    await _save();
  }

  /// One more of [batch]'s clips finished.
  void _countDone(String batch) {
    final i = _batches.indexWhere((b) => b.id == batch);
    if (i >= 0) _batches[i] = _batches[i].copyWith(done: _batches[i].done + 1);
  }

  bool _batchPaused(String? batch) =>
      batch != null && _batches.any((b) => b.id == batch && b.paused);
}
