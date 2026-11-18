import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/mt_media.dart';

import '../../di.dart';

/// How taking a clip's sound out ended.
enum AudioOutcome {
  /// The WAV is complete.
  done,

  /// The clip has no sound track: nothing to transcribe, not an error.
  noSound,

  /// It could not be read: the server or the file failed, or the read was
  /// cut short. Worth trying again later.
  failed,

  /// Stopped on request.
  stopped,
}

/// Writes [source]'s sound into [into] as 16 kHz mono WAV. [stop]'s
/// appearance ends it early. [expected], when known, catches a read cut
/// short.
typedef AudioExtractor = Future<AudioOutcome> Function({
  required String source,
  required Map<String, String> headers,
  required File into,
  required File stop,
  Duration? expected,
});

/// One run of the speech engine over one clip.
abstract interface class SpeechRun {
  Stream<int> get progress;
  Future<int> get exitCode;

  /// Holds the engine still while a clip plays, and lets it go on after.
  void freeze();
  void resume();
  void kill();
}

typedef SpeechRunStarter = Future<SpeechRun> Function(
  String program,
  WhisperJob job,
);

/// The Windows parts, overridden in main; null (tests without them)
/// transcribes nothing.
final audioExtractorProvider = Provider<AudioExtractor?>((ref) => null);
final speechRunStarterProvider = Provider<SpeechRunStarter?>((ref) => null);

/// `%LOCALAPPDATA%\MeTube Ember\speech`, overridden in main.
final speechFolderProvider = Provider<Directory?>((ref) => null);

/// Playback really under way: playing, and neither loading nor waiting
/// for data. The same test the captions use.
bool playerRunning(MTPlayerState s) =>
    s.playing &&
    s.phase != MediaPlaybackState.buffering &&
    s.phase != MediaPlaybackState.loading;

/// Whether a clip is playing, for "paused while a clip plays" on screen.
final speechPlaybackProvider = StreamProvider.autoDispose<bool>((ref) {
  final player = ref.watch(playerProvider);
  return player.states.map(playerRunning).distinct();
});
