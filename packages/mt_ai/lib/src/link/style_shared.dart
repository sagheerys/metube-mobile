import 'dart:math' as math;

import 'style_card.dart';

/// One clip's style card as the numbers clips are compared by.
class StyleNumbers {
  const StyleNumbers({
    required this.lengthMs,
    required this.scenes,
    required this.averageSceneMs,
    this.firstChangeMs,
    this.wordsPerSecond,
    this.perWord,
    this.screenPerMinute,
    this.speechPercent,
    this.silencePercent,
    this.colours = const [],
  });

  factory StyleNumbers.of(StyleCard card) {
    final scenes = card.sceneLengths;
    return StyleNumbers(
      lengthMs: card.lengthMs,
      scenes: scenes.length,
      averageSceneMs: scenes.isEmpty
          ? card.lengthMs
          : scenes.reduce((a, b) => a + b) ~/ scenes.length,
      firstChangeMs: card.changes.isEmpty ? null : card.changes.first,
      wordsPerSecond: card.words?.perSecond,
      perWord: card.words?.perWord,
      screenPerMinute: card.lengthMs <= 0 || card.screen == null
          ? null
          : (card.screen!.lines * 600000 / card.lengthMs).round() / 10,
      speechPercent: card.speechPercent,
      silencePercent: card.silencePercent,
      colours: card.colours,
    );
  }

  final int lengthMs;
  final int scenes;
  final int averageSceneMs;

  /// Null when the scene never changes.
  final int? firstChangeMs;
  final double? wordsPerSecond;

  /// Whether the transcript times each word; null with no transcript.
  final bool? perWord;
  final double? screenPerMinute;
  final int? speechPercent;
  final int? silencePercent;
  final List<StyleColour> colours;
}

/// A range of one number across the clips that have it.
typedef StyleRange<T extends num> = ({T least, T most});

/// What clips studied together share: the range of each number, and what
/// most of them agree on. It never judges quality, and a number only some
/// clips have is ranged over those alone.
class SharedStyle {
  const SharedStyle({
    required this.studied,
    required this.averageSceneMs,
    this.firstChangeMs,
    this.noChange = 0,
    this.wordsPerSecond,
    this.perWord = 0,
    this.timed = 0,
    this.screenPerMinute,
    this.speechPercent,
    this.colours = const [],
  });

  factory SharedStyle.of(List<StyleNumbers> clips) {
    StyleRange<T>? range<T extends num>(Iterable<T?> values) {
      final have = values.whereType<T>().toList();
      if (have.isEmpty) return null;
      return (least: have.reduce(math.min), most: have.reduce(math.max));
    }

    return SharedStyle(
      studied: clips.length,
      averageSceneMs: range([for (final c in clips) c.averageSceneMs])!,
      firstChangeMs: range([for (final c in clips) c.firstChangeMs]),
      noChange: clips.where((c) => c.firstChangeMs == null).length,
      wordsPerSecond: range([for (final c in clips) c.wordsPerSecond]),
      perWord: clips.where((c) => c.perWord == true).length,
      timed: clips.where((c) => c.perWord != null).length,
      screenPerMinute: range([for (final c in clips) c.screenPerMinute]),
      speechPercent: range([for (final c in clips) c.speechPercent]),
      colours: _sharedColours(clips),
    );
  }

  final int studied;
  final StyleRange<int> averageSceneMs;
  final StyleRange<int>? firstChangeMs;

  /// How many of the clips never change scene.
  final int noChange;
  final StyleRange<double>? wordsPerSecond;

  /// Of the [timed] clips with a transcript, how many time each word.
  final int perWord;
  final int timed;
  final StyleRange<double>? screenPerMinute;
  final StyleRange<int>? speechPercent;

  /// Colours most of the clips have, most shared first.
  final List<SharedColour> colours;
}

/// A colour found in [clips] of the clips studied.
typedef SharedColour = ({int rgb, int clips});

/// Colours that most clips have: each clip's main colours are grouped
/// with like ones from the others, and a group found in more than half of
/// the clips is kept, at the average of its members.
List<SharedColour> _sharedColours(List<StyleNumbers> clips) {
  final groups = <({List<int> members, Set<int> from})>[];
  for (final (i, c) in clips.indexed) {
    for (final colour in c.colours) {
      final near = groups
          .where((g) => _distance(_average(g.members), colour.rgb) <= _apart)
          .firstOrNull;
      if (near == null) {
        groups.add((members: [colour.rgb], from: {i}));
      } else {
        near.members.add(colour.rgb);
        near.from.add(i);
      }
    }
  }
  final kept = [
    for (final g in groups)
      if (g.from.length * 2 > clips.length)
        (rgb: _average(g.members), clips: g.from.length),
  ]..sort((a, b) => b.clips.compareTo(a.clips));
  return kept.take(StyleLimits.colours).toList();
}

/// Colours closer than this are one colour, as within one clip.
const _apart = 48.0;

int _average(List<int> rgbs) {
  int mean(int shift) =>
      (rgbs.fold(0, (s, c) => s + (c >> shift & 0xFF)) / rgbs.length).round();
  return mean(16) << 16 | mean(8) << 8 | mean(0);
}

double _distance(int a, int b) {
  int d(int shift) => (a >> shift & 0xFF) - (b >> shift & 0xFF);
  return math.sqrt(d(16) * d(16) + d(8) * d(8) + d(0) * d(0));
}
