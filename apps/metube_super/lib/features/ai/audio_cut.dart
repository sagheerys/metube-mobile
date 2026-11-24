import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A clip's sound, cut out of its file on this phone.
final class CutAudio {
  const CutAudio(this.path, this.bytes, {required this.compressed});

  final String path;
  final int bytes;

  /// Encoded again at a low bit rate: the copy as it was ran past the limit,
  /// or the sound was not AAC.
  final bool compressed;
}

/// The clip has no sound at all: nothing to hear, and nothing is sent.
final class NoSoundTrack implements Exception {
  const NoSoundTrack();
}

/// The sound of a video, alone, so a clip many times longer fits under the
/// provider's request limit and costs a third of the tokens.
abstract interface class AudioCutter {
  /// The sound of [input] into an M4A at [output]: copied as it is when it
  /// fits [maxBytes], else compressed. [onProgress] hears the share done
  /// while compressing. Throws [NoSoundTrack] when there is no sound, and
  /// [AudioCutFailed] when the phone cannot read it.
  Future<CutAudio> cut(
    String input, {
    required String output,
    required int maxBytes,
    void Function(double share)? onProgress,
  });

  Future<void> cancel();
}

final class AudioCutFailed implements Exception {
  const AudioCutFailed(this.reason);
  final String reason;

  @override
  String toString() => 'AudioCutFailed($reason)';
}

/// The platform's own codecs, over `mt/audio_cut`: Android only.
final class ChannelAudioCutter implements AudioCutter {
  ChannelAudioCutter([this._channel = const MethodChannel('mt/audio_cut')]);

  final MethodChannel _channel;

  /// The low bit rate a compressed sound gets. The provider hears every
  /// sound at 16 kbps, so this loses nothing it would hear, and an hour of
  /// it fits in 14 MB.
  static const bitRate = 32000;

  @override
  Future<CutAudio> cut(
    String input, {
    required String output,
    required int maxBytes,
    void Function(double share)? onProgress,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress' && call.arguments is num) {
        onProgress?.call((call.arguments as num).toDouble());
      }
    });
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('cut', {
        'input': input,
        'output': output,
        'maxBytes': maxBytes,
        'bitRate': bitRate,
      });
      final error = raw?['error'];
      if (error == 'no_audio') throw const NoSoundTrack();
      if (error != null || raw == null) {
        throw AudioCutFailed('${error ?? 'no answer'}');
      }
      return CutAudio(
        raw['path']! as String,
        (raw['bytes']! as num).toInt(),
        compressed: raw['compressed'] == true,
      );
    } on PlatformException catch (e) {
      throw AudioCutFailed(e.code);
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}

/// Null where the platform cannot cut, and the whole file is sent as it
/// was before.
final audioCutterProvider = Provider<AudioCutter?>(
  (ref) => Platform.isAndroid ? ChannelAudioCutter() : null,
);
