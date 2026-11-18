import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:media_kit/ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart';

import '../data/speech/speech_engine.dart';

/// The sound of a clip as the speech model wants it: 16 kHz mono 16-bit
/// WAV, written by **the libmpv the player already ships**, through its
/// PCM sound output. Nothing is added to the installer for it.
///
/// Measured 2026-11-18 against ffmpeg's output: the same sample count and a
/// waveform match of 0.995; a 43-second reel in under a tenth of a second,
/// a ten-minute WebM in under two. The engine's own encoder is not used:
/// this build has no muxers, so it cannot write a file that way.
///
/// [source] is a local path or the server's file, [headers] the server's
/// own credentials as the player streams with them. [expected], when the
/// library knows the clip's length, catches a stream cut short: the engine
/// reports a dropped connection as the end of the file.
///
/// [stop] is a file whose appearance ends the read: the engine waits on
/// its own thread, which no message can reach.
Future<AudioOutcome> extractSpeechAudio({
  required String source,
  required Map<String, String> headers,
  required File into,
  required File stop,
  Duration? expected,
}) async {
  final header = [
    for (final MapEntry(:key, :value) in headers.entries)
      // The option is a comma-separated list; a value with a comma in it
      // would be cut in two and sent half-formed.
      if (!value.contains(',') && !key.contains(',')) '$key: $value',
  ].join(',');
  final out = into.path, halt = stop.path;
  try {
    if (into.existsSync()) await into.delete();
    final reason = await Isolate.run(() => _extract(source, header, out, halt));
    if (reason == _stopped) return AudioOutcome.stopped;
    if (reason == _silent) return AudioOutcome.noSound;
    if (reason != mpv_end_file_reason.MPV_END_FILE_REASON_EOF) {
      return AudioOutcome.failed;
    }
    final length = wavLength(into);
    if (length == null) return AudioOutcome.failed;
    if (length == Duration.zero) return AudioOutcome.noSound;
    if (expected != null && length < expected * 0.9) return AudioOutcome.failed;
    return AudioOutcome.done;
  } on Object {
    return AudioOutcome.failed;
  }
}

/// The length of a WAV this module wrote, from its size; null for a file
/// that is missing or shorter than its header.
Duration? wavLength(File wav) {
  if (!wav.existsSync()) return null;
  final size = wav.lengthSync();
  if (size < _wavHeader) return null;
  return Duration(
    microseconds: (size - _wavHeader) * 1000000 ~/ (_sampleRate * 2),
  );
}

const _sampleRate = 16000;
const _wavHeader = 44;

/// The reason code returned when [stop] ended the read.
const _stopped = -1;

/// The reason code returned for a clip with no sound track. The engine
/// ends such a file as an error with "nothing to play" (measured on a video
/// stripped of its sound), unlike a missing file, which fails to load.
const _silent = -2;

int _extract(String source, String header, String out, String halt) {
  final mpv = MPV(DynamicLibrary.open('libmpv-2.dll'));
  final handle = mpv.mpv_create();
  if (handle == nullptr) return mpv_end_file_reason.MPV_END_FILE_REASON_ERROR;
  final kept = <Pointer>[];
  Pointer<Int8> text(String s) {
    final p = s.toNativeUtf8(allocator: calloc).cast<Int8>();
    kept.add(p);
    return p;
  }

  try {
    const options = {
      'config': 'no',
      'load-scripts': 'no',
      'terminal': 'no',
      'msg-level': 'all=no',
      'input-default-bindings': 'no',
      'input-vo-keyboard': 'no',
      // Idle, so the engine waits for the file instead of ending before it
      // is loaded.
      'idle': 'yes',
      'vid': 'no',
      'sid': 'no',
      'sub-auto': 'no',
      'audio-file-auto': 'no',
      'cover-art-auto': 'no',
      'audio-display': 'no',
      // The PCM output writes as fast as the sound is decoded, not in
      // real time.
      'ao': 'pcm',
      'ao-pcm-waveheader': 'yes',
      'af': 'format=srate=16000:channels=mono:format=s16',
      'network-timeout': '30',
    };
    for (final MapEntry(:key, :value) in options.entries) {
      mpv.mpv_set_option_string(handle, text(key), text(value));
    }
    mpv.mpv_set_option_string(handle, text('ao-pcm-file'), text(out));
    if (header.isNotEmpty) {
      mpv.mpv_set_option_string(
        handle,
        text('http-header-fields'),
        text(header),
      );
    }
    if (mpv.mpv_initialize(handle) < 0) {
      return mpv_end_file_reason.MPV_END_FILE_REASON_ERROR;
    }
    final args = calloc<Pointer<Int8>>(3);
    kept.add(args);
    args[0] = text('loadfile');
    args[1] = text(source);
    args[2] = nullptr;
    if (mpv.mpv_command(handle, args) < 0) {
      return mpv_end_file_reason.MPV_END_FILE_REASON_ERROR;
    }
    final stop = File(halt);
    while (true) {
      final event = mpv.mpv_wait_event(handle, 1).ref;
      if (event.event_id == mpv_event_id.MPV_EVENT_END_FILE) {
        final end = event.data.cast<mpv_event_end_file>().ref;
        if (end.reason == mpv_end_file_reason.MPV_END_FILE_REASON_ERROR &&
            end.error == mpv_error.MPV_ERROR_NOTHING_TO_PLAY) {
          return _silent;
        }
        return end.reason;
      }
      if (event.event_id == mpv_event_id.MPV_EVENT_SHUTDOWN) {
        return mpv_end_file_reason.MPV_END_FILE_REASON_ERROR;
      }
      if (stop.existsSync()) return _stopped;
    }
  } finally {
    mpv.mpv_terminate_destroy(handle);
    for (final p in kept) {
      calloc.free(p);
    }
  }
}
