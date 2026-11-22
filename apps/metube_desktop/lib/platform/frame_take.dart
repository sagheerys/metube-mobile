import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:media_kit/ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart';

import 'package:mt_ai/mt_ai.dart' show PrepareLimits;

import '../data/screen/screen_engine.dart';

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
}) async {
  final header = [
    for (final MapEntry(:key, :value) in headers.entries)
      if (!value.contains(',') && !key.contains(',')) '$key: $value',
  ].join(',');
  await into.create(recursive: true);
  final port = ReceivePort();
  final done = Completer<FrameOutcome>();
  final outcomes = <FrameOutcome>[];
  var running = 1, got = 0, total = 1;
  Future<void> spawn(double from, double to) => Isolate.spawn(_take, (
    port.sendPort,
    source,
    header,
    into.path,
    stop.path,
    spacing.index,
    from,
    to,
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
    await spawn(0, -1);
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

/// One engine. The first ([to] below zero) loads the clip, reads its
/// length and decides; any other takes the stretch from [from] to [to] it
/// was given, at keyframes.
void _take(
  (SendPort, String, String, String, String, int, double, double) job,
) {
  final (port, source, header, out, halt, spacing, from, to) = job;
  final mpv = MPV(DynamicLibrary.open('libmpv-2.dll'));
  final handle = mpv.mpv_create();
  if (handle == nullptr) {
    port.send(FrameOutcome.failed.index);
    return;
  }
  final kept = <Pointer>[];
  Pointer<Int8> text(String s) {
    final p = s.toNativeUtf8(allocator: calloc).cast<Int8>();
    kept.add(p);
    return p;
  }

  int command(List<String> args) {
    final list = calloc<Pointer<Int8>>(args.length + 1);
    kept.add(list);
    for (final (i, a) in args.indexed) {
      list[i] = text(a);
    }
    list[args.length] = nullptr;
    return mpv.mpv_command(handle, list);
  }

  double? number(String name) {
    final raw = mpv.mpv_get_property_string(handle, text(name));
    if (raw == nullptr) return null;
    final value = double.tryParse(raw.cast<Utf8>().toDartString());
    mpv.mpv_free(raw.cast());
    return value;
  }

  bool flag(String name) {
    final raw = mpv.mpv_get_property_string(handle, text(name));
    if (raw == nullptr) return false;
    final value = raw.cast<Utf8>().toDartString();
    mpv.mpv_free(raw.cast());
    return value == 'yes';
  }

  /// Waits for the engine to settle after a load or a seek.
  bool settled() {
    final clock = Stopwatch()..start();
    while (clock.elapsed < const Duration(seconds: 30)) {
      final id = mpv.mpv_wait_event(handle, 1).ref.event_id;
      if (id == mpv_event_id.MPV_EVENT_PLAYBACK_RESTART) return true;
      if (id == mpv_event_id.MPV_EVENT_END_FILE ||
          id == mpv_event_id.MPV_EVENT_SHUTDOWN) {
        return false;
      }
      if (File(halt).existsSync()) return false;
    }
    return false;
  }

  var outcome = FrameOutcome.failed;
  try {
    const options = {
      'config': 'no',
      'load-scripts': 'no',
      'terminal': 'no',
      'msg-level': 'all=no',
      'input-default-bindings': 'no',
      'input-vo-keyboard': 'no',
      'idle': 'yes',
      'pause': 'yes',
      'audio': 'no',
      'sid': 'no',
      'sub-auto': 'no',
      'audio-file-auto': 'no',
      'cover-art-auto': 'no',
      'vo': 'null',
      'hwdec': 'no',
      'screenshot-format': 'jpg',
      'screenshot-jpeg-quality': '90',
      'network-timeout': '30',
    };
    for (final MapEntry(:key, :value) in options.entries) {
      mpv.mpv_set_option_string(handle, text(key), text(value));
    }
    if (header.isNotEmpty) {
      mpv.mpv_set_option_string(
        handle,
        text('http-header-fields'),
        text(header),
      );
    }
    if (mpv.mpv_initialize(handle) < 0) return;
    command(['loadfile', source]);
    if (!settled()) {
      outcome = File(halt).existsSync()
          ? FrameOutcome.stopped
          : FrameOutcome.failed;
      return;
    }
    final length = number('duration') ?? 0;
    final first = to < 0;
    // Sound alone has nothing on its screen, nor does an MP3's or Opus
    // file's embedded cover, which the engine shows as a picture.
    if (first &&
        (number('width') == null ||
            length <= 0 ||
            flag('current-tracks/video/albumart'))) {
      outcome = FrameOutcome.noPicture;
      return;
    }
    final kind = FrameSpacing.values[spacing];
    final step = kind.stepFor(Duration(milliseconds: (length * 1000).round()));
    final seconds = step.inMilliseconds / 1000;
    final total = (length / seconds).ceil();
    final rough =
        kind == FrameSpacing.assistant &&
        PrepareLimits.candidatesOnly(
          Duration(milliseconds: (length * 1000).round()),
        );
    var end = length;
    if (!first) {
      end = to;
    } else if (rough) {
      end = length / _engines;
      port.send(['split', length, total]);
    } else {
      port.send(['total', total]);
    }
    // Every engine keeps to the same grid, so the stretches meet without a
    // gap or a moment taken twice.
    var at = first ? 0.0 : (from / seconds).ceil() * seconds;
    var got = 0;
    var last = -1.0;
    while (at < end) {
      if (File(halt).existsSync()) {
        outcome = FrameOutcome.stopped;
        return;
      }
      command([
        'seek',
        at.toStringAsFixed(3),
        rough ? 'absolute+keyframes' : 'absolute+exact',
      ]);
      if (!settled()) break;
      final pos = number('time-pos') ?? at;
      at += seconds;
      // Two moments can share a keyframe; it is one frame.
      if (pos <= last + 0.01) continue;
      last = pos;
      final name = (pos * 1000).round().toString().padLeft(9, '0');
      command([
        'screenshot-to-file',
        '$out${Platform.pathSeparator}$name.jpg',
        'video',
      ]);
      got++;
      port.send(['frame']);
    }
    outcome = got > 0 ? FrameOutcome.done : FrameOutcome.failed;
  } finally {
    mpv.mpv_terminate_destroy(handle);
    for (final p in kept) {
      calloc.free(p);
    }
    port.send(outcome.index);
  }
}
