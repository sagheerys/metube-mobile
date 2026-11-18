/// How one clip is handed to whisper.cpp's command-line program, and how
/// its progress is read back. Kept apart from the process itself so the
/// choices are tested without running a model.
class WhisperJob {
  const WhisperJob({
    required this.model,
    required this.voiceModel,
    required this.audio,
    required this.outputBase,
    this.threads = 8,
  });

  /// The speech model file (`ggml-*.bin`).
  final String model;

  /// The voice detector's file: only stretches with speech reach the
  /// model, so silence and music are not turned into made-up lines.
  final String voiceModel;

  /// 16 kHz mono WAV.
  final String audio;

  /// The JSON result is written to `<outputBase>.json`.
  final String outputBase;

  /// Measured on a 12-core laptop: 8 is about as fast as 12 and leaves the
  /// rest of the machine responsive.
  final int threads;

  String get outputPath => '$outputBase.json';

  List<String> get arguments => [
    '-m', model,
    '-f', audio,
    // The language is detected, since one library holds several.
    '-l', 'auto',
    '-t', '$threads',
    // Each stretch is decoded on its own rather than continuing from the
    // last one's text: a model that conditions on its own output repeats a
    // wrong line through a whole quiet passage.
    '-mc', '0',
    '--vad', '-vm', voiceModel,
    '-np', '-pp',
    '-oj', '-of', outputBase,
  ];

  /// The percentage in a line of whisper.cpp's progress output
  /// (`whisper_print_progress_callback: progress =  34%`), or null for any
  /// other line.
  static int? progressIn(String line) {
    final m = _progress.firstMatch(line);
    if (m == null) return null;
    return int.parse(m.group(1)!).clamp(0, 100);
  }

  static final _progress = RegExp(r'progress\s*=\s*(\d+)%');
}

/// How long transcription takes on this computer, as a multiple of the
/// clip's length, from the last few clips it did. Shown before the user
/// asks for a long clip, so the wait is known in advance.
class SpeechPace {
  SpeechPace([Iterable<double> recent = const []])
    : _recent = [...recent.where((r) => r > 0 && r.isFinite)];

  /// Five clips: enough to smooth one odd clip out, few enough to follow a
  /// change of model or of machine.
  static const window = 5;

  final List<double> _recent;

  List<double> get recent => List.unmodifiable(_recent);

  /// Null until a clip has been done: no guess is shown as a measurement.
  double? get ratio =>
      _recent.isEmpty ? null : _recent.reduce((a, b) => a + b) / _recent.length;

  /// A clip shorter than this says more about start-up than about speed.
  static const _shortest = Duration(seconds: 10);

  SpeechPace add({required Duration audio, required Duration took}) {
    if (audio < _shortest || took <= Duration.zero) return this;
    final next = [..._recent, took.inMilliseconds / audio.inMilliseconds];
    return SpeechPace(
      next.skip(next.length > window ? next.length - window : 0),
    );
  }

  /// The expected time for a clip of [length]; null before any measure.
  Duration? estimate(Duration length) => switch (ratio) {
    final r? => Duration(milliseconds: (length.inMilliseconds * r).round()),
    null => null,
  };
}
