import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../library_data.dart';
import '../screen/screen_engine.dart';
import '../shapes/shapes_data.dart';
import 'frame_sheets.dart';
import 'link_item.dart';
import 'link_settings.dart';
import 'link_snapshot.dart';
import 'look_zoom.dart';
import 'prepare_sweep.dart';

/// Takes the frames of [source] from [from] to [to], one every [step].
typedef LookTaker = Future<FrameOutcome> Function({
  required String source,
  required Map<String, String> headers,
  required Directory into,
  required File stop,
  required Duration from,
  required Duration to,
  required Duration step,
});

/// The Windows part, overridden in main; null (tests without it) takes
/// nothing.
final lookTakerProvider = Provider<LookTaker?>((ref) => null);

final lookFilesProvider = Provider<LookFiles?>((ref) {
  final folder = ref.watch(linkDataFolderProvider);
  return folder == null ? null : LookFiles(folder);
});

final lookWorkerProvider =
    NotifierProvider<LookWorker, Map<String, LookStatus>>(LookWorker.new);

/// Takes the closer looks a linked assistant asks for ([LookFiles]), one
/// at a time, while the app is open. Each request is checked here, as the
/// preparing worker checks its own: the switch on, the clip in the link
/// scope, the request fresh, and no more than [LookLimits.perHour] an
/// hour.
class LookWorker extends Notifier<Map<String, LookStatus>> {
  static const _tick = Duration(seconds: 1);
  static const _sweepEvery = Duration(hours: 1);

  final _queue = <LookRequest>[];
  final _started = <DateTime>[];
  Timer? _timer;
  DateTime? _sweptAt;
  bool _polling = false, _busy = false, _gone = false;

  DateTime _now() => DateTime.now().toUtc();

  @override
  Map<String, LookStatus> build() {
    final files = ref.watch(lookFilesProvider);
    _gone = false;
    ref.onDispose(() {
      _gone = true;
      _timer?.cancel();
    });
    if (files == null) return const {};
    _timer = Timer.periodic(_tick, (_) => unawaited(_poll(files)));
    return const {};
  }

  /// Erases every look not being taken now.
  Future<void> erase() async {
    final files = ref.read(lookFilesProvider);
    if (files == null || !await files.root.exists()) return;
    await for (final e in files.root.list()) {
      if (e is Directory && !_isBusy(e)) await deleteQuietly(e);
    }
    state = const {};
  }

  bool _isBusy(Directory folder) =>
      _busy && folder.path.endsWith(_queueHead ?? '\u0000');

  String? _queueHead;

  Future<void> _poll(LookFiles files) async {
    if (_polling) return;
    _polling = true;
    try {
      final now = _now();
      if (_sweptAt == null || now.difference(_sweptAt!) >= _sweepEvery) {
        _sweptAt = now;
        await _sweep(files, now);
      }
      // Each wait may outlast the window (or a test's container): nothing
      // is read from it once it is gone.
      if (_gone || !linkScopeReady(ref)) return;
      if (!await files.inbox.exists() || _gone) return;
      final allowed = ref.read(linkAllowsPrepareProvider);
      await for (final entry in files.inbox.list()) {
        if (_gone) return;
        if (entry is! File) continue;
        final request = await LookFiles.readRequest(entry);
        await deleteQuietly(entry);
        if (_gone) return;
        // Off, a request is dropped unread: it is no one's to grant.
        if (!allowed || request == null) continue;
        if (now.difference(request.at) > PrepareLimits.requestLife) continue;
        _accept(files, request, now);
      }
    } on FileSystemException catch (e) {
      _log('looks inbox not read: ${e.message}');
    } finally {
      _polling = false;
    }
  }

  void _accept(LookFiles files, LookRequest r, DateTime now) {
    if (linkItemOf(ref, r.clip) == null) {
      _log('look at a clip outside the link scope dropped');
      return;
    }
    _started.removeWhere((t) => now.difference(t) > const Duration(hours: 1));
    if (_started.length >= LookLimits.perHour) {
      unawaited(
        _save(files, _status(r, LookState.failed, LookFailure.tooMany)),
      );
      return;
    }
    _started.add(now);
    // A new look at a clip replaces one still waiting.
    _queue
      ..removeWhere((q) => q.clip == r.clip)
      ..add(r);
    unawaited(_pump(files));
  }

  Future<void> _pump(LookFiles files) async {
    if (_busy) return;
    _busy = true;
    try {
      while (_queue.isNotEmpty && !_gone) {
        final r = _queue.removeAt(0);
        _queueHead = r.clip;
        await _take(files, r);
      }
    } finally {
      _busy = false;
      _queueHead = null;
    }
  }

  Future<void> _take(LookFiles files, LookRequest r) async {
    final raw = files.rawOf(r.clip);
    try {
      final item = linkItemOf(ref, r.clip);
      if (item == null) return;
      await _save(files, _status(r, LookState.working));
      final source = shapeSourceOf(item, ref.read(apiClientProvider));
      if (source == null) {
        return await _save(
          files,
          _status(r, LookState.failed, LookFailure.noSource),
        );
      }
      final take = ref.read(lookTakerProvider);
      // A zoomed part is cut from the one frame at its moment.
      final moments = r.region == null
          ? lookMoments(r.fromMs, r.toMs)
          : [r.fromMs];
      await deleteQuietly(raw);
      final outcome = take == null
          ? FrameOutcome.failed
          : await take(
              source: source.url,
              headers: source.headers,
              into: raw,
              stop: File('${raw.path}.stop'),
              from: Duration(milliseconds: moments.first),
              to: Duration(milliseconds: moments.last),
              step: Duration(
                milliseconds: moments.length > 1
                    ? moments[1] - moments[0]
                    : LookLimits.finest.inMilliseconds,
              ),
            );
      if (outcome == FrameOutcome.noPicture) {
        return await _save(
          files,
          _status(r, LookState.failed, LookFailure.noPicture),
        );
      }
      if (r.region case final region?) {
        final zoom = outcome == FrameOutcome.done
            ? await writeLookZoom(raw, files.zoomOf(r.clip), region)
            : null;
        return await _save(
          files,
          zoom == null
              ? _status(r, LookState.failed, LookFailure.frames)
              : LookStatus(
                  clip: r.clip,
                  fromMs: r.fromMs,
                  toMs: r.toMs,
                  askedAt: r.at,
                  state: LookState.ready,
                  frames: [zoom.ms],
                  region: region,
                  sourceWidth: zoom.width,
                  sourceHeight: zoom.height,
                ),
        );
      }
      final frames = outcome == FrameOutcome.done
          ? await writeLookSheet(raw, files.sheetOf(r.clip))
          : const <int>[];
      await _save(
        files,
        frames.isEmpty
            ? _status(r, LookState.failed, LookFailure.frames)
            : LookStatus(
                clip: r.clip,
                fromMs: r.fromMs,
                toMs: r.toMs,
                askedAt: r.at,
                state: LookState.ready,
                frames: frames,
              ),
      );
    } on Object catch (e) {
      _log('look failed: $e');
      await _save(files, _status(r, LookState.failed, LookFailure.frames));
    } finally {
      await deleteQuietly(raw);
    }
  }

  /// Looks past their time, and folders with none, go.
  Future<void> _sweep(LookFiles files, DateTime now) async {
    if (!await files.root.exists()) return;
    await for (final e in files.root.list()) {
      if (e is! Directory || _isBusy(e)) continue;
      final clip = e.uri.pathSegments.where((p) => p.isNotEmpty).last;
      if (!SnapshotClip.isClipId(clip)) continue;
      final s = await files.readStatus(clip);
      if (s == null || s.isExpired(now)) await deleteQuietly(e);
    }
  }

  LookStatus _status(LookRequest r, LookState state, [LookFailure? why]) =>
      LookStatus(
        clip: r.clip,
        fromMs: r.fromMs,
        toMs: r.toMs,
        askedAt: r.at,
        state: state,
        failure: why,
        region: r.region,
      );

  /// Written for the companion first, then shown, so what the app shows
  /// is what the companion can read.
  Future<void> _save(LookFiles files, LookStatus s) async {
    if (_gone) return;
    try {
      await files.writeStatus(s);
    } on FileSystemException catch (e) {
      _log('look status not written: ${e.message}');
    }
    if (!_gone) state = {...state, s.clip: s};
  }

  void _log(String message) {
    if (_gone) return;
    unawaited(
      ref.read(loggerProvider).log(message, level: LogLevel.warn, tag: 'link'),
    );
  }
}
