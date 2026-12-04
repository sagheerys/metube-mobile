part of 'download_engine.dart';

/// **The single worker** (concurrency 1): it takes the next task, adds it,
/// polls it to completion and hands it to the pull, while catching every
/// failure so one task can never stop the queue.
///
/// A `part` file rather than its own library (the file size limit in
/// CONTRIBUTING.md), for the same reason as [DownloadEnginePull]: this works on
/// the engine's private state, which an extension in another library cannot
/// reach.
extension DownloadEngineRun on DownloadEngine {
  Future<void> _pump() async {
    if (_working || _disposed) return;
    _working = true;
    try {
      while (!_disposed) {
        final resumed = _parked.takeIfOpen(() => pullGate?.call() ?? true);
        if (resumed != null) {
          final (id, item) = resumed;
          await _guard(id, () => _pullPhase(id, item));
          continue;
        }
        final next = _queue.takeNext();
        if (next == null) break;
        await _guard(next, () => _run(next));
      }
    } finally {
      _working = false;
    }
  }

  /// The unified handler. **The trailing `on Object` is what keeps the queue
  /// alive:** without it an unclassified error, such as a `FileSystemException`
  /// from the rename, escapes the pump, the task freezes and **the whole
  /// queue** stops with no message.
  Future<void> _guard(String taskId, Future<void> Function() body) async {
    try {
      await body();
    } on CancelledException {
      // **Disposal is not a cancellation by the user.** The engine goes
      // when the server settings change, and the orphan cleanup below
      // refuses to run on a disposed engine; the record is then the only
      // thing left that knows the server is still working.
      if (!_disposed) _forget(taskId);
      _emitPhase(taskId, TaskPhase.cancelled);
      await _cleanupOrphan(taskId);
    } on MTApiException catch (e) {
      // The step it failed at: the same refusal means different things
      // while adding, while the server works, and while pulling the file.
      onLog?.call('task failed while ${_tasks[taskId]?.phase.name}: $e');
      // **A broken road keeps the record; a refusal drops it.** A network
      // failure or the polling ceiling is exactly the case the record was
      // written for: the server carries on and finishes the file, and the
      // next launch pulls it and cleans up. A server error is final.
      if (!e.isRetryable) _forget(taskId);
      final task = _tasks[taskId];
      if (task != null) _emit(task.copyWith(phase: TaskPhase.failed, error: e));
    } on Object catch (e) {
      onLog?.call(
        'task failed (local) while ${_tasks[taskId]?.phase.name}: $e',
      );
      _forget(taskId);
      final task = _tasks[taskId];
      if (task != null) {
        _emit(
          task.copyWith(
            phase: TaskPhase.failed,
            error: LocalFailureException('$e'),
          ),
        );
      }
    } finally {
      _cancelTokens.remove(taskId);
      _cancelRequested.remove(taskId);
    }
  }

  Future<void> _run(String taskId) async {
    var task = _tasks[taskId]!;
    if (_cancelRequested.contains(taskId)) {
      _emit(task.copyWith(phase: TaskPhase.cancelled));
      return;
    }
    // 1) The add: resolve the short link, then call /add.
    task = _emit(task.copyWith(phase: TaskPhase.adding));
    final resolved = await _resolver.resolve(task.inputUrl);
    task = _emit(task.copyWith(resolvedUrl: resolved));
    _throwIfCancelRequested(taskId);
    if (beforeAdd case final hook?) {
      try {
        await hook(task);
      } on Object catch (e) {
        onLog?.call('before add failed: $e');
      }
      _throwIfCancelRequested(taskId);
    }
    // 2) Add, then poll until completion or an immediate error.
    final done = await _addAndPoll(taskId, task, resolved);
    // The add may have retried at another quality; only that is taken from
    // it, so the rest of the update stays what it always was.
    task = _emit(
      task.copyWith(
        quality: _tasks[taskId]!.quality,
        canonicalUrl: done.canonicalUrl,
        serverFilename: done.serverPath,
        title: done.title,
        thumbnail: done.thumbnail,
      ),
    );
    // The record learns what the server called it, so a sweep after a
    // death from here on matches by the canonical URL it will delete by.
    _remember(task, before: _snapshots[taskId]);

    // Super: leaving the item on the server is the whole job. No pull, no
    // delete.
    if (!pullToDevice) {
      _complete(taskId);
      return;
    }

    // 3) A closed gate **parks the task and the queue continues**.
    if (!(pullGate?.call() ?? true)) {
      _parked.park(taskId, done);
      _emitPhase(taskId, TaskPhase.waitingForNetwork);
      return;
    }
    await _pullPhase(taskId, done);
  }

  /// Polls the item belonging to **this** task; the details live in
  /// [DownloadPoller].
  Future<HistoryItem> _pollUntilDone(String taskId, DownloadTask task) =>
      DownloadPoller(
        api: api,
        pollInterval: pollInterval,
        maxAttempts: maxPollAttempts,
        networkTolerance: pollNetworkTolerance,
      ).pollUntilDone(
        url: task.effectiveUrl,
        before: _snapshots[taskId] ?? const <String>{},
        fingerprintsBefore: _fingerprints[taskId],
        // **Written down the moment it is known, not at the end.** The key
        // is what a delete, a cancellation and the next launch's sweep all
        // need, and the likeliest moment to be killed is while the server
        // is working.
        onIdentified: (key) => _noteServerKey(taskId, key),
        onSeen: (item) => _noteSeen(taskId, item),
        checkAborted: () {
          if (_disposed) throw const CancelledException();
          _throwIfCancelRequested(taskId);
        },
        onProgress: (p) => _emitProgress(taskId, p),
        live: api.liveUpdates(),
      );

  /// The task shows the title, the picture and the speed the server has for it
  /// as soon as the server has them, not only once it is done: otherwise the
  /// list shows a bare link and a blank where the cover goes for the whole
  /// download.
  void _noteSeen(String taskId, HistoryItem item) {
    final task = _tasks[taskId];
    if (task == null) return;
    final title = (item.title ?? '').isEmpty ? task.title : item.title;
    final thumbnail = item.thumbnail ?? task.thumbnail;
    final speed = item.rawStatus == 'downloading' ? item.speed : null;
    if (title == task.title &&
        thumbnail == task.thumbnail &&
        speed == task.speed) {
      return;
    }
    _emit(
      task.copyWith(title: title, thumbnail: thumbnail, speed: () => speed),
    );
  }

  /// The task learns the URL the server filed it under, and so does its
  /// record.
  void _noteServerKey(String taskId, String key) {
    final task = _tasks[taskId];
    if (task == null || task.canonicalUrl == key) return;
    final updated = _emit(task.copyWith(canonicalUrl: key));
    _remember(updated, before: _snapshots[taskId]);
  }
}
