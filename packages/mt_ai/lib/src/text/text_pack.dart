import 'package:mt_transcripts/mt_transcripts.dart';

/// One paragraph as it is sent: when it begins, and what was said.
typedef PackedParagraph = ({Duration start, Duration end, String text});

/// A part of a clip's text sent in one request, small enough for the
/// model's context.
final class TextChunk {
  const TextChunk(this.paragraphs, this.tokens);

  final List<PackedParagraph> paragraphs;

  /// The estimate for [text], before any instructions are added.
  final int tokens;

  Duration get from => paragraphs.first.start;
  Duration get to => paragraphs.last.end;

  /// One line per paragraph, its time first: the model cites a moment by
  /// the stamp of the paragraph it read it in, never by a time of its own.
  String get text =>
      [for (final p in paragraphs) '[${packStamp(p.start)}] ${p.text}']
          .join('\n');
}

/// A clip's text made small enough to send: lines joined into paragraphs,
/// one time stamp to a paragraph instead of one to a line, lines repeated
/// back to back (a speech model looping) and sound tags (`[Music]`) left
/// out. Paragraphs made elsewhere ([extra], what the screen showed) join
/// them in time order, as they are.
final class TextPack {
  TextPack._(this.paragraphs, this.tokens);

  factory TextPack.of(
    List<TranscriptSegment> segments, {
    List<PackedParagraph> extra = const [],
  }) {
    final kept = <TranscriptSegment>[];
    for (final s in segments) {
      final text = s.text.trim();
      if (text.isEmpty || _soundOnly.hasMatch(text)) continue;
      if (kept.isNotEmpty && kept.last.text.trim() == text) continue;
      kept.add(s);
    }
    final said = [
      for (final p in paragraphsOf(kept))
        (
          start: kept[p.first].start,
          end: kept[p.last].end,
          text: p.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
        ),
    ];
    final paragraphs = _inTimeOrder(said, extra);
    final tokens = estimateTokens(
      paragraphs.map((p) => '[${packStamp(p.start)}] ${p.text}').join('\n'),
    );
    return TextPack._(paragraphs, tokens);
  }

  /// [a] and [b], each already in time order, as one list; at the same
  /// second [a] comes first. Merged rather than sorted, so nothing is
  /// reordered within either.
  static List<PackedParagraph> _inTimeOrder(
    List<PackedParagraph> a,
    List<PackedParagraph> b,
  ) {
    if (b.isEmpty) return a;
    final out = <PackedParagraph>[];
    var i = 0, j = 0;
    while (i < a.length || j < b.length) {
      final takeA = j >= b.length || (i < a.length && a[i].start <= b[j].start);
      out.add(takeA ? a[i++] : b[j++]);
    }
    return out;
  }

  final List<PackedParagraph> paragraphs;

  /// The estimate for the whole text.
  final int tokens;

  bool get isEmpty => paragraphs.isEmpty;

  /// The whole text as one chunk.
  TextChunk get whole => TextChunk(paragraphs, tokens);

  /// The text in chunks of at most [maxTokens] each, cut where a chapter
  /// begins when one is near, and otherwise between paragraphs. Nothing is
  /// dropped: a paragraph longer than a chunk is cut between its words.
  List<TextChunk> chunks(
    int maxTokens, {
    List<Duration> chapterStarts = const [],
  }) {
    if (tokens <= maxTokens) return isEmpty ? const [] : [whole];
    final pieces = [for (final p in paragraphs) ..._split(p, maxTokens)];
    final cuts = [...chapterStarts]..sort();
    var nextCut = 0;
    final chunks = <TextChunk>[];
    var current = <PackedParagraph>[];
    var size = 0;
    void close() {
      if (current.isEmpty) return;
      chunks.add(TextChunk(current, size));
      current = [];
      size = 0;
    }

    for (final p in pieces) {
      final t = _lineTokens(p);
      final full = size + t > maxTokens;
      var chapter = false;
      while (nextCut < cuts.length && cuts[nextCut] <= p.start) {
        nextCut++;
        chapter = true;
      }
      // A chapter that begins past half a chunk starts a new one, so a
      // chunk holds whole chapters where it can.
      chapter = chapter && size > maxTokens ~/ 2;
      if (full || chapter) close();
      current.add(p);
      size += t;
    }
    close();
    return chunks;
  }

  static int _lineTokens(PackedParagraph p) =>
      estimateTokens('[${packStamp(p.start)}] ${p.text}') + 1;

  /// [p] in parts that fit [maxTokens], cut between words, each timed by
  /// its share of the paragraph.
  static List<PackedParagraph> _split(PackedParagraph p, int maxTokens) {
    if (_lineTokens(p) <= maxTokens) return [p];
    final words = p.text.split(' ');
    final parts = <PackedParagraph>[];
    final span = p.end - p.start;
    var from = 0;
    while (from < words.length) {
      var to = from + 1;
      while (to < words.length &&
          estimateTokens(words.sublist(from, to + 1).join(' ')) + 12 <=
              maxTokens) {
        to++;
      }
      Duration at(int i) => p.start + span * (i / words.length);
      parts.add((
        start: at(from),
        end: at(to),
        text: words.sublist(from, to).join(' '),
      ));
      from = to;
    }
    return parts;
  }
}

/// A line that is only a sound tag or a music note.
final RegExp _soundOnly = RegExp(r'^(\[[^\]]*\]|\([^)]*\)|[♪♫\s])+$');

/// `m:ss`, or `h:mm:ss` past an hour.
String packStamp(Duration d) {
  String two(int v) => v.toString().padLeft(2, '0');
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

/// About how many tokens [text] takes. Set from the old card's measures
/// (2026-11-20): a ten-minute transcript took at most one token per 3.7
/// characters in English and per 3.2 in Arabic, across three tokenisers.
/// Erring high is the point: a request estimated too small is cut by a
/// local program without a word. The ledger corrects it per provider from
/// what each one reports.
int estimateTokens(String text) {
  var arabic = 0, wide = 0, other = 0;
  for (final r in text.runes) {
    if (r >= 0x0600 && r <= 0x06FF ||
        r >= 0x0750 && r <= 0x077F ||
        r >= 0xFB50 && r <= 0xFEFC) {
      arabic++;
    } else if (r >= 0x3040 && r <= 0x9FFF || r >= 0xAC00 && r <= 0xD7AF) {
      wide++;
    } else {
      other++;
    }
  }
  return (arabic / 2.8 + other / 3.5 + wide).ceil();
}
