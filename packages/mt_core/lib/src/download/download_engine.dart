import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;

import '../api/api_exceptions.dart';
import '../api/metube_api.dart';
import '../constants/mt_constants.dart';
import '../models/download_task.dart';
import '../models/history_item.dart';
import '../models/quality.dart';
import '../urls/platform_detector.dart';
import '../urls/short_link_resolver.dart';
import '../urls/url_kit.dart';
import 'delete_policy.dart';
import 'download_queue.dart';
import 'download_poller.dart';
import 'pending_downloads.dart';
import 'history_matcher.dart';
import 'pull_gate_parking.dart';
import 'transfer.dart';

part 'download_engine_add.dart';
part 'download_engine_emit.dart';
part 'download_engine_pull.dart';
part 'download_engine_records.dart';
part 'download_engine_run.dart';

/// Where the pulled file is saved. The app decides.
typedef SavePathBuilder = String Function(
  DownloadTask task,
  String serverFilename,
);

/// The four-stage engine (§3): add, poll, pull, delete-by-policy.
/// Concurrency of at most 1, server errors fail **immediately** (trap
/// §6.4), and cancelling cleans the partial file and sweeps the orphan it
/// left on the server. Every state change is broadcast through [updates].
class DownloadEngine {
  DownloadEngine({
    required this.api,
    required this.policy,
    required this.savePathBuilder,
    ShortLinkResolver? shortLinkResolver,
    Transfer? transfer,
    this.pollInterval = MTConstants.pollInterval,
    this.maxPollAttempts = MTConstants.maxPollAttempts,
    this.pollNetworkTolerance = 0,
    this.pullToDevice = true,
    this.onCompleted,
    this.pullGate,
    this.compatibleVideo,
    this.beforeAdd,
    this.onLog,
    this.pending,
  }) : _resolver = shortLinkResolver ?? ShortLinkResolver(),
       _transfer = transfer ?? Transfer(api: api),
       _matcher = HistoryMatcher(api);

  final MeTubeApi api;
  final DeletePolicy policy;
  final SavePathBuilder savePathBuilder;
  final Duration pollInterval;
  final int maxPollAttempts;

  /// See [DownloadPoller.networkTolerance]; the default 0 fails at once,
  /// and both apps pass [MTConstants.pollNetworkTolerance].
  final int pollNetworkTolerance;

  /// Rule 2: Lite pulls to the device once an item completes; Super does
  /// not, where pulling happens only through "make available offline".
  final bool pullToDevice;

  /// For indexing after completion (OfflineIndex, MediaStore).
  final void Function(DownloadTask task)? onCompleted;

  /// A diagnostic trace: mt_core does not know where the log file lives.
  final void Function(String message)? onLog;

  /// **Where a task is written down so it survives this process** — null
  /// for an app that does not need it.
  ///
  /// Only Lite does. Its promise is that the server cleans itself, and the
  /// four stages keep that promise **only while the process lives**: killed
  /// from the recents list or stopped by the battery manager, the server
  /// still finishes the file and nobody is left to pull it or delete it.
  /// [PendingSweeper] finishes those at the next launch, from these
  /// records. Super has nothing to reconcile: it leaves files on the server
  /// on purpose.
  ///
  /// Writing is **best effort and never awaited into the pipeline**: a
  /// failed record must not fail a download that is working.
  final PendingDownloadsStore? pending;

  /// **The pull gate** ("Wi-Fi only"), asked before fetching a file to the
  /// device. `false` parks the task ([PullGateParking]) and the queue
  /// continues. The gate sits before the pull rather than before the add on
  /// purpose: the expensive part is the file. The app answers it, because
  /// mt_core does not know `connectivity_plus` (rule 6).
  final bool Function()? pullGate;

  /// **Playback compatibility** (field report 2026-09-03): asked on every
  /// add, requesting H.264/AAC instead of whatever the server picks (AV1 or
  /// VP9). See [MeTubeApiClient.add]. Read **at add time** like [pullGate],
  /// on purpose, so toggling the setting does not require rebuilding the
  /// engine.
  final bool Function()? compatibleVideo;

  /// **Work to finish before the clip is added**, or null. Super fetches a
  /// clip's transcript here: the server keys finished jobs by URL alone, so
  /// subtitles asked for after the clip would replace it in the history.
  ///
  /// It runs inside the adding phase, so the task card shows at once. It
  /// can only delay the add, never stop it: a failure is logged and the
  /// add goes ahead.
  final Future<void> Function(DownloadTask task)? beforeAdd;

  final ShortLinkResolver _resolver;
  final Transfer _transfer;
  final HistoryMatcher _matcher;
  final DownloadQueue _queue = DownloadQueue();
  final Map<String, DownloadTask> _tasks = {};
  final Map<String, CancelToken> _cancelTokens = {};
  final Set<String> _cancelRequested = {};

  /// A `/history` snapshot from before the add, which also identifies the
  /// orphan left by a cancellation.
  final Map<String, Set<String>> _snapshots = {};

  /// The whole server as it was before the add, per task, so the poller can
  /// name the item by the key MeTube filed it under. Null when the history
  /// could not be read, which simply means matching stays as it was.
  final Map<String, Map<String, String>?> _fingerprints = {};

  /// The last **whole percentage** broadcast for each task, the filter used
  /// by [_emitProgress].
  final Map<String, int> _lastPercent = {};

  /// What the network gate stopped, with its history item ready to pull.
  late final PullGateParking _parked = PullGateParking(
    pollInterval: pollInterval,
    onWake: () => unawaited(_pump()),
  );

  final StreamController<DownloadTask> _updates =
      StreamController<DownloadTask>.broadcast();
  bool _working = false;

  /// **The death flag:** without it, the polling and gate
  /// loops keep running after disposal, against a closed Dio client,
  /// emitting into a closed stream.
  bool _disposed = false;

  Stream<DownloadTask> get updates => _updates.stream;
  List<DownloadTask> get tasks => List.unmodifiable(_tasks.values);
  DownloadTask? taskById(String id) => _tasks[id];

  /// Is any task still alive? Stops a server switch from wiping them out.
  bool get hasActiveWork =>
      _tasks.values.any((t) => !t.isFinished) || _parked.isNotEmpty;

  /// Enqueues a task, taking the first URL out of the shared text.
  DownloadTask submit(
    String url,
    Quality quality, {
    bool isBatchMember = false,
    String? folder,
  }) {
    final input = UrlKit.extractUrl(url);
    final task = DownloadTask(
      inputUrl: input,
      quality: quality,
      isBatchMember: isBatchMember,
      folder: folder,
      thumbnail: waitingCover(input),
    );
    _tasks[task.id] = task;
    _queue.enqueue(task.id, isBatchMember: isBatchMember);
    _emit(task);
    onLog?.call('submit ${task.quality.wire} ${task.inputUrl}');
    // **No record yet.** The server has not been asked, so there is
    // nothing to finish; and a record without fingerprints would let the
    // sweep adopt an older row for the same link — on a shared server,
    // somebody else's copy — and pull it and delete it.
    unawaited(_pump());
    return task;
  }

  /// The cover a task shows while it waits its turn, before the server has
  /// looked at it. **YouTube only**: its cover is known from the link
  /// alone, with no request until the picture is drawn. Any other site
  /// would need a lookup per link, a real cost for a queue of a hundred,
  /// so those wait for the server's cover as before.
  static String? waitingCover(String url) {
    final id = UrlKit.youtubeVideoId(url);
    return id == null ? null : 'https://i.ytimg.com/vi/$id/mqdefault.jpg';
  }

  /// Cancelling: a waiting task is marked at once, and a running one has
  /// its pull cut and its partial files deleted.
  void cancel(String taskId) {
    _cancelRequested.add(taskId);
    final task = _tasks[taskId];
    // Removes a **finished** task from the snapshot, for a failed card that
    // was resubmitted, so it does not linger beside the new attempt.
    // Running
    // tasks are untouched.
    if (_queue.remove(taskId) || _parked.remove(taskId)) {
      _forget(taskId);
      if (task != null) _emit(task.copyWith(phase: TaskPhase.cancelled));
      _cancelRequested.remove(taskId); // or it leaks forever
      unawaited(_cleanupOrphan(taskId));
      return;
    }
    _cancelTokens[taskId]?.cancel();
  }

  /// Removes a **finished** task from the snapshot, for a failed card that
  /// was resubmitted, so it does not linger beside the new attempt. Running
  /// tasks are untouched.
  void forget(String taskId) {
    final task = _tasks[taskId];
    if (task == null || !task.isFinished) return;
    _tasks.remove(taskId);
    _snapshots.remove(taskId);
    _fingerprints.remove(taskId);
    if (!_updates.isClosed) _updates.add(task);
  }

  Future<void> dispose() async {
    _disposed = true;
    _parked.clear();
    for (final token in _cancelTokens.values) {
      token.cancel();
    }
    await _updates.close();
  }
}
