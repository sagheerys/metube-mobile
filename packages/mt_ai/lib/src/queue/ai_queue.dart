import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../provider/ai_failure.dart';
import 'ai_batch.dart';
import 'ai_job.dart';

part 'ai_queue_auto.dart';
part 'ai_queue_batch.dart';

/// A running job that has said nothing for this long was cut short.
const staleAfter = Duration(minutes: 2);

/// At most this many failed jobs are kept to show; beyond it they are
/// counted.
const _problemsKept = 500;

/// The jobs for the models, kept in a file so they outlive the app: a
/// closed app, a sleeping phone or a restart resumes where it was.
///
/// This device's alone; it is never synced.
final class AiQueue {
  AiQueue(this.file, {DateTime Function()? clock, Random? random})
    : _clock = clock ?? DateTime.now,
      _random = random ?? Random();

  final File file;
  final DateTime Function() _clock;
  final Random _random;
  List<AiJob>? _jobs;
  final _batches = <AiBatch>[];
  Future<List<AiJob>>? _loading;
  AiQueueStop? _stop;
  int _droppedProblems = 0;
  String? _autoDay;
  int _autoCount = 0;
  Future<void> _writes = Future.value();

  DateTime get now => _clock();

  Future<List<AiJob>> jobs() async => List.unmodifiable(await _load());

  /// Why every job is held, when they are.
  Future<AiQueueStop?> stopped() async {
    await _load();
    final s = _stop;
    if (s?.until case final until? when !now.isBefore(until)) {
      _stop = null;
      await _save();
    }
    return _stop;
  }

  /// Adds a job, or returns the one already waiting or running with the
  /// same identity: two taps send one request.
  Future<AiJob> add({
    required String task,
    required String canonicalUrl,
    required String language,
    required String host,
    required String model,
    String? source,
    bool automatic = false,
  }) async {
    final jobs = await _load();
    final fresh = AiJob(
      id: _newId(),
      task: task,
      canonicalUrl: canonicalUrl,
      language: language,
      source: source,
      host: host,
      model: model,
      createdAt: now,
      automatic: automatic,
    );
    for (final j in jobs) {
      if (j.active && j.key == fresh.key) return j;
    }
    // A failed job of the same identity is replaced by the new request.
    jobs.removeWhere((j) => j.key == fresh.key);
    jobs.add(fresh);
    await _save();
    return fresh;
  }

  String _newId() =>
      '${now.microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 30).toRadixString(36)}';

  Future<void> put(AiJob job) async {
    final jobs = await _load();
    final i = jobs.indexWhere((j) => j.id == job.id);
    if (i < 0) return;
    if (job.state == AiJobState.done) {
      jobs.removeAt(i);
      if (job.batch case final batch?) _countDone(batch);
    } else {
      jobs[i] = job;
    }
    _trimProblems(jobs);
    await _save();
  }

  /// The next job due, or null.
  Future<AiJob?> next() async {
    if (await stopped() != null) return null;
    for (final j in await _load()) {
      if (j.state != AiJobState.waiting || j.held) continue;
      if (_batchPaused(j.batch)) continue;
      if (j.nextAt == null || !now.isBefore(j.nextAt!)) return j;
    }
    return null;
  }

  /// When the next waiting job falls due, if one is waiting for a time.
  Future<DateTime?> nextDue() async {
    DateTime? soonest;
    for (final j in await _load()) {
      if (j.state != AiJobState.waiting || j.nextAt == null) continue;
      if (soonest == null || j.nextAt!.isBefore(soonest)) soonest = j.nextAt;
    }
    return soonest;
  }

  Future<void> stop(
    AiFailureKind kind, {
    DateTime? until,
    AiBlockedBy? blockedBy,
  }) async {
    await _load();
    _stop = (kind: kind, at: now, until: until, blockedBy: blockedBy);
    await _save();
  }

  Future<void> resume() async {
    await _load();
    _stop = null;
    await _save();
  }

  /// Takes away every job for a clip that was deleted. Returns how many.
  Future<int> dropClip(String canonicalUrl) async {
    final jobs = await _load();
    final before = jobs.length;
    jobs.removeWhere((j) => j.canonicalUrl == canonicalUrl);
    await _save();
    return before - jobs.length;
  }

  /// The failed jobs, grouped by why: "37 clips: the provider asks to slow
  /// down", not 37 rows.
  Future<Map<AiFailureKind, List<AiJob>>> problems() async {
    final out = <AiFailureKind, List<AiJob>>{};
    for (final j in await _load()) {
      if (j.state == AiJobState.failed && j.failure != null) {
        (out[j.failure!] ??= []).add(j);
      }
    }
    return out;
  }

  /// Failed jobs beyond those kept, counted only.
  int get droppedProblems => _droppedProblems;

  /// Every failed job of [kind] waits to run again from the start.
  Future<int> retry(AiFailureKind kind) => _eachFailed(
    kind,
    (j) => j.copyWith(
      state: AiJobState.waiting,
      attempts: 0,
      nextAt: now,
      clearFailure: true,
    ),
  );

  /// Every failed job of [kind] is let go.
  Future<int> skip(AiFailureKind kind) => _eachFailed(kind, (_) => null);

  Future<int> _eachFailed(AiFailureKind kind, AiJob? Function(AiJob) to) async {
    final jobs = await _load();
    var count = 0;
    for (var i = jobs.length - 1; i >= 0; i--) {
      final j = jobs[i];
      if (j.state != AiJobState.failed || j.failure != kind) continue;
      count++;
      final next = to(j);
      next == null ? jobs.removeAt(i) : jobs[i] = next;
    }
    await _save();
    return count;
  }

  void _trimProblems(List<AiJob> jobs) {
    final failed = [
      for (final j in jobs)
        if (j.state == AiJobState.failed) j,
    ];
    if (failed.length <= _problemsKept) return;
    final extra = failed.take(failed.length - _problemsKept).toSet();
    _droppedProblems += extra.length;
    jobs.removeWhere(extra.contains);
  }

  /// Read once, however many ask at the same moment: each read used to
  /// add the file's batches again, and a second read could drop a write
  /// made after the first.
  Future<List<AiJob>> _load() async => _jobs ?? await (_loading ??= _read());

  Future<List<AiJob>> _read() async {
    final jobs = <AiJob>[];
    _batches.clear();
    if (await file.exists()) {
      try {
        final json = jsonDecode(await file.readAsString());
        if (json is Map) {
          for (final raw in (json['jobs'] as List?) ?? const []) {
            if (AiJob.fromJson(raw) case final j?) jobs.add(_recovered(j));
          }
          _stop = _stopFrom(json['stopped']);
          _droppedProblems = json['dropped'] is int
              ? json['dropped'] as int
              : 0;
          if (json['auto'] case {
            'day': final String day,
            'count': final int count,
          }) {
            _autoDay = day;
            _autoCount = count;
          }
          for (final raw in (json['batches'] as List?) ?? const []) {
            if (AiBatch.fromJson(raw) case final b?) _batches.add(b);
          }
        }
      } on FormatException {
        await file.rename('${file.path}.damaged');
      }
    }
    return _jobs = jobs;
  }

  /// A job left running by an app that went away waits to run again.
  AiJob _recovered(AiJob j) {
    if (j.state != AiJobState.running) return j;
    final beat = j.heartbeatAt;
    if (beat != null && now.difference(beat) < staleAfter) return j;
    return j.copyWith(
      state: AiJobState.waiting,
      interrupted: true,
      nextAt: now,
    );
  }

  static AiQueueStop? _stopFrom(Object? raw) {
    if (raw is! Map) return null;
    final kind = AiFailureKind.values.asNameMap()['${raw['kind']}'];
    final at = DateTime.tryParse('${raw['at']}');
    if (kind == null || at == null) return null;
    return (
      kind: kind,
      at: at,
      until: DateTime.tryParse('${raw['until']}'),
      blockedBy: AiBlockedBy.values.asNameMap()['${raw['by']}'],
    );
  }

  Future<void> _save() {
    final jobs = _jobs ?? const <AiJob>[];
    final stop = _stop;
    final text = jsonEncode({
      'schema': 1,
      'jobs': [for (final j in jobs) j.toJson()],
      if (stop != null)
        'stopped': {
          'kind': stop.kind.name,
          'at': stop.at.toUtc().toIso8601String(),
          'until': ?stop.until?.toUtc().toIso8601String(),
          'by': ?stop.blockedBy?.name,
        },
      if (_droppedProblems > 0) 'dropped': _droppedProblems,
      if (_autoDay case final day?) 'auto': {'day': day, 'count': _autoCount},
      if (_batches.isNotEmpty)
        'batches': [for (final b in _batches) b.toJson()],
    });
    final write = _writes.then((_) async {
      await file.parent.create(recursive: true);
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(text, flush: true);
      await temp.rename(file.path);
    });
    _writes = write.catchError((_) {});
    return write;
  }
}
