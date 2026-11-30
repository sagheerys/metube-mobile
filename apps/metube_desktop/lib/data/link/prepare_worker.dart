import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import '../../di.dart';
import 'link_item.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';
import 'prepare_run.dart';
import 'prepare_sweep.dart';

/// The folder the companion and the app share requests and frames in.
final prepareFilesProvider = Provider<PrepareFiles?>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  return folder == null ? null : PrepareFiles(folder);
});

final prepareWorkerProvider =
    NotifierProvider<PrepareWorker, Map<String, PrepareStatus>>(
      PrepareWorker.new,
    );

/// Prepares the clips a linked assistant asks for, one at a time, while
/// the app is open. Watched by the shell for as long as the window lives.
///
/// The requests come from a folder any program on the computer can write
/// to, so each is checked here, where it counts: the switch must be on,
/// the clip in the link scope, the request fresh, and no more than
/// [PrepareLimits.perHour] are started in an hour. Nothing here sends
/// anything anywhere: the work is the app's own, on this computer.
class PrepareWorker extends Notifier<Map<String, PrepareStatus>> {
  static const _tick = Duration(seconds: 2);
  static const _renewAlive = Duration(seconds: 15);
  static const _sweepEvery = Duration(hours: 1);

  final _queue = <String>[];
  final _started = <DateTime>[];
  Timer? _timer;
  String? _current;
  DateTime? _aliveAt, _sweptAt;
  bool _polling = false;

  /// Set when the provider goes away, so work still on its way stops
  /// rather than reading from a closed container.
  bool _gone = false;

  /// Status writes in order, one at a time: two at once would race over
  /// the same side file.
  Future<void> _writes = Future.value();
  PrepareStatus? _written;

  DateTime _now() => DateTime.now().toUtc();

  @override
  Map<String, PrepareStatus> build() {
    final files = ref.watch(prepareFilesProvider);
    _gone = false;
    ref.onDispose(() {
      _gone = true;
      _timer?.cancel();
    });
    if (files == null) return const {};
    // Turned off, the clip under way stops and the rest are dropped.
    ref.listen(linkAllowsPrepareProvider, (_, allowed) {
      if (allowed) return;
      for (final id in [..._queue]) {
        stop(id);
      }
      if (_current case final id?) stop(id);
      _aliveAt = null;
      unawaited(deleteQuietly(files.alive));
    });
    _timer = Timer.periodic(_tick, (_) => unawaited(_poll(files)));
    Future.microtask(() => _poll(files));
    return const {};
  }

  /// Stops a clip under way, or takes a waiting one off.
  void stop(String clip) {
    final files = ref.read(prepareFilesProvider);
    if (files == null) return;
    if (_queue.remove(clip)) {
      unawaited(_fail(files, clip, PrepareFailure.stopped));
      return;
    }
    if (_current != clip) return;
    final halt = prepareStopFile(files, clip);
    if (!halt.existsSync()) halt.createSync(recursive: true);
    if (_itemOf(clip) case final item?) {
      stopPrepareParts(ref, item.canonicalUrl);
    }
  }

  /// Tries a clip that did not finish again, as if the assistant asked.
  void retry(String clip) =>
      _accept(clip, _now(), style: state[clip]?.styleAsked ?? false);

  /// Erases the frames of every clip not being prepared right now. What
  /// was read and transcribed stays in the library.
  ///
  /// What is on disk is erased, not only what this window shows: a clip
  /// prepared by another Ember window, or after this one last looked,
  /// would otherwise keep a ready status the companion goes on answering
  /// from for a day, and preparing it again would do nothing.
  Future<void> eraseFrames() async {
    final files = ref.read(prepareFilesProvider);
    if (files == null) return;
    final ids = {...state.keys};
    try {
      if (await files.prepared.exists()) {
        await for (final e in files.prepared.list()) {
          final name = e.uri.pathSegments.where((p) => p.isNotEmpty).last;
          if (e is Directory && SnapshotClip.isClipId(name)) ids.add(name);
        }
      }
    } on FileSystemException catch (e) {
      _log('prepared frames not listed: ${e.message}');
    }
    for (final id in ids) {
      if (id == _current || _queue.contains(id)) continue;
      await deleteQuietly(files.folderOf(id));
      // A status Windows would not let go of stays shown, as it is still
      // what the companion reads.
      if (await files.statusOf(id).exists()) {
        _log('prepared frames not erased: $id');
      } else {
        state = {...state}..remove(id);
      }
    }
  }

  Future<void> _poll(PrepareFiles files) async {
    if (_polling) return;
    _polling = true;
    try {
      final now = _now();
      if (_sweptAt == null || now.difference(_sweptAt!) >= _sweepEvery) {
        _sweptAt = now;
        final busy = {?_current, ..._queue};
        final kept = await sweepPrepared(files, now, busy: busy);
        if (_gone) return;
        state = {
          for (final MapEntry(:key, :value) in state.entries)
            if (busy.contains(key)) key: value,
          for (final s in kept) s.clip: s,
        };
      }
      final allowed = ref.read(linkAllowsPrepareProvider);
      if (allowed &&
          (_aliveAt == null || now.difference(_aliveAt!) >= _renewAlive)) {
        _aliveAt = now;
        await files.markAlive(now);
      }
      // Each wait may outlast the window (or a test's container): nothing
      // is read from it once it is gone.
      if (_gone || !linkScopeReady(ref)) return;
      if (!await files.inbox.exists() || _gone) return;
      await for (final entry in files.inbox.list()) {
        if (_gone) return;
        if (entry is! File) continue;
        final clip = PrepareFiles.clipOfRequest(entry.uri.pathSegments.last);
        final asked = clip == null ? null : await readRequest(entry);
        await deleteQuietly(entry);
        if (_gone) return;
        // Off, a request is dropped unread: it is no one's to grant.
        if (!allowed || clip == null || asked == null) continue;
        if (now.difference(asked.at) > PrepareLimits.requestLife) continue;
        _accept(clip, asked.at, style: asked.style);
      }
    } on FileSystemException catch (e) {
      _log('inbox not read: ${e.message}');
    } finally {
      _polling = false;
    }
  }

  void _accept(String clip, DateTime at, {bool style = false}) {
    final files = ref.read(prepareFilesProvider);
    if (files == null || _current == clip || _queue.contains(clip)) return;
    if (_itemOf(clip) == null) {
      // The companion never asks for a clip outside the scope; something
      // else wrote this, and it is given nothing.
      _log('request for a clip outside the link scope dropped');
      return;
    }
    final now = _now();
    _started.removeWhere((t) => now.difference(t) > const Duration(hours: 1));
    final asked = askedAgain(state[clip], clip, at, style: style, now: now);
    if (_started.length >= PrepareLimits.perHour) {
      unawaited(
        _save(
          files,
          asked.copyWith(
            state: PrepareState.failed,
            failure: PrepareFailure.tooMany,
          ),
        ),
      );
      return;
    }
    _started.add(now);
    _queue.add(clip);
    unawaited(_save(files, asked).then((_) => _pump(files)));
  }

  Future<void> _pump(PrepareFiles files) async {
    if (_current != null) return;
    while (_queue.isNotEmpty && !_gone) {
      final clip = _current = _queue.removeAt(0);
      final halt = prepareStopFile(files, clip);
      try {
        await deleteQuietly(halt);
        final item = _itemOf(clip);
        final asked = state[clip];
        if (item == null || asked == null) {
          state = {...state}..remove(clip);
          await deleteQuietly(files.folderOf(clip));
          continue;
        }
        final done = await runPrepare(
          ref,
          status: asked,
          item: item,
          files: files,
          stop: halt,
          report: (s) => unawaited(_save(files, s, often: true)),
          clock: _now,
        );
        // The new transcript and screen text reach the snapshot before
        // the assistant is told the clip is ready, so its next call finds
        // them.
        ref.invalidate(linkEntriesProvider);
        await Future<void>.delayed(const Duration(seconds: 2));
        await _save(files, done);
      } on Object catch (e) {
        _log('preparing failed: $e');
        await _fail(files, clip, PrepareFailure.frames);
      } finally {
        await deleteQuietly(halt);
        _current = null;
      }
    }
  }

  LibraryItem? _itemOf(String clip) => linkItemOf(ref, clip);

  Future<void> _fail(PrepareFiles files, String clip, PrepareFailure f) async {
    final s = state[clip];
    if (s == null) return;
    await _save(files, s.copyWith(state: PrepareState.failed, failure: f));
  }

  /// Shows [s] and writes it for the companion. Progress reported [often]
  /// is written only every few percent; a new step or state always is.
  Future<void> _save(
    PrepareFiles files,
    PrepareStatus s, {
    bool often = false,
  }) {
    if (_gone) return _writes;
    state = {...state, s.clip: s};
    final last = _written;
    if (often &&
        last != null &&
        last.clip == s.clip &&
        last.state == s.state &&
        last.step == s.step &&
        last.frames.length == s.frames.length &&
        (s.percent - last.percent).abs() < 5) {
      return _writes;
    }
    _written = s;
    return _writes = _writes.then((_) async {
      try {
        await files.writeStatus(s);
      } on FileSystemException catch (e) {
        _log('status not written: ${e.message}');
      }
    });
  }

  void _log(String message) {
    if (_gone) return;
    unawaited(
      ref.read(loggerProvider).log(message, level: LogLevel.warn, tag: 'link'),
    );
  }
}
