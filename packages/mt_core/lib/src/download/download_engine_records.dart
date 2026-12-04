part of 'download_engine.dart';

/// **What outlives a task**: the record that lets the next launch finish a
/// download this process could not, and the sweep of what a cancelled
/// task left on the server.
///
/// A `part` file rather than its own library (the file size limit in
/// CONTRIBUTING.md), for the same reason as [DownloadEnginePull].
extension DownloadEngineRecords on DownloadEngine {
  /// What a cancelled task added is not left on the server.
  Future<void> _cleanupOrphan(String taskId) async {
    final task = _tasks[taskId];
    final before = _snapshots.remove(taskId);
    _fingerprints.remove(taskId);
    if (task == null || before == null || _disposed) return;
    // The pull completed, so nothing was left orphaned on the server.
    if (task.localPath != null) return;
    // **Knowing the key makes this exact.** The sweep by URL cannot find an
    // item the server filed under a URL the app never sent, as it does with
    // Reddit and Vimeo links, so such a cancelled download would be left
    // behind.
    final key = task.canonicalUrl;
    if (key != null && key.isNotEmpty) {
      await _matcher.deleteByKey(key);
      return;
    }
    await _matcher.deleteOrphan(task.effectiveUrl, before);
  }

  void _throwIfCancelRequested(String taskId) {
    if (_cancelRequested.contains(taskId)) {
      throw const CancelledException();
    }
  }

  /// Writes the record, or updates it as the task learns more: the
  /// fingerprints before the add, the server's names after the poll, the
  /// local path after the pull.
  ///
  /// **Fire-and-forget on purpose.** A download must not wait on
  /// SharedPreferences, and must not fail because a write did. The worst case
  /// of a lost record is a download the next launch does not finish or sweep,
  /// as if no record had been kept.
  void _remember(DownloadTask task, {Set<String>? before}) {
    final store = pending;
    if (store == null || task.isBatchMember) return;
    unawaited(
      store
          .put(
            PendingDownload(
              id: task.id,
              url: task.effectiveUrl,
              quality: task.quality,
              createdAt: task.createdAt,
              before: before ?? const {},
              canonicalUrl: task.canonicalUrl,
              serverFilename: task.serverFilename,
              localPath: task.localPath,
            ),
          )
          .catchError((Object e) => onLog?.call('pending record failed: $e')),
    );
  }

  /// Drops the record: the task reached an end that nothing needs to
  /// finish — completed and cleaned, refused by the server, or given up
  /// by the user (whose cancellation sweeps its own orphan). A record kept
  /// after any of those would have the next launch pull something nobody
  /// is waiting for.
  void _forget(String taskId) {
    unawaited(
      pending
          ?.remove(taskId)
          .catchError(
            (Object e) => onLog?.call('pending record removal failed: $e'),
          ),
    );
  }
}
