import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The clip has no sound track: nothing to hear, not a failure.
class PhoneNoSound implements Exception {
  const PhoneNoSound();
}

/// Why hearing on the phone stopped: `cancelled`, `engine` (the library
/// would not load), `model` (its file would not open), `audio`, `busy`,
/// or the platform's own message.
class PhoneSpeechFailed implements Exception {
  const PhoneSpeechFailed(this.reason);

  final String reason;

  @override
  String toString() => 'PhoneSpeechFailed($reason)';
}

/// Which part of the work [PhoneSpeechEngine.hear] reports: the sound
/// being read, then the model over it.
enum PhoneSpeechStage { read, hear }

/// The speech model run on the phone itself.
abstract interface class PhoneSpeechEngine {
  /// Whether this phone runs the engine at all: a 64-bit ARM processor.
  Future<bool> supported();

  /// What the model heard in [input]'s sound, as whisper.cpp's JSON,
  /// with the sound's length. [pcm] is a scratch file, deleted after.
  /// Throws [PhoneNoSound] or [PhoneSpeechFailed].
  Future<({String json, Duration length})> hear(
    String input, {
    required String pcm,
    required String model,
    required String voice,
    String language = 'en',
    void Function(PhoneSpeechStage stage, double share)? onProgress,
  });

  Future<void> cancel();
}

/// Android's engine, on the `mt/speech` channel.
class ChannelPhoneSpeech implements PhoneSpeechEngine {
  ChannelPhoneSpeech() {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'progress') return;
      final args = call.arguments as Map;
      final stage = args['stage'] == 'read'
          ? PhoneSpeechStage.read
          : PhoneSpeechStage.hear;
      _progress?.call(stage, (args['share'] as num).toDouble());
    });
  }

  static const _channel = MethodChannel('mt/speech');
  void Function(PhoneSpeechStage, double)? _progress;
  bool? _supported;

  @override
  Future<bool> supported() async =>
      _supported ??= await _channel.invokeMethod<bool>('supported') ?? false;

  @override
  Future<({String json, Duration length})> hear(
    String input, {
    required String pcm,
    required String model,
    required String voice,
    String language = 'en',
    void Function(PhoneSpeechStage stage, double share)? onProgress,
  }) async {
    _progress = onProgress;
    try {
      final answer = await _channel.invokeMapMethod<String, Object?>('hear', {
        'input': input,
        'pcm': pcm,
        'model': model,
        'vad': voice,
        'language': language,
      });
      return switch (answer) {
        {'json': final String json, 'seconds': final num s} => (
          json: json,
          length: Duration(milliseconds: (s * 1000).round()),
        ),
        {'error': 'no_audio'} => throw const PhoneNoSound(),
        {'error': final Object why} => throw PhoneSpeechFailed('$why'),
        _ => throw const PhoneSpeechFailed('no answer'),
      };
    } finally {
      _progress = null;
    }
  }

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}

/// Null off Android, where the engine is not built.
final phoneSpeechEngineProvider = Provider<PhoneSpeechEngine?>(
  (ref) => Platform.isAndroid ? ChannelPhoneSpeech() : null,
);

/// Whether this phone can hear clips itself; false off Android.
final phoneSpeechSupportedProvider = FutureProvider<bool>((ref) async {
  final engine = ref.watch(phoneSpeechEngineProvider);
  return engine != null && await engine.supported();
});
