/// What Ember measured of a clip's style, for an assistant that writes
/// video in the same manner: where the scene changes, a few bursts of
/// frames around the clearest of them, how fast it is spoken, its main
/// colours and how much of it is silent.
///
/// **Only what was measured to hold is here.** Music and its beat were
/// left out: on the reels measured (2026-11-27) no beat stood out of the
/// sound, so a number for it would have been a guess.
class StyleCard {
  const StyleCard({
    required this.lengthMs,
    required this.changes,
    required this.bursts,
    this.words,
    this.screen,
    this.colours = const [],
    this.silencePercent,
    this.speechPercent,
  });

  final int lengthMs;

  /// Each change of scene, in milliseconds, in order. Small jumps within
  /// one shot are not among them: measured, the detector finds a change of
  /// setting, not a step closer in the same one.
  final List<int> changes;

  /// Each burst's frames, in milliseconds: one picture of
  /// [StyleLimits.framesPerBurst] frames from about one second.
  final List<List<int>> bursts;

  final StyleWords? words;
  final StyleScreen? screen;
  final List<StyleColour> colours;

  /// Share of the clip under the silence line, 0 to 100.
  final int? silencePercent;

  /// Share of the clip the transcript says someone speaks, 0 to 100.
  final int? speechPercent;

  /// The scenes' lengths in milliseconds, from the changes.
  List<int> get sceneLengths {
    final edges = [0, ...changes.where((c) => c > 0 && c < lengthMs), lengthMs];
    return [
      for (var i = 1; i < edges.length; i++)
        if (edges[i] > edges[i - 1]) edges[i] - edges[i - 1],
    ];
  }

  static const schema = 1;

  Map<String, Object> toJson() => {
    'schema': schema,
    'lengthMs': lengthMs,
    'changes': changes,
    'bursts': bursts,
    if (words case final w?) 'words': w.toJson(),
    if (screen case final s?) 'screen': s.toJson(),
    if (colours.isNotEmpty) 'colours': [for (final c in colours) c.toJson()],
    'silence': ?silencePercent,
    'speech': ?speechPercent,
  };

  /// Null for anything Ember did not write.
  static StyleCard? fromJson(Object? raw) {
    if (raw is! Map || raw['schema'] != schema) return null;
    final length = raw['lengthMs'];
    if (length is! int || length <= 0) return null;
    return StyleCard(
      lengthMs: length,
      changes: _numbers(raw['changes'], StyleLimits.maxChanges),
      bursts: [
        if (raw['bursts'] case final List list)
          for (final b in list.take(StyleLimits.bursts))
            _numbers(b, StyleLimits.framesPerBurst),
      ],
      words: StyleWords.fromJson(raw['words']),
      screen: StyleScreen.fromJson(raw['screen']),
      colours: [
        if (raw['colours'] case final List list)
          for (final c in list.take(StyleLimits.colours))
            ?StyleColour.fromJson(c),
      ],
      silencePercent: _percent(raw['silence']),
      speechPercent: _percent(raw['speech']),
    );
  }
}

/// How the clip is spoken, from its transcript.
class StyleWords {
  const StyleWords({required this.perSecond, required this.perWord});

  /// Words a second while someone speaks, to one decimal.
  final double perSecond;

  /// Whether the transcript times each word, so captions can follow the
  /// speech word by word; otherwise only each line is timed.
  final bool perWord;

  Map<String, Object> toJson() => {'perSecond': perSecond, 'perWord': perWord};

  static StyleWords? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final rate = raw['perSecond'], each = raw['perWord'];
    if (rate is! num || rate < 0 || rate > 20 || each is! bool) return null;
    return StyleWords(perSecond: rate.toDouble(), perWord: each);
  }
}

/// How much of the clip carries writing, from what Ember read on screen.
class StyleScreen {
  const StyleScreen({required this.withText, required this.of});

  /// Frames with writing on them, of [of] read.
  final int withText;
  final int of;

  Map<String, Object> toJson() => {'withText': withText, 'of': of};

  static StyleScreen? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final w = raw['withText'], o = raw['of'];
    if (w is! int || o is! int || o <= 0 || w < 0 || w > o) return null;
    return StyleScreen(withText: w, of: o);
  }
}

/// One of the clip's main colours and its share of the frames.
class StyleColour {
  const StyleColour({required this.rgb, required this.percent});

  /// 0xRRGGBB.
  final int rgb;
  final int percent;

  String get hex => '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

  Map<String, Object> toJson() => {'rgb': hex, 'percent': percent};

  static StyleColour? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final hex = raw['rgb'], share = _percent(raw['percent']);
    if (hex is! String || share == null) return null;
    final match = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(hex);
    if (match == null) return null;
    return StyleColour(
      rgb: int.parse(match.group(1)!, radix: 16),
      percent: share,
    );
  }
}

/// The fixed limits of a style study.
abstract final class StyleLimits {
  /// Bursts in one card: the first second and the clearest changes.
  static const bursts = 6;

  /// Frames in one burst, spread over [burstSpan].
  static const framesPerBurst = 6;

  static const burstSpan = Duration(seconds: 1);

  /// Fingerprints compared each second.
  static const samplesPerSecond = 10;

  static const colours = 5;

  /// More changes than this is not a clip Ember measured.
  static const maxChanges = 2000;

  /// Past this size a card is not one Ember wrote.
  static const maxCardBytes = 64 * 1024;
}

List<int> _numbers(Object? v, int most) => [
  if (v is List)
    for (final n in v.take(most))
      if (n is int && n >= 0) n,
];

int? _percent(Object? v) => v is int && v >= 0 && v <= 100 ? v : null;
