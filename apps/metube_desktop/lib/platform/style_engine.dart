import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:media_kit/ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart';
import 'package:mt_ai/mt_ai.dart';

import '../data/link/style_run.dart' show StyleScan;

/// Reads a 16 by 16 grey fingerprint of every frame of [source] with **the
/// libmpv the player already ships**: its own `fingerprint` filter, read
/// from the engine's log while the clip decodes as fast as it can, with
/// nothing shown and nothing written to disk.
///
/// Measured 2026-11-27: an 88-second reel in 2.2 s, a 9.6-minute 1080p
/// WebM in 49 s. The shipped engine has no ffmpeg filters at all (`scale`,
/// `fps` and `select` are missing), so shrinking frames any other way
/// means writing each at full size: 68 s for the same reel.
///
/// Null when the clip could not be read, has no picture, or [stop]
/// appeared. [onProgress] hears the share read, 0 to 100.
Future<StyleScan?> scanStyle({
  required String source,
  required Map<String, String> headers,
  required File stop,
  void Function(int percent)? onProgress,
}) async {
  final events = ReceivePort();
  final done = Completer<StyleScan?>();
  events.listen((m) {
    if (m is int) {
      onProgress?.call(m);
    } else if (!done.isCompleted) {
      done.complete(m as StyleScan?);
    }
  });
  try {
    await Isolate.spawn(_scan, (
      events.sendPort,
      source,
      headerOf(headers),
      stop.path,
    ));
    return await done.future;
  } on Object {
    return null;
  } finally {
    events.close();
  }
}

/// Takes one frame at each of [moments] (milliseconds) into [into], each
/// named by its millisecond. Returns how many were written.
Future<int> takeMoments({
  required String source,
  required Map<String, String> headers,
  required List<int> moments,
  required Directory into,
  required File stop,
}) async {
  await into.create(recursive: true);
  final header = headerOf(headers), out = into.path, halt = stop.path;
  try {
    return await Isolate.run(
      () => _moments(source, header, moments, out, halt),
    );
  } on Object {
    return 0;
  }
}

/// The server's credentials as the engine takes them: a value with a comma
/// would be cut in two and sent half-formed, so it is left out.
String headerOf(Map<String, String> headers) => [
  for (final MapEntry(:key, :value) in headers.entries)
    if (!value.contains(',') && !key.contains(',')) '$key: $value',
].join(',');

final _line = RegExp(r'^([\d.]+): ([0-9a-f]{512})');

const _common = {
  'config': 'no',
  'load-scripts': 'no',
  'terminal': 'no',
  'input-default-bindings': 'no',
  'input-vo-keyboard': 'no',
  'idle': 'yes',
  'audio': 'no',
  'sid': 'no',
  'sub-auto': 'no',
  'audio-file-auto': 'no',
  'cover-art-auto': 'no',
  'vo': 'null',
  'hwdec': 'no',
  'network-timeout': '30',
};

void _scan((SendPort, String, String, String) job) {
  final (port, source, header, halt) = job;
  final engine = _Engine.open(header);
  if (engine == null) return port.send(null);
  StyleScan? result;
  try {
    final e = engine;
    e.set({
      ..._common,
      'untimed': 'yes',
      'msg-level': 'all=no,fingerprint=info',
      'vf': 'fingerprint=type=gray-hex-16x16:print=yes',
    });
    if (!e.start()) return;
    e.mpv.mpv_request_log_messages(e.handle, e.text('info'));
    e.command(['loadfile', source]);
    final prints = <StyleFingerprint>[];
    var next = 0, lengthMs = 0, shown = -1, lost = 0;
    final stop = File(halt);
    final clock = Stopwatch()..start();
    var looked = 0;
    while (true) {
      final event = e.mpv.mpv_wait_event(e.handle, 0.2).ref;
      final id = event.event_id;
      if (id == mpv_event_id.MPV_EVENT_LOG_MESSAGE) {
        final log = event.data.cast<mpv_event_log_message>().ref;
        if (log.prefix.cast<Utf8>().toDartString() == 'overflow') lost++;
        final m = _line.firstMatch(log.text.cast<Utf8>().toDartString());
        if (m == null) continue;
        final ms = (double.parse(m.group(1)!) * 1000).round();
        // One a tenth of a second is all the comparison reads; the rest
        // would only be held.
        if (ms < next) continue;
        next = ms + 100;
        prints.add((ms: ms, grey: _bytes(m.group(2)!)));
        if (lengthMs > 0) {
          final p = (ms * 100 ~/ lengthMs).clamp(0, 99);
          if (p != shown) port.send(shown = p);
        }
      } else if (id == mpv_event_id.MPV_EVENT_FILE_LOADED) {
        lengthMs = ((e.number('duration') ?? 0) * 1000).round();
        if (e.number('width') == null ||
            e.flag('current-tracks/video/albumart')) {
          return;
        }
      } else if (id == mpv_event_id.MPV_EVENT_END_FILE ||
          id == mpv_event_id.MPV_EVENT_SHUTDOWN) {
        break;
      }
      if (clock.elapsedMilliseconds - looked >= 250) {
        looked = clock.elapsedMilliseconds;
        if (stop.existsSync()) return;
      }
    }
    if (prints.isNotEmpty && lengthMs > 0) {
      result = (lengthMs: lengthMs, prints: prints, lost: lost);
    }
  } finally {
    engine.close();
    port.send(result);
  }
}

int _moments(
  String source,
  String header,
  List<int> moments,
  String out,
  String halt,
) {
  final engine = _Engine.open(header);
  if (engine == null) return 0;
  var got = 0;
  try {
    final e = engine;
    e.set({..._common, 'msg-level': 'all=no', 'pause': 'yes'});
    if (!e.start()) return 0;
    e.command(['loadfile', source]);
    if (!e.settled(halt)) return 0;
    for (final ms in moments) {
      if (File(halt).existsSync()) break;
      e.command(['seek', (ms / 1000).toStringAsFixed(3), 'absolute+exact']);
      if (!e.settled(halt)) break;
      final name = '$ms'.padLeft(9, '0');
      if (e.command([
            'screenshot-to-file',
            '$out${Platform.pathSeparator}$name.jpg',
            'video',
          ]) >=
          0) {
        got++;
      }
    }
  } finally {
    engine.close();
  }
  return got;
}

Uint8List _bytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

/// One bare engine on its own isolate, with no window and no sound.
class _Engine {
  _Engine(this.mpv, this.handle, this.header);

  final MPV mpv;
  final Pointer<mpv_handle> handle;
  final String header;
  final _kept = <Pointer>[];

  static _Engine? open(String header) {
    try {
      final mpv = MPV(DynamicLibrary.open('libmpv-2.dll'));
      final handle = mpv.mpv_create();
      return handle == nullptr ? null : _Engine(mpv, handle, header);
    } on Object {
      return null;
    }
  }

  Pointer<Int8> text(String s) {
    final p = s.toNativeUtf8(allocator: calloc).cast<Int8>();
    _kept.add(p);
    return p;
  }

  void set(Map<String, String> options) {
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
  }

  bool start() => mpv.mpv_initialize(handle) >= 0;

  int command(List<String> args) {
    final list = calloc<Pointer<Int8>>(args.length + 1);
    _kept.add(list);
    for (final (i, a) in args.indexed) {
      list[i] = text(a);
    }
    list[args.length] = nullptr;
    return mpv.mpv_command(handle, list);
  }

  String? _property(String name) {
    final raw = mpv.mpv_get_property_string(handle, text(name));
    if (raw == nullptr) return null;
    final value = raw.cast<Utf8>().toDartString();
    mpv.mpv_free(raw.cast());
    return value;
  }

  double? number(String name) => double.tryParse(_property(name) ?? '');

  bool flag(String name) => _property(name) == 'yes';

  /// Waits for the engine to settle after a load or a seek.
  bool settled(String halt) {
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

  void close() {
    mpv.mpv_terminate_destroy(handle);
    for (final p in _kept) {
      calloc.free(p);
    }
  }
}
