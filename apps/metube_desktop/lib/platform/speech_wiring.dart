import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';

import '../data/speech/speech_engine.dart';
import '../data/speech/speech_queue.dart';
import '../data/speech/speech_settings.dart';
import '../data/speech/speech_task.dart';
import 'audio_extract.dart';
import 'whisper_process.dart';

/// Transcription's Windows parts: its folder in the machine's own data
/// folder (`%LOCALAPPDATA%\MeTube Ember\speech`), the sound read by the
/// player's engine, the speech engine as its own process, and the choices
/// and queue as the last session left them.
Future<List<Override>> speechOverrides(
  KeyValueStore store,
  Directory local,
) async => [
  speechFolderProvider.overrideWithValue(
    Directory('${local.path}${Platform.pathSeparator}speech'),
  ),
  audioExtractorProvider.overrideWithValue(extractSpeechAudio),
  speechRunStarterProvider.overrideWithValue(WhisperProcess.start),
  initialSpeechSettingsProvider.overrideWithValue(
    await SpeechSettings.read(store),
  ),
  initialSpeechQueueProvider.overrideWithValue(
    await SpeechQueueState.read(store),
  ),
];
