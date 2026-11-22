import 'dart:convert';
import 'dart:math' as math;

import 'package:mt_transcripts/mt_transcripts.dart';

/// One word as Windows' text reader returns it, with its box in pixels.
class OcrWord {
  const OcrWord(this.text, this.x, this.y, this.w, this.h);

  final String text;
  final int x, y, w, h;
}

/// One line as a reader returns it.
class OcrLine {
  const OcrLine(this.words);

  final List<OcrWord> words;

  int get left => words.map((w) => w.x).reduce(math.min);
  int get top => words.map((w) => w.y).reduce(math.min);
  int get right => words.map((w) => w.x + w.w).reduce(math.max);
  int get bottom => words.map((w) => w.y + w.h).reduce(math.max);
  int get area => math.max(0, right - left) * math.max(0, bottom - top);
}

/// One frame of a clip and what each language's reader saw in it.
class ScreenFrame {
  const ScreenFrame(this.at, this.read);

  final Duration at;

  /// By language tag (`ar`, `en`).
  final Map<String, List<OcrLine>> read;

  /// The reader script's JSON: per picture its path and, per language,
  /// lines of words with boxes. [timeOf] gives a picture's second from its
  /// path. Null when the text is not that JSON.
  static List<ScreenFrame>? parse(
    String raw,
    Duration Function(String) timeOf,
  ) {
    final Object? data;
    try {
      data = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    // One picture comes back as an object rather than a list of one.
    final list = data is Map ? [data] : data;
    if (list is! List) return null;
    return [
      for (final e in list)
        if (e case {'path': final String path, 'read': final Map read})
          ScreenFrame(timeOf(path), {
            for (final MapEntry(:key, :value) in read.entries)
              if (key is String) key: _lines(value),
          }),
    ];
  }

  static List<OcrLine> _lines(Object? raw) {
    final list = raw is Map ? [raw] : raw;
    if (list is! List) return const [];
    return [
      for (final l in list)
        if (l is Map)
          if (_words(l['words']) case final words when words.isNotEmpty)
            OcrLine(words),
    ];
  }

  static List<OcrWord> _words(Object? raw) {
    final list = raw is Map ? [raw] : raw;
    if (list is! List) return const [];
    return [
      for (final w in list)
        if (w case {
          't': final String t,
          'x': final int x,
          'y': final int y,
          'w': final int ww,
          'h': final int h,
        })
          OcrWord(t, x, y, ww, h),
    ];
  }
}

final _arabic = RegExp(r'[؀-ۿݐ-ݿﭐ-﷿ﹰ-﻿]');
final _latin = RegExp(r'[A-Za-zÀ-ɏ]');
final _digit = RegExp(r'[0-9٠-٩]');

int _count(RegExp r, String s) => r.allMatches(s).length;

int _letters(String s) => _count(_arabic, s) + _count(_latin, s);

bool _isArabicWord(String w) => _count(_arabic, w) > _count(_latin, w);

/// Whether a line is written mostly in Arabic letters.
bool isArabicLine(String text) => _isArabicWord(text);

/// The words of an Arabic line in reading order. The Arabic reader returns
/// them left to right as they sit on the screen, which reverses an Arabic
/// sentence; they are put right to left, and a run of Latin words inside
/// (a product name) is put back left to right, as it is read.
String arabicLineText(OcrLine line) {
  final words = [...line.words]..sort((a, b) => b.x.compareTo(a.x));
  final out = <String>[];
  var run = <String>[];
  for (final w in words) {
    if (_isArabicWord(w.text)) {
      out.addAll(run.reversed);
      run = [];
      out.add(w.text);
    } else {
      run.add(w.text);
    }
  }
  out.addAll(run.reversed);
  return out.join(' ');
}

/// A line worth keeping: mostly letters and digits, at least two letters.
/// What the readers make of a pattern or a picture is mostly punctuation
/// and single letters.
bool _readable(String text) {
  final letters = _count(_arabic, text) + _count(_latin, text);
  final signs = text.replaceAll(RegExp(r'\s'), '').length;
  if (letters < 2 || signs == 0) return false;
  if ((letters + _count(_digit, text)) / signs < 0.6) return false;
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  // A word broken letter by letter ("J u LY 16") is the reader guessing.
  final lengths = [
    for (final w in words) _count(_arabic, w) + _count(_latin, w),
  ];
  if (words.length >= 3 &&
      lengths.reduce((a, b) => a + b) / words.length < 2.5) {
    return false;
  }
  // At least one real word: three letters that are not all strokes, which
  // is what a pattern of lines reads as ("lll Ill").
  return words.any(
    (w) =>
        _count(_arabic, w) + _count(_latin, w) >= 3 &&
        _letters(w.replaceAll(RegExp(r'[lIi1|!]'), '')) >= 2,
  );
}

/// The lines of one frame, top to bottom. Each comes from the reader that
/// suits its script: the Arabic reader reads Arabic well and garbles Latin
/// and code; the English reader reads code exactly and turns Arabic into
/// noise. Where the two read the same place, the one that found more
/// letters of its own script wins: real Arabic gives the Arabic reader the
/// longer line, and an English page gives the English reader the longer
/// one, while each reader's noise over the other's script is short.
/// Measured on reels and talks from the owner's library, 2026-11-19.
List<String> mergeFrame(ScreenFrame frame) {
  final arabic = <(OcrLine, String, int)>[];
  for (final line in frame.read['ar'] ?? const <OcrLine>[]) {
    final text = line.words.map((w) => w.text).join(' ');
    final own = _count(_arabic, text);
    if (own < 2 || own < _count(_latin, text)) continue;
    final ordered = arabicLineText(line);
    if (_readable(ordered)) arabic.add((line, ordered, own));
  }
  final latin = <(OcrLine, String, int)>[];
  for (final line in frame.read['en'] ?? const <OcrLine>[]) {
    final text = line.words.map((w) => w.text).join(' ');
    final own = _count(_latin, text);
    if (own <= _count(_arabic, text)) continue;
    if (_readable(text)) latin.add((line, text, own));
  }
  bool same(OcrLine a, OcrLine b) =>
      _overlap(a, b) > 0.5 || _overlap(b, a) > 0.5;
  final picked = <(int, String)>[
    for (final (line, text, own) in arabic)
      if (!latin.any((l) => same(line, l.$1) && l.$3 > own)) (line.top, text),
    for (final (line, text, own) in latin)
      if (!arabic.any((a) => same(line, a.$1) && a.$3 >= own)) (line.top, text),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, text) in picked) text.trim()];
}

/// The share of [b]'s box that lies inside [a]'s.
double _overlap(OcrLine a, OcrLine b) {
  final w = math.min(a.right, b.right) - math.max(a.left, b.left);
  final h = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
  if (w <= 0 || h <= 0 || b.area == 0) return 0;
  return w * h / b.area;
}

String _key(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// What was on screen through the clip: each line from the first frame it
/// showed in. A line still on screen from the last few frames is not
/// written again, so a slide held for a minute is one entry, and a word
/// the reader missed in one frame does not bring the line back twice.
List<ScreenLine> collectScreenLines(
  List<ScreenFrame> frames, {
  int lookback = 3,
}) {
  final ordered = [...frames]..sort((a, b) => a.at.compareTo(b.at));
  final recent = <Set<String>>[];
  final out = <ScreenLine>[];
  for (final frame in ordered) {
    final seen = recent.expand((s) => s).toSet();
    final now = <String>{};
    for (final text in mergeFrame(frame)) {
      final key = _key(text);
      if (key.isEmpty || !now.add(key)) continue;
      if (!_seenBefore(key, seen)) out.add(ScreenLine(frame.at, text));
    }
    recent.add(now);
    if (recent.length > lookback) recent.removeAt(0);
  }
  return out;
}

/// Seen in the last few frames, whole or as a part: the reader often
/// reads a line short in the next frame ("design.md", then "design.m"),
/// and that is the same line, not a new one. A part counts only from three
/// letters, so a short word is not swallowed by any longer line.
bool _seenBefore(String key, Set<String> seen) {
  if (seen.contains(key)) return true;
  if (key.length < 3) return false;
  return seen.any((s) => s.contains(key));
}

/// How often a clip's screen is looked at.
abstract final class ScreenSampling {
  /// A second and a half: on-screen captions in reels change about that
  /// often, and a slide stays far longer.
  static const finest = Duration(milliseconds: 1500);

  /// The most frames read from one clip. A long clip is looked at less
  /// often rather than read for longer: at about a sixth of a second a
  /// frame for both readers, six hundred frames take under two minutes.
  static const most = 600;

  static Duration step(Duration length) {
    final spread = Duration(
      milliseconds: (length.inMilliseconds / most).ceil(),
    );
    return spread > finest ? spread : finest;
  }
}
