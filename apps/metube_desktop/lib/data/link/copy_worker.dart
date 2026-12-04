import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../file_copy.dart';
import '../folders_data.dart';
import '../local_copies.dart';
import 'link_item.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';
import 'prepare_sweep.dart';

/// The folder the companion and the app share copy requests in.
final copyFilesProvider = Provider<CopyFiles?>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  return folder == null ? null : CopyFiles(folder);
});

final copyWorkerProvider =
    NotifierProvider<CopyWorker, Map<String, CopyStatus>>(CopyWorker.new);

/// Copies the clips a linked assistant asks for from the user's server
/// onto this computer, so an assistant with a terminal works on the file
/// instead of fetching the clip from the internet. Watched by the shell
/// for as long as the window lives.
///
/// A copy is an ordinary offline copy: it goes through the same queue the
/// user's own copies do, shows in the downloads, plays from disk and is
/// removed with "Remove local copy". Only the app pulls it, with the
/// server's address and password it already holds; the companion never
/// sees either.
///
/// The requests come from a folder any program on the computer can write
/// to, so each is checked here: the link on, preparing allowed, AI not
/// stopped, the request fresh, the clip in the link scope and not private,
/// no larger than [CopyLimits.maxBytes], one at a time and no more than
/// [CopyLimits.perHour] in an hour.
class CopyWorker extends Notifier<Map<String, CopyStatus>> {
  static const _tick = Duration(seconds: 2);

  /// Room kept free beyond the clip itself, as for the user's own copies.
  static const _spareBytes = 512 * 1024 * 1024;

  final _queue = <String>[];
  final _started = <DateTime>[];
  Timer? _timer;
  bool _polling = false, _gone = false;

  /// The clip being copied now, the copy that carries it, and whether this
  /// worker started that copy (the user may have started it before).
  String? _current, _copyId;
  bool _ours = false;

  /// Status writes in order, one at a time.
  Future<void> _writes = Future.value();
  final _written = <String, CopyStatus>{};

  DateTime _now() => DateTime.now().toUtc();

  @override
  Map<String, CopyStatus> build() {
    final files = ref.watch(copyFilesProvider);
    _gone = false;
    ref.onDispose(() {
      _gone = true;
      _timer?.cancel();
    });
    if (files == null) return const {};
    // What an earlier run left answers no request now.
    _writes = _writes.then((_) => deleteQuietly(files.statuses));
    ref.listen(linkAllowsPrepareProvider, (_, allowed) {
      if (!allowed) _stopAll(files);
    });
    ref.listen(localCopiesProvider, (_, copies) => _follow(files, copies));
    _timer = Timer.periodic(_tick, (_) => unawaited(_poll(files)));
    Future.microtask(() => _poll(files));
    return const {};
  }

  Future<void> _poll(CopyFiles files) async {
    if (_polling) return;
    _polling = true;
    try {
      // Each wait may outlast the window (or a test's container): nothing
      // is read from it once it is gone.
      if (_gone || !linkScopeReady(ref)) return;
      if (!await files.inbox.exists() || _gone) return;
      final allowed = ref.read(linkAllowsPrepareProvider);
      final now = _now();
      await for (final entry in files.inbox.list()) {
        if (_gone) return;
        if (entry is! File) continue;
        final clip = CopyFiles.clipOfRequest(entry.uri.pathSegments.last);
        final at = clip == null
            ? null
            : await CopyFiles.readRequest(entry, clip);
        await deleteQuietly(entry);
        if (_gone) return;
        // Off, a request is dropped unread: it is no one's to grant.
        if (!allowed || clip == null || at == null) continue;
        if (now.difference(at).abs() > CopyLimits.requestLife) continue;
        _accept(files, clip, at);
      }
    } on FileSystemException catch (e) {
      _log('copy inbox not read: ${e.message}');
    } finally {
      _polling = false;
    }
  }

  void _accept(CopyFiles files, String clip, DateTime at) {
    if (_current == clip || _queue.contains(clip)) return;
    final item = linkItemOf(ref, clip);
    if (item == null) {
      // The companion never asks for a clip outside the scope; something
      // else wrote this, and it is given nothing.
      _log('copy request for a clip outside the link scope dropped');
      return;
    }
    final now = _now();
    final asked = CopyStatus(
      clip: clip,
      state: CopyState.fetching,
      askedAt: at,
      changedAt: now,
    );
    if (_hasCopy(item.localPath)) {
      _save(files, asked.copyWith(state: CopyState.ready));
      return;
    }
    _started.removeWhere((t) => now.difference(t) > const Duration(hours: 1));
    if (_started.length >= CopyLimits.perHour) {
      _fail(files, asked, CopyFailure.tooMany);
      return;
    }
    _started.add(now);
    _queue.add(clip);
    _save(files, asked);
    unawaited(_pump(files));
  }

  /// Starts the next clip waiting, unless one is being copied.
  Future<void> _pump(CopyFiles files) async {
    while (_current == null && _queue.isNotEmpty && !_gone) {
      final clip = _current = _queue.removeAt(0);
      final asked = state[clip];
      final failure = asked == null ? null : await _start(clip);
      if (_gone) return;
      if (asked == null || failure != null) {
        if (asked != null) _fail(files, asked, failure!);
        if (_current == clip) _current = null;
        continue;
      }
      if (_current != clip) {
        // Turned off while the copy was being handed over.
        if (_ours && _copyId != null) {
          ref.read(localCopiesProvider.notifier).cancel(_copyId!);
        }
        _copyId = null;
        continue;
      }
      // Already done or failed by the time it was found.
      _follow(files, ref.read(localCopiesProvider));
    }
  }

  /// Hands [clip] to the copies' queue, or says why it cannot be copied.
  Future<CopyFailure?> _start(String clip) async {
    final item = linkItemOf(ref, clip);
    if (item == null) return CopyFailure.stopped;
    final source = copySourceOf(item);
    if (source == null) return CopyFailure.notOnServer;
    final size = item.sizeBytes;
    if (size != null && size > CopyLimits.maxBytes) {
      return CopyFailure.tooLarge;
    }
    bool same(LocalCopy c) =>
        c.kind == CopyKind.offline && c.canonicalUrl == item.canonicalUrl;
    final copies = ref.read(localCopiesProvider.notifier);
    // The user is copying it already: that copy is the answer.
    final theirs = ref
        .read(localCopiesProvider)
        .where((c) => c.isActive && same(c))
        .lastOrNull;
    if (theirs != null) {
      _copyId = theirs.id;
      _ours = false;
      return null;
    }
    final folder = await ref.read(offlineFolderProvider.future);
    if (folder == null) return CopyFailure.noFolder;
    final free = ref.read(freeBytesProvider)(folder);
    if (size != null && free != null && free < size + _spareBytes) {
      return CopyFailure.noSpace;
    }
    if (!await copies.makeOffline(source)) return CopyFailure.noFolder;
    final copy = ref.read(localCopiesProvider).where(same).lastOrNull;
    if (copy == null) return CopyFailure.failed;
    _copyId = copy.id;
    _ours = true;
    return null;
  }

  /// Writes how the copy under way stands, and finishes it once it ends.
  void _follow(CopyFiles files, List<LocalCopy> copies) {
    final clip = _current, id = _copyId;
    final asked = clip == null ? null : state[clip];
    if (clip == null || id == null || asked == null) return;
    final copy = copies.where((c) => c.id == id).firstOrNull;
    final now = _now();
    switch (copy?.phase) {
      case CopyPhase.queued || CopyPhase.pulling:
        final percent = (copy!.progress * 100).floor().clamp(0, 99);
        _save(files, asked.copyWith(percent: percent), often: true);
        return;
      case CopyPhase.done:
        _save(
          files,
          asked.copyWith(state: CopyState.ready, percent: 100, changedAt: now),
        );
      case CopyPhase.failed:
        _fail(files, asked, CopyFailure.failed);
      case CopyPhase.cancelled || null:
        _fail(files, asked, CopyFailure.cancelled);
    }
    _current = _copyId = null;
    unawaited(_pump(files));
  }

  /// Turned off, nothing waits and the copy this worker started stops; a
  /// copy the user started goes on, as theirs.
  void _stopAll(CopyFiles files) {
    for (final clip in [..._queue, ?_current]) {
      if (state[clip] case final asked?) {
        _fail(files, asked, CopyFailure.stopped);
      }
    }
    _queue.clear();
    final id = _copyId;
    final ours = _ours;
    _current = _copyId = null;
    if (id != null && ours) ref.read(localCopiesProvider.notifier).cancel(id);
  }

  static bool _hasCopy(String? path) =>
      path != null &&
      FileSystemEntity.typeSync(path) == FileSystemEntityType.file;

  void _fail(CopyFiles files, CopyStatus asked, CopyFailure f) => _save(
    files,
    asked.copyWith(state: CopyState.failed, failure: f, changedAt: _now()),
  );

  /// Shows [s] and writes it for the companion. Progress reported [often]
  /// is written only every few percent; a new state always is.
  void _save(CopyFiles files, CopyStatus s, {bool often = false}) {
    if (_gone) return;
    state = {...state, s.clip: s};
    final last = _written[s.clip];
    if (often &&
        last != null &&
        last.state == s.state &&
        (s.percent - last.percent).abs() < 5) {
      return;
    }
    _written[s.clip] = s;
    _writes = _writes.then((_) async {
      try {
        await files.writeStatus(s);
      } on FileSystemException catch (e) {
        _log('copy status not written: ${e.message}');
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
