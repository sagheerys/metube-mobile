import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mt_transcripts/mt_transcripts.dart';

import 'style_card.dart';

/// The clip's main colours from pixels of its frames, 0xRRGGBB each, with
/// their share: the [StyleLimits.colours] largest groups of like colours,
/// any under [_least] percent left out.
///
/// Pixels are first counted in a coarse grid of colours, then grouped
/// around the most counted cells; a grid alone splits one colour across
/// two cells, and grouping alone depends on where it starts.
List<StyleColour> styleColours(List<int> pixels) {
  if (pixels.isEmpty) return const [];
  final counts = <int, int>{};
  for (final p in pixels) {
    final cell =
        ((p >> 20 & 0xF) << 8) | ((p >> 12 & 0xF) << 4) | (p >> 4 & 0xF);
    counts[cell] = (counts[cell] ?? 0) + 1;
  }
  List<double> rgbOf(int cell) => [
    ((cell >> 8 & 0xF) << 4) + 8.0,
    ((cell >> 4 & 0xF) << 4) + 8.0,
    ((cell & 0xF) << 4) + 8.0,
  ];
  final cells = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final centres = <List<double>>[];
  for (final cell in cells) {
    final c = rgbOf(cell);
    if (centres.every((k) => _distance(k, c) > _apart)) centres.add(c);
    if (centres.length == StyleLimits.colours) break;
  }
  var weights = List<int>.filled(centres.length, 0);
  for (var round = 0; round < 8; round++) {
    final sums = [
      for (final _ in centres) [0.0, 0.0, 0.0],
    ];
    weights = List<int>.filled(centres.length, 0);
    for (final cell in cells) {
      final c = rgbOf(cell), n = counts[cell]!;
      var best = 0;
      for (var k = 1; k < centres.length; k++) {
        if (_distance(centres[k], c) < _distance(centres[best], c)) best = k;
      }
      weights[best] += n;
      for (var i = 0; i < 3; i++) {
        sums[best][i] += c[i] * n;
      }
    }
    for (var k = 0; k < centres.length; k++) {
      if (weights[k] == 0) continue;
      centres[k] = [for (final s in sums[k]) s / weights[k]];
    }
  }
  final order = [for (var k = 0; k < centres.length; k++) k]
    ..sort((a, b) => weights[b].compareTo(weights[a]));
  return [
    for (final k in order)
      if (weights[k] * 100 ~/ pixels.length >= _least)
        StyleColour(
          rgb: centres[k].fold<int>(
            0,
            (v, c) => v << 8 | c.round().clamp(0, 255),
          ),
          percent: (weights[k] * 100 / pixels.length).round(),
        ),
  ];
}

/// Colours closer than this start one group, not two.
const _apart = 48.0;
const _least = 3;

double _distance(List<double> a, List<double> b) => math.sqrt(
  math.pow(a[0] - b[0], 2) +
      math.pow(a[1] - b[1], 2) +
      math.pow(a[2] - b[2], 2),
);

/// The share of the clip, 0 to 100, quieter than 35 dB under its loud
/// parts, in steps of 20 ms, from 16-bit [samples] at [rate].
///
/// Measured against the clip's own loudness, not a fixed line: a reel
/// mastered quiet has its pauses as far under its speech as a loud one.
int? silencePercent(Int16List samples, int rate) {
  final step = rate ~/ 50;
  if (step <= 0 || samples.length < step) return null;
  final levels = <double>[];
  for (var i = 0; i + step <= samples.length; i += step) {
    var sum = 0.0;
    for (var j = i; j < i + step; j++) {
      final v = samples[j] / 32768;
      sum += v * v;
    }
    levels.add(10 * math.log(sum / step + 1e-18) / math.ln10);
  }
  final sorted = [...levels]..sort();
  final loud =
      sorted[(sorted.length * 0.95).floor().clamp(0, sorted.length - 1)];
  final quiet = levels.where((l) => l < loud - 35).length;
  return (quiet * 100 / levels.length).round();
}

/// The share of the clip, 0 to 100, someone speaks in, from [segments].
int? speechPercent(List<TranscriptSegment> segments, int lengthMs) {
  if (lengthMs <= 0 || segments.isEmpty) return null;
  final spans = [
    for (final s in segments)
      (
        s.start.inMilliseconds.clamp(0, lengthMs),
        s.end.inMilliseconds.clamp(0, lengthMs),
      ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  var covered = 0, reach = 0;
  for (final (from, to) in spans) {
    final start = from > reach ? from : reach;
    if (to > start) covered += to - start;
    if (to > reach) reach = to;
  }
  return (covered * 100 / lengthMs).round().clamp(0, 100);
}

/// How many of the screen's [lines] are writing a viewer reads, for the card's
/// count. The screen reader returns more than that: circles and icons read as
/// "oooooo", and a line caught while it was still appearing, word by word, sits
/// beside the whole of it ("Pick from these" and "Pick from these 30"). Counted
/// as kept, a dense reel would come out too high, and two clips side by side
/// would compare their readers' noise. The kept text is not touched: search
/// still finds every line.
int screenLines(List<ScreenLine> lines) {
  final kept = [
    for (final l in lines)
      if (_plain(l.text) case final text when !_noise(text))
        (ms: l.at.inMilliseconds, text: text),
  ]..sort((a, b) => a.ms.compareTo(b.ms));
  var count = 0;
  for (var i = 0; i < kept.length; i++) {
    final me = kept[i];
    var within = false;
    for (var j = 0; j < kept.length && !within; j++) {
      final other = kept[j];
      if (j == i || (other.ms - me.ms).abs() > _partWindowMs) continue;
      // The start of a longer line, word for word: a name inside another
      // line ("superpowers" in "obra/superpowers") is writing of its own.
      within = other.text == me.text
          ? j < i
          : other.text.startsWith('${me.text} ');
    }
    if (!within) count++;
  }
  return count;
}

/// A line caught while still appearing is read within a frame or two of
/// its whole: frames are a second and a half apart.
const _partWindowMs = 3000;

final _edges = RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);
final _spaces = RegExp(r'\s+');
final _notLetter = RegExp(r'[^\p{L}]', unicode: true);

String _plain(String text) =>
    text.toLowerCase().replaceAll(_spaces, ' ').replaceAll(_edges, '');

/// No letter at all, or mostly the letter o: what the reader makes of
/// rings, dots and icons. Kept narrow on purpose, so no word is lost.
bool _noise(String text) {
  final letters = text.replaceAll(_notLetter, '');
  if (letters.isEmpty) return true;
  if (letters.length < 3) return false;
  final os = 'o'.allMatches(letters).length;
  return os / letters.length >= 0.6;
}

/// How fast [transcript] is spoken, and whether it times each word.
StyleWords? styleWords(Transcript transcript) {
  var words = 0, spokenMs = 0;
  var perWord = false;
  for (final s in transcript.segments) {
    final n = s.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (n == 0) continue;
    words += n;
    spokenMs += (s.end - s.start).inMilliseconds;
    if (s.words?.isNotEmpty ?? false) perWord = true;
  }
  if (words == 0 || spokenMs <= 0) return null;
  final rate = (words * 10000 / spokenMs).round() / 10;
  return StyleWords(perSecond: rate.clamp(0, 20).toDouble(), perWord: perWord);
}
