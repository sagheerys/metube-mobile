import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

import 'auto_tag_new_clips.dart';
import 'batch_plan.dart';
import 'batch_work.dart';
import 'folder_rules.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

/// `%APPDATA%\MeTube Ember\ai\queue.json`, overridden in main; null in
/// tests that have no batches.
final aiQueueProvider = Provider<AiQueue?>((ref) => null);

/// The AI work that goes on by itself while Ember is open: new clips
/// tagged, and a library batch closed halfway carried on. The shell
/// watches it once.
final aiBackgroundProvider = Provider<void>((ref) {
  ref
    ..watch(autoTagNewClipsProvider)
    ..watch(batchJobsProvider)
    ..watch(folderRuleWorkProvider);
});

/// What did not finish, grouped by why, what waits for a yes past the
/// day's cap, and why the queue stopped: the head of the provider page.
typedef AiUnfinished = ({
  Map<AiFailureKind, List<AiJob>> problems,
  int held,
  AiQueueStop? stop,
});

final aiUnfinishedProvider = FutureProvider<AiUnfinished>((ref) async {
  ref.watch(batchJobsProvider);
  final q = ref.watch(aiQueueProvider);
  if (q == null) {
    return (
      problems: const <AiFailureKind, List<AiJob>>{},
      held: 0,
      stop: null,
    );
  }
  return (
    problems: await q.problems(),
    held: (await q.held()).length,
    stop: await q.stopped(),
  );
});

/// A batch and where it stands.
typedef BatchView = ({AiBatch batch, AiBatchCounts counts});

/// Every batch, and why the queue under them stopped when it did: a
/// privacy switch, or a provider failing the same way again and again.
typedef BatchesState = ({List<BatchView> views, AiQueueStop? stop});

final batchJobsProvider = NotifierProvider<BatchJobs, BatchesState>(
  BatchJobs.new,
);

/// The library batches: their clips run one after another through the
/// queue, which outlives the app, so a batch closed halfway goes on by
/// itself the next time Ember opens. The user asked for it and saw its
/// cost; asking again would only be in the way.
class BatchJobs extends Notifier<BatchesState> {
  AiQueueRunner? _runner;
  bool _pumping = false;
  Timer? _wake;

  /// Set once the app lets go of the batches: a run still finishing then
  /// stops quietly rather than reading what is gone.
  bool _disposed = false;

  AiQueue? get _queue => ref.read(aiQueueProvider);

  @override
  BatchesState build() {
    // A privacy switch stops the clip being sent now, and holds the rest
    // until it is switched back.
    ref
      ..listen(
        aiOffProvider,
        (_, off) => unawaited(_hold(off, AiBlockedBy.aiOff)),
      )
      ..listen(
        aiProviderStateProvider.select((s) {
          final settings = s.valueOrNull?.settings;
          return settings != null && settings.localOnly && !settings.local;
        }),
        (was, now) {
          if (now != (was ?? false)) {
            unawaited(_hold(now, AiBlockedBy.localOnly));
          }
        },
      )
      // A raised cap lets a queue the cap stopped go on; if the month is
      // still over it, the next clip stops it again before anything leaves.
      ..listen(
        aiProviderStateProvider.select((s) => s.valueOrNull?.budget.tokens),
        (_, _) => unawaited(_hold(false, AiBlockedBy.monthlyCap)),
      )
      ..onDispose(() {
        _disposed = true;
        _wake?.cancel();
      });
    unawaited(
      Future.microtask(() async {
        await _refresh();
        _pump();
      }),
    );
    return (views: const [], stop: null);
  }

  /// What a batch of [clips] would do, for its dialog.
  Future<BatchPlan?> plan(
    BatchTask task,
    List<LibraryItem> clips, {
    required BatchWhere where,
    String? to,
  }) => planBatch(ref, task, clips, where: where, to: to);

  /// Starts [plan]'s clips, or its first five as a sample.
  Future<void> start(BatchPlan plan, {bool trial = false}) async {
    final queue = _queue;
    if (queue == null || plan.urls.isEmpty) return;
    await queue.addBatch(
      task: plan.task.job,
      scope: plan.where.scope,
      label: plan.where.label,
      language: plan.language,
      host: plan.host,
      model: plan.model,
      urls: trial ? plan.urls.take(batchTrialSize).toList() : plan.urls,
      trial: trial,
    );
    await _refresh();
    _pump();
  }

  Future<void> pause(String id, {required bool paused}) async {
    await _queue?.pauseBatch(id, paused: paused);
    await _refresh();
    if (!paused) _pump();
  }

  /// Lets go of what is left; what finished stays.
  Future<void> stop(String id) async {
    final running = await _queue?.cancelBatch(id);
    if (running != null) await _runner?.cancel(running);
    await _refresh();
  }

  /// Forgets a batch that ended, once its line was read.
  Future<void> dismiss(String id) async {
    await _queue?.dismissBatch(id);
    await _refresh();
  }

  /// The user's answer to what did not finish, or waits past the cap.
  Future<void> retry(AiFailureKind kind) => _after((q) => q.retry(kind));
  Future<void> skip(AiFailureKind kind) => _after((q) => q.skip(kind));
  Future<void> approveHeld() => _after((q) => q.approveHeld());
  Future<void> skipHeld() => _after((q) => q.skipHeld());

  Future<void> _after(Future<Object?> Function(AiQueue q) change) async {
    final queue = _queue;
    if (queue == null) return;
    await change(queue);
    await _refresh();
    _pump();
  }

  /// Picks up jobs queued from elsewhere (a folder's rule).
  Future<void> wake() async {
    await _refresh();
    _pump();
  }

  /// Lets a stopped queue go on, once the user has seen why it stopped.
  Future<void> resumeQueue() async {
    await _queue?.resume();
    await _refresh();
    _pump();
  }

  Future<void> _hold(bool held, AiBlockedBy by) async {
    final queue = _queue;
    if (queue == null) return;
    final stopped = await queue.stopped();
    if (held) {
      await (_runner ??= _newRunner(
        queue,
      )).stopNow(kind: AiFailureKind.blockedBySetting, blockedBy: by);
    } else if (stopped?.kind == AiFailureKind.blockedBySetting &&
        (stopped?.blockedBy ?? by) == by) {
      await queue.resume();
      _pump();
    }
    await _refresh();
  }

  AiQueueRunner _newRunner(AiQueue queue) => AiQueueRunner(
    queue,
    (job, cancel) => runBatchJob(ref, job, cancel),
    // A folder's rule queues automatic work: it counts against the day's
    // cap and the rest waits for a yes. A batch the user asked for does not.
    autoPerDay: ref.read(aiProviderStoreProvider).autoPerDay,
  );

  void _pump() {
    final queue = _queue;
    if (queue == null || _pumping) return;
    _pumping = true;
    _wake?.cancel();
    final runner = _runner ??= _newRunner(queue);
    unawaited(() async {
      try {
        while (!_disposed && await runner.runOnce()) {
          await _refresh();
        }
      } finally {
        _pumping = false;
        await _refresh();
        // A clip waiting for a retry is picked up when it falls due.
        final due = _disposed ? null : await queue.nextDue();
        if (due != null && !_disposed) {
          final wait = due.difference(DateTime.now());
          _wake = Timer(wait.isNegative ? Duration.zero : wait, _pump);
        }
      }
    }());
  }

  Future<void> _refresh() async {
    if (_disposed) return;
    final queue = _queue;
    if (queue == null) return;
    state = (
      views: [
        for (final b in await queue.batches())
          if (await queue.batchCounts(b.id) case final c?)
            (batch: b, counts: c),
      ],
      stop: await queue.stopped(),
    );
  }
}
