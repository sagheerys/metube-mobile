import 'dart:async';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'speech_catalog.dart';
import 'speech_engine.dart';
import 'speech_files.dart';
import 'speech_task.dart';

/// How one clip's transcription ended.
sealed class SpeechResult {
  const SpeechResult();
}

class SpeechHeard extends SpeechResult {
  const SpeechHeard(this.transcript, {required this.audio, required this.took});

  final Transcript transcript;

  /// The sound's length and the engine's time on it, the time it spent
  /// frozen left out: together, this computer's pace.
  final Duration audio;
  final Duration took;
}

/// The clip has no speech: no sound track, or nothing the voice detector
/// and the cleaning kept.
class SpeechSilent extends SpeechResult {
  const SpeechSilent();
}

class SpeechFailed extends SpeechResult {
  const SpeechFailed(this.failure);

  final SpeechFailure failure;
}

class SpeechStopped extends SpeechResult {
  const SpeechStopped();
}

/// Where one clip's sound is read: a copy on this computer, or the
/// server's file with the server's own headers.
typedef SpeechSource = ({String url, Map<String, String> headers});

/// Transcribes one clip: its sound into a WAV in the work folder, the
/// engine over it, the result read and cleaned. The WAV and the engine's
/// output are deleted whatever the end.
class SpeechClip {
  SpeechClip({
    required this.files,
    required this.extract,
    required this.start,
    required this.model,
    required this.canonicalUrl,
    required this.source,
    this.expected,
    this.pace,
    this.now = DateTime.now,
  });

  final SpeechFiles files;
  final AudioExtractor extract;
  final SpeechRunStarter start;
  final SpeechModel model;
  final String canonicalUrl;
  final SpeechSource source;
  final Duration? expected;

  /// This computer's measured pace for [model], if any.
  final double? pace;
  final DateTime Function() now;

  /// How often the progress moves between the engine's own reports.
  static const _tick = Duration(seconds: 1);

  final _stopped = Completer<void>();
  SpeechRun? _run;
  final _held = Stopwatch();
  bool _holding = false;
  bool _reading = false;

  /// Asks the run to end; it ends with [SpeechStopped].
  void stop() {
    if (!_stopped.isCompleted) _stopped.complete();
    _run?.kill();
  }

  /// Freezes the engine while a clip plays, and lets it go on after.
  void hold(bool held) {
    if (held == _holding) return;
    _holding = held;
    if (held) {
      _held.start();
      _run?.freeze();
    } else {
      _held.stop();
      _run?.resume();
    }
  }

  /// [onProgress] gets the percent and the time left about once a
  /// second while the engine works, and nothing while it is frozen.
  Future<SpeechResult> run({
    void Function(int percent, Duration left)? onProgress,
  }) async {
    final work = Directory('${files.root.path}\\work');
    await work.create(recursive: true);
    final base =
        '${work.path}\\'
        '${TranscriptStore.nameFor(canonicalUrl, 'speech').split('.').first}';
    final wav = File('$base.wav'), halt = File('$base.stop');
    final output = File('$base.json');
    try {
      for (final f in [wav, halt, output]) {
        if (f.existsSync()) await f.delete();
      }
      if (!await files.engineIntact()) {
        return const SpeechFailed(SpeechFailure.engine);
      }
      if (!files.modelPresent(model)) {
        return const SpeechFailed(SpeechFailure.model);
      }
      // Only while the sound is being read, which is all the stop file
      // reaches; a folder deleted meanwhile is no error.
      _reading = true;
      final stopWatch = _stopped.future.then((_) async {
        if (!_reading) return;
        try {
          if (!halt.existsSync()) await halt.create();
        } on FileSystemException {
          // Nothing left to stop.
        }
      });
      final sound = await extract(
        source: source.url,
        headers: source.headers,
        into: wav,
        stop: halt,
        expected: expected,
      );
      _reading = false;
      unawaited(stopWatch);
      if (_stopped.isCompleted) return const SpeechStopped();
      switch (sound) {
        case AudioOutcome.stopped:
          return const SpeechStopped();
        case AudioOutcome.noSound:
          return const SpeechSilent();
        case AudioOutcome.failed:
          return const SpeechFailed(SpeechFailure.audio);
        case AudioOutcome.done:
          break;
      }
      final length = _wavLength(wav);
      final job = WhisperJob(
        model: files.model(model).path,
        voiceModel: files.voice.path,
        audio: wav.path,
        outputBase: base,
      );
      final clock = Stopwatch()..start();
      // Only the time the engine spent frozen comes off its time, not a
      // hold that began while the sound was being read.
      _held.reset();
      final run = _run = await start(files.program, job);
      if (_stopped.isCompleted) run.kill();
      if (_holding) run.freeze();
      final estimate = SpeechEstimate(length * (pace ?? model.typicalPace));
      Duration worked() => clock.elapsed - _held.elapsed;
      void show() {
        final (:percent, :left) = estimate.at(worked());
        onProgress?.call(percent, left);
      }

      final progress = run.progress.listen((p) {
        estimate.reported(p, worked());
        show();
      });
      final ticks = Timer.periodic(_tick, (_) {
        if (!_holding) show();
      });
      final code = await run.exitCode;
      ticks.cancel();
      await progress.cancel();
      clock.stop();
      if (_stopped.isCompleted) return const SpeechStopped();
      if (code != 0 || !output.existsSync()) {
        return const SpeechFailed(SpeechFailure.crashed);
      }
      final heard = HeardSpeech.parse(await output.readAsString());
      if (heard == null) return const SpeechFailed(SpeechFailure.crashed);
      if (heard.isSilent) return const SpeechSilent();
      return SpeechHeard(
        Transcript(
          canonicalUrl: canonicalUrl,
          language: heard.language,
          source: Transcript.speech,
          fetchedAt: now().toUtc(),
          segments: heard.segments,
          // Current, so no reader tries to read it again from a subtitle
          // file it never came from.
          reader: SubtitleParser.version,
          model: model.id,
        ),
        audio: length,
        took: clock.elapsed - _held.elapsed,
      );
    } finally {
      for (final f in [wav, halt, output]) {
        try {
          if (f.existsSync()) await f.delete();
        } on FileSystemException {
          // Left for the next run, which clears the work folder's names.
        }
      }
    }
  }

  /// From the WAV's size: 16 kHz, 16-bit, one channel, 44-byte header.
  static Duration _wavLength(File wav) => Duration(
    microseconds: (wav.lengthSync() - 44).clamp(0, 1 << 62) * 1000000 ~/ 32000,
  );
}
