import 'dart:async';

import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import 'ai_job.dart';
import 'ai_queue.dart';

/// Does one job: builds the request from the job's own provider and
/// model, sends it, and saves the result. Throws [AiFailure] when it fails.
typedef AiJobWork = Future<void> Function(AiJob job, AiCancel cancel);

/// Consecutive failures of one kind that stop the queue with one message,
/// instead of five hundred.
const breakerLimit = 5;

/// Runs the queue's jobs one at a time and decides, from each failure's
/// kind, what follows: run it again after a wait, go on to the next job,
/// or stop the queue until the user deals with the cause.
final class AiQueueRunner {
  AiQueueRunner(
    this.queue,
    this.work, {
    this.heartbeat = const Duration(seconds: 30),
    this.baseDelay = const Duration(seconds: 5),
    this.autoPerDay,
  });

  final AiQueue queue;
  final AiJobWork work;

  /// The daily cap on automatic work, read at each automatic job; null
  /// (or none) for no cap, as for a provider at home, which costs nothing.
  final Future<int?> Function()? autoPerDay;
  final Duration heartbeat;
  final Duration baseDelay;

  AiCancel? _running;
  String? _runningId;
  AiFailureKind? _lastKind;
  int _streak = 0;
  bool _held = false;

  /// Runs every job that is due, then returns.
  Future<void> drain() async {
    while (await runOnce()) {}
  }

  /// Runs the next due job. False when none was due.
  Future<bool> runOnce() async {
    final job = await queue.next();
    if (job == null) return false;
    if (await _overCap(job)) {
      await queue.put(
        job.copyWith(
          held: true,
          failure: AiFailureKind.blockedBySetting,
          failureDetails:
              '${AiFailureKind.blockedBySetting.name} · '
              '${AiBlockedBy.dailyCap.name}',
        ),
      );
      return true;
    }
    final cancel = AiCancel();
    _running = cancel;
    _runningId = job.id;
    var current = job.copyWith(
      state: AiJobState.running,
      attempts: job.attempts + 1,
      heartbeatAt: queue.now,
    );
    await queue.put(current);
    final beat = Timer.periodic(heartbeat, (_) {
      current = current.copyWith(heartbeatAt: queue.now);
      unawaited(queue.put(current));
    });
    try {
      await work(current, cancel);
      beat.cancel();
      _streak = 0;
      _lastKind = null;
      await queue.put(current.copyWith(state: AiJobState.done));
    } on AiFailure catch (f) {
      beat.cancel();
      await _failed(current, f);
    } on Object catch (e) {
      beat.cancel();
      await _failed(current, AiFailure(AiFailureKind.unknown, message: '$e'));
    } finally {
      _running = null;
      _runningId = null;
    }
    return true;
  }

  /// A subscription that brings in hundreds of clips must not spend
  /// without the user knowing: past the cap, automatic work waits for a
  /// yes. A job tried before has its slot already.
  Future<bool> _overCap(AiJob job) async {
    if (!job.automatic || job.approved || job.attempts > 0) return false;
    final cap = await autoPerDay?.call();
    if (cap == null) return false;
    return !await queue.takeAutoSlot(cap);
  }

  /// Cancels the running job now, for a privacy switch ("local only",
  /// "stop all AI") that cannot wait for the job to finish. With [kind],
  /// the queue stops too.
  Future<void> stopNow({AiFailureKind? kind, AiBlockedBy? blockedBy}) async {
    if (kind != null) {
      _held = true;
      await queue.stop(kind, blockedBy: blockedBy);
    }
    _running?.cancel();
  }

  /// Cancels one job, running or waiting.
  Future<void> cancel(String jobId) async {
    if (_runningId == jobId) _running?.cancel();
    for (final j in await queue.jobs()) {
      if (j.id == jobId && j.state != AiJobState.running) {
        await queue.put(j.copyWith(state: AiJobState.cancelled));
      }
    }
  }

  Future<void> _failed(AiJob job, AiFailure f) async {
    final kind = f.kind;
    if (kind == AiFailureKind.cancelled) {
      // Held by a setting, not cancelled by the user: it waits to run
      // again once the setting allows it, the try not counted.
      await queue.put(
        _held
            ? job.copyWith(
                state: AiJobState.waiting,
                attempts: job.attempts - 1,
              )
            : job.copyWith(state: AiJobState.cancelled),
      );
      _held = false;
      return;
    }
    // A refusal is about one clip, not a sign the provider is failing.
    if (kind != AiFailureKind.refused) {
      _streak = _lastKind == kind ? _streak + 1 : 1;
      _lastKind = kind;
    }
    final failed = job.copyWith(failure: kind, failureDetails: f.details);
    if (f.blockedBy == AiBlockedBy.monthlyCap) {
      // Nothing was sent and nothing is wrong with the job: it waits for
      // the cap to be raised or the month to turn, its try not counted.
      await queue.put(
        failed.copyWith(state: AiJobState.waiting, attempts: job.attempts - 1),
      );
      await queue.stop(kind, blockedBy: AiBlockedBy.monthlyCap);
      return;
    }
    if (kind == AiFailureKind.dailyQuota) {
      final tomorrow = _tomorrow(queue.now);
      await queue.put(
        failed.copyWith(state: AiJobState.waiting, nextAt: tomorrow),
      );
      await queue.stop(kind, until: tomorrow);
      return;
    }
    if (job.attempts <= kind.retries) {
      final wait = f.retryAfter ?? baseDelay * _pow4(job.attempts - 1);
      await queue.put(
        failed.copyWith(state: AiJobState.waiting, nextAt: queue.now.add(wait)),
      );
    } else if (kind.queue == AiQueueEffect.wait) {
      // Waiting for the network or a machine to come back: not a failure.
      await queue.put(
        failed.copyWith(
          state: AiJobState.waiting,
          nextAt: queue.now.add(const Duration(minutes: 5)),
        ),
      );
    } else {
      await queue.put(failed.copyWith(state: AiJobState.failed));
    }
    if (kind.queue == AiQueueEffect.stop && job.attempts > kind.retries) {
      await queue.stop(kind, blockedBy: f.blockedBy);
    } else if (_streak >= breakerLimit) {
      await queue.stop(kind);
    }
  }

  static int _pow4(int n) => n <= 0 ? 1 : 4 * _pow4(n - 1);

  /// A provider's day is counted in UTC.
  static DateTime _tomorrow(DateTime now) {
    final u = now.toUtc();
    return DateTime.utc(u.year, u.month, u.day + 1);
  }
}
