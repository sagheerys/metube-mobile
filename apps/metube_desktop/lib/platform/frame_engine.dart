part of 'frame_take.dart';

/// One engine. The first ([to] below zero) loads the clip, reads its
/// length and decides; any other takes the stretch from [from] to [to] it
/// was given, at keyframes. One given a [fixed] step takes its stretch at
/// that step, exactly, on its own.
void _take(
  (SendPort, String, String, String, String, int, double, double, double) job,
) {
  final (port, source, header, out, halt, spacing, from, to, fixed) = job;
  // Every way out sends an outcome, this one too: an engine that ends
  // without one leaves the clip waiting for good.
  final MPV mpv;
  final Pointer<mpv_handle> handle;
  try {
    mpv = MPV(DynamicLibrary.open('libmpv-2.dll'));
    handle = mpv.mpv_create();
  } on Object {
    port.send(FrameOutcome.failed.index);
    return;
  }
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
    final look = fixed > 0;
    // Sound alone has nothing on its screen, nor does an MP3's or Opus
    // file's embedded cover, which the engine shows as a picture.
    if ((first || look) &&
        (number('width') == null ||
            length <= 0 ||
            flag('current-tracks/video/albumart'))) {
      outcome = FrameOutcome.noPicture;
      return;
    }
    final kind = FrameSpacing.values[spacing];
    final step = kind.stepFor(Duration(milliseconds: (length * 1000).round()));
    final seconds = look ? fixed : step.inMilliseconds / 1000;
    final total = look
        ? ((to - from) / seconds).floor() + 1
        : (length / seconds).ceil();
    final rough =
        !look &&
        kind == FrameSpacing.assistant &&
        PrepareLimits.candidatesOnly(
          Duration(milliseconds: (length * 1000).round()),
        );
    var end = length;
    if (look) {
      // The stretch's last moment is one of its frames.
      end = to + 0.001;
      port.send(['total', total]);
    } else if (!first) {
      end = to;
    } else if (rough) {
      end = length / _engines;
      port.send(['split', length, total]);
    } else {
      port.send(['total', total]);
    }
    // Every engine keeps to the same grid, so the stretches meet without a
    // gap or a moment taken twice.
    var at = look
        ? from
        : first
        ? 0.0
        : (from / seconds).ceil() * seconds;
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
