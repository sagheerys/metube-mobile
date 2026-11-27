import 'dart:typed_data';

import 'style_card.dart';

/// One frame's fingerprint: a 16 by 16 grey picture of it, row by row,
/// as the video engine's fingerprint filter gives it.
typedef StyleFingerprint = ({int ms, Uint8List grey});

/// A change of scene and how clearly it stood out.
typedef StyleChange = ({int ms, double strength});

/// Finds where a clip's scene changes, from its frames' fingerprints.
///
/// Tuned and checked by hand on 2026-11-27, against four reels counted
/// frame by frame (motion graphics, split screen, one take, talking head
/// with drawings): 43 of 45 changes found within half a second, two found
/// that were not there, and the fourth reel, kept out of the tuning, 20 of
/// 20 with none extra.
///
/// Each moment is compared with the frames 0.3 s before and after it, by
/// brightness and by edges: a fade on a white page barely moves the
/// brightness but moves the edges, and a wipe moves both. A change is a
/// peak of that comparison well above the clip's own usual movement, so a
/// busy clip needs a bigger jump than a still one. The peaks of one
/// transition, its start and its end, are taken as one change.
List<StyleChange> styleChanges(List<StyleFingerprint> prints) {
  final samples = _sample(prints);
  final n = samples.length;
  if (n <= _gap * 2) return const [];
  final grey = [for (final s in samples) _scaled(s.grey)];
  final edges = [for (final s in samples) _edges(s.grey)];
  final far = List<double>.filled(n, 0);
  for (var t = _gap; t < n - _gap; t++) {
    far[t] =
        _meanGap(grey[t - _gap], grey[t + _gap]) +
        _meanGap(edges[t - _gap], edges[t + _gap]);
  }
  final inner = far.sublist(_gap, n - _gap)..sort();
  final mid = inner.length ~/ 2;
  final median = inner.length.isOdd
      ? inner[mid]
      : (inner[mid - 1] + inner[mid]) / 2;
  final line = median * _aboveUsual > _floor ? median * _aboveUsual : _floor;

  final groups = <List<int>>[];
  for (var t = _gap; t < n - _gap; t++) {
    if (far[t] < line) continue;
    var peak = true;
    for (var u = t - _gap; u <= t + _gap && peak; u++) {
      if (u >= 0 && u < n && far[u] > far[t]) peak = false;
    }
    if (!peak) continue;
    if (groups.isNotEmpty && t - groups.last.last <= _merge) {
      groups.last.add(t);
    } else {
      groups.add([t]);
    }
  }
  return [
    for (final g in groups)
      (
        ms: (g.fold<int>(0, (a, i) => a + samples[i].ms) / g.length).round(),
        strength: g.fold<double>(0, (a, i) => far[i] > a ? far[i] : a),
      ),
  ];
}

/// The moments of the bursts: the clip's first second, then the clearest
/// changes, in order of time, each burst's frames spread over a second.
List<List<int>> styleBursts(List<StyleChange> changes, int lengthMs) {
  if (lengthMs <= 0) return const [];
  final clearest = [...changes]
    ..sort((a, b) => b.strength.compareTo(a.strength));
  final centres = [for (final c in clearest.take(StyleLimits.bursts - 1)) c.ms]
    ..sort();
  final span = StyleLimits.burstSpan.inMilliseconds;
  final step = span ~/ (StyleLimits.framesPerBurst - 1);
  List<int> from(int start) {
    final first = start.clamp(0, lengthMs - span < 0 ? 0 : lengthMs - span);
    return [
      for (var i = 0; i < StyleLimits.framesPerBurst; i++)
        (first + i * step).clamp(0, lengthMs - 1),
    ];
  }

  return [
    from(0),
    for (final c in centres)
      if (c >= span) from(c - span ~/ 2),
  ];
}

/// Samples compared on each side of a moment: 0.3 s at ten a second.
const _gap = 3;

/// A peak this many times the clip's middle movement is a change...
const _aboveUsual = 8.0;

/// ...and never one below this, for a clip that barely moves.
const _floor = 0.05;

/// Peaks within a second are one transition.
const _merge = 10;

const _side = 16;

/// One fingerprint each tenth of a second: the engine gives one for every
/// frame, 25 to 60 a second, and the comparison was tuned at ten.
List<StyleFingerprint> _sample(List<StyleFingerprint> prints) {
  final step = 1000 ~/ StyleLimits.samplesPerSecond;
  final sorted = [
    for (final p in prints)
      if (p.grey.length == _side * _side) p,
  ]..sort((a, b) => a.ms.compareTo(b.ms));
  final out = <StyleFingerprint>[];
  var next = 0;
  for (final p in sorted) {
    if (p.ms < next) continue;
    out.add(p);
    next += step;
    while (next <= p.ms) {
      next += step;
    }
  }
  return out;
}

Float64List _scaled(Uint8List grey) =>
    Float64List.fromList([for (final v in grey) v / 255]);

/// How much each point differs from its right and lower neighbours, on the
/// 15 by 15 points that have both.
Float64List _edges(Uint8List g) {
  const inner = _side - 1;
  final out = Float64List(inner * inner);
  for (var y = 0; y < inner; y++) {
    for (var x = 0; x < inner; x++) {
      final here = g[y * _side + x];
      out[y * inner + x] =
          ((here - g[y * _side + x + 1]).abs() +
              (here - g[(y + 1) * _side + x]).abs()) /
          255;
    }
  }
  return out;
}

double _meanGap(Float64List a, Float64List b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += (a[i] - b[i]).abs();
  }
  return sum / a.length;
}
