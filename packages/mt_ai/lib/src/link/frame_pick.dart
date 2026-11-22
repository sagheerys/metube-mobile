import 'prepare_status.dart';

/// A frame taken from a clip: its millisecond and a small grey copy of it,
/// [frameGreySide] by [frameGreySide] values from 0 to 255, row by row.
typedef FrameSample = ({int ms, List<int> grey});

/// The side of the grey copy a frame is compared by.
const frameGreySide = 16;

/// Two frames closer than this on average, out of 255, are the same frame:
/// a slide held for a minute is one frame, not twenty.
const frameSameBelow = 3.0;

/// A change this large between two frames taken one after the other is a
/// cut to another scene. Measured 2026-11-22 on frames saved from real
/// clips: within a scene the difference stayed under 14 (a presenter
/// moving, text appearing), and a switch to another page or screen went
/// from 15 to over 200.
const frameCutFrom = 15.0;

/// Mean absolute difference of two grey copies, out of 255.
double frameDifference(List<int> a, List<int> b) {
  var sum = 0;
  for (var i = 0; i < a.length; i++) {
    sum += (a[i] - b[i]).abs();
  }
  return sum / a.length;
}

/// The milliseconds of the frames an assistant is shown, from [samples]
/// taken evenly through a clip, oldest first: at most [max].
///
/// A frame the same as the one kept before it goes. When the rest fit,
/// they all stay, as before: in a short reel each line of text that
/// appears is a step, and a presenter moving changes the picture more
/// than a new line does, so no measure of change may thin it.
///
/// A long clip gives more than fit. A picture it returns to is then kept
/// once ([withoutReturns]), and if the rest still do not fit, the frames
/// where a new scene
/// starts come first, the strongest cuts first, for up to two thirds of
/// [max]: a page shown for six seconds is seen even when the clip is
/// looked at every twelve. The rest go into the longest stretches left
/// without a frame, so no part of the clip goes unseen. Measured on an
/// eighteen-minute talk of 128 scenes: 78 seen this way, against 72 with
/// frames spread evenly, and no stretch over 20 seconds without one.
List<int> pickFrames(
  List<FrameSample> samples, {
  int max = PrepareLimits.maxFrames,
}) {
  if (samples.isEmpty || max <= 0) return const [];
  final held = <FrameSample>[samples.first];
  for (final s in samples.skip(1)) {
    if (frameDifference(s.grey, held.last.grey) >= frameSameBelow) held.add(s);
  }
  if (held.length <= max) return [for (final s in held) s.ms];

  final distinct = withoutReturns(held);
  if (distinct.length <= max) return [for (final s in distinct) s.ms];
  final changes = <double>[
    double.infinity,
    for (var i = 1; i < distinct.length; i++)
      frameDifference(distinct[i].grey, distinct[i - 1].grey),
  ];

  final kept = <int>{0};
  final cuts = [
    for (var i = 1; i < distinct.length; i++)
      if (changes[i] >= frameCutFrom) i,
  ]..sort((a, b) => changes[b].compareTo(changes[a]));
  kept.addAll(cuts.take(max * 2 ~/ 3));

  final last = distinct.length - 1;
  while (kept.length < max) {
    final order = [...kept]..sort();
    // The widest stretch without a frame, the clip's end counted as one.
    var from = -1, to = -1, widest = -1;
    for (var j = 0; j < order.length; j++) {
      final a = order[j];
      final b = j + 1 < order.length ? order[j + 1] : last + 1;
      if (b - a <= 1) continue;
      final end = b > last ? distinct[last].ms + 1 : distinct[b].ms;
      final width = end - distinct[a].ms;
      if (width > widest) (from, to, widest) = (a, b, width);
    }
    if (from < 0) break;
    kept.add(to > last ? (from + last + 1) ~/ 2 : (from + to) ~/ 2);
  }
  return [
    for (final i in [...kept]..sort()) distinct[i].ms,
  ];
}

/// [frames] without those the same as any frame before them, not only the
/// one just before: a picture a clip keeps coming back to is seen once.
///
/// A talk that cuts back to its presenter after every page would otherwise
/// spend its frames on that one picture, since each return is a cut as
/// strong as a new page. Measured 2026-11-22 on the ninety frames of a
/// fifteen-minute talk: fourteen were such returns, each within 2.3 of a
/// frame before it. A screen seen again but changed (a presenter who moved,
/// a page scrolled) stays, at 3.8 to 12: that is where a new line of text
/// on a held slide also falls, so no wider measure can tell them apart.
List<FrameSample> withoutReturns(List<FrameSample> frames) {
  final seen = <FrameSample>[];
  for (final s in frames) {
    if (seen.every((u) => frameDifference(s.grey, u.grey) >= frameSameBelow)) {
      seen.add(s);
    }
  }
  return seen;
}
