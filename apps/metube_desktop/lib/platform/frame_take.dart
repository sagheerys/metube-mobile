import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:media_kit/ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart';

import 'package:mt_ai/mt_ai.dart' show PrepareLimits;

import '../data/screen/screen_engine.dart';

part 'frame_engine.dart';

/// Frames of a clip for reading its screen, taken by **the libmpv the
/// player already ships**: a paused engine with no window and no sound,
/// sent to each moment in turn, writing the frame there as a picture named
/// by its second.
///
/// One frame each [FrameSpacing.stepFor] the clip's length, exactly
/// where asked rather than at the nearest keyframe: a reel's keyframes are
/// five seconds apart, longer than most of its on-screen captions.
/// Measured 2026-11-19: a 43-second reel in 2.4 s (30 frames), a
/// three-minute reel in 12 s (120), an 18-minute talk in 25 s (278, one
/// every four seconds). The engine's own frame-rate filter is not built
/// into this libmpv, and its picture output names files by count, not by
/// time, so neither is used.
///
/// **A long clip prepared for an assistant is the exception**: its frames
/// are only candidates to pick scene changes from, so each is taken at the
/// keyframe nearest its moment, by [_engines] engines at once, each on its
/// own stretch. An exact seek decodes everything from the keyframe before
/// it; measured 2026-11-22 on an 11-minute AV1 clip from the server, that
/// was 190 s, keyframes alone 62 s and keyframes over three engines 39 s
/// (more engines on exact seeks barely helped: the decoder already uses
/// every core). Encoders put a keyframe at each cut, so these land on the
/// scenes' first frames.
Future<FrameOutcome> takeFrames({
  required String source,
  required Map<String, String> headers,
  required Directory into,
  required File stop,
  FrameSpacing spacing = FrameSpacing.screen,
  void Function(int done, int total)? onProgress,
}) => _run(source, headers, into, stop, spacing, onProgress, (0, -1, 0));

/// Frames from [from] to [to] of [source], one every [step], exactly where
/// asked: the closer look at a stretch an assistant asks for.
Future<FrameOutcome> takeLook({
  required String source,
  required Map<String, String> headers,
  required Directory into,
  required File stop,
  required Duration from,
  required Duration to,
  required Duration step,
}) {
  double sec(Duration d) => d.inMilliseconds / 1000;
  final stretch = (sec(from), sec(to), sec(step));
  return _run(source, headers, into, stop, FrameSpacing.screen, null, stretch);
}

/// The first engine takes [start]: (0, -1, 0) for a whole clip, or a
/// stretch with its own step.
Future<FrameOutcome> _run(
  String source,
  Map<String, String> headers,
  Directory into,
  File stop,
  FrameSpacing spacing,
  void Function(int done, int total)? onProgress,
  (double, double, double) start,
) async {
  final header = [
    for (final MapEntry(:key, :value) in headers.entries)
      if (!value.contains(',') && !key.contains(',')) '$key: $value',
  ].join(',');
  await into.create(recursive: true);
  final port = ReceivePort();
  final done = Completer<FrameOutcome>();
  final outcomes = <FrameOutcome>[];
  var running = 1, got = 0, total = 1;
  Future<void> spawn(double from, double to, [double step = 0]) =>
      Isolate.spawn(_take, (
        port.sendPort,
        source,
        header,
        into.path,
        stop.path,
        spacing.index,
        from,
        to,
        step,
      ), onError: port.sendPort);
  void ended(FrameOutcome outcome) {
    outcomes.add(outcome);
    if (--running > 0) return;
    // Moments that shared a keyframe were taken once, so fewer frames came
    // than were counted on; the step is still whole.
    if (got > 0) onProgress?.call(got, got);
    done.complete(_together(outcomes, got));
  }

  port.listen((message) {
    switch (message) {
      // The first engine found a long clip: the rest of it goes to more
      // engines, a stretch each.
      case ['split', final double length, final int frames]:
        total = frames;
        for (var i = 1; i < _engines; i++) {
          running++;
          unawaited(spawn(length * i / _engines, length * (i + 1) / _engines));
        }
      case ['total', final int frames]:
        total = frames;
      case ['frame']:
        got++;
        onProgress?.call(got, total < got ? got : total);
      case final int code:
        ended(FrameOutcome.values[code]);
      // An engine's error says nothing more: its last act, even when it
      // fails, is to send its outcome.
      default:
    }
  });
  try {
    await spawn(start.$1, start.$2, start.$3);
    return await done.future;
  } on Object {
    return FrameOutcome.failed;
  } finally {
    port.close();
  }
}

/// Engines that share a long clip.
const _engines = 3;

/// One outcome for the engines together: stopped if one was, otherwise
/// done with any frame taken, otherwise what the first said.
FrameOutcome _together(List<FrameOutcome> outcomes, int got) {
  if (outcomes.contains(FrameOutcome.stopped)) return FrameOutcome.stopped;
  if (got > 0) return FrameOutcome.done;
  return outcomes.isEmpty ? FrameOutcome.failed : outcomes.first;
}
