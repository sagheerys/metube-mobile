import '../card/written_in.dart';
import 'summary_draft.dart' show draftText;

/// One line of an assistant's translation: the second of the line it
/// translates, as the clip's transcript gave it, and its text.
typedef DraftLine = ({int at, String text});

/// A translation a linked assistant wrote of a clip's transcript, as it
/// waits in a save request: the language it was made from and its lines.
/// A long clip arrives in parts, each merged into the request still
/// waiting; Ember makes it a transcript only once the user accepts it.
///
/// Free of the transcript library, like everything the companion runs.
final class TranslationDraft {
  TranslationDraft({required this.from, required List<DraftLine> lines})
    : lines = List.unmodifiable(lines);

  /// Lines in one call: about what one page of the transcript tool holds,
  /// with room to spare.
  static const maxLinesPerCall = 800;

  /// Lines in a whole request: a talk of a few hours.
  static const maxLines = 6000;

  static const maxLineText = 600;

  /// The language of the transcript it was made from, such as `en`.
  final String from;

  /// In time order.
  final List<DraftLine> lines;

  static final _language = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})?$');

  static bool isLanguage(String s) => _language.hasMatch(s);

  /// [part] merged in: its lines take the place of every line this draft
  /// holds from its first second to its last, so a part sent again
  /// replaces itself rather than doubling. Null past [maxLines].
  TranslationDraft? merge(TranslationDraft part) {
    if (part.lines.isEmpty) return this;
    final first = part.lines.first.at, last = part.lines.last.at;
    final kept = [
      for (final l in lines)
        if (l.at < first || l.at > last) l,
    ];
    final all = [...kept, ...part.lines];
    if (all.length > maxLines) return null;
    // A stable sort: two lines in one second keep the order they came in.
    final indexed = all.indexed.toList()
      ..sort((a, b) {
        final byTime = a.$2.at.compareTo(b.$2.at);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return TranslationDraft(from: from, lines: [for (final e in indexed) e.$2]);
  }

  Map<String, Object?> toJson() => {
    'from': from,
    'lines': [
      for (final l in lines) {'at': l.at, 'text': l.text},
    ],
  };

  /// Null for anything past the limits or not of this shape: the request
  /// folder can be written by any program on the computer.
  static TranslationDraft? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final from = raw['from'], list = raw['lines'];
    if (from is! String || !isLanguage(from) || list is! List) return null;
    if (list.isEmpty || list.length > maxLines) return null;
    final read = <DraftLine>[];
    for (final l in list) {
      if (l is! Map) return null;
      final at = l['at'], text = draftText(l['text'], maxLineText);
      if (at is! int || at < 0 || text == null) return null;
      if (read.isNotEmpty && at < read.last.at) return null;
      read.add((at: at, text: text));
    }
    return TranslationDraft(from: from, lines: read);
  }

  /// Why the assistant's lines cannot be asked to be saved, in words it
  /// can act on; null when they can. [language] is the one they must be
  /// written in, [duration] the clip's length when known.
  static String? problem(
    Object? lines, {
    required String language,
    Duration? duration,
  }) {
    if (lines is! List || lines.isEmpty) {
      return 'Give the translated lines as a list of at_sec and text.';
    }
    if (lines.length > maxLinesPerCall) {
      return 'At most $maxLinesPerCall lines in one call. Send the rest in '
          'another call; the parts are joined.';
    }
    final end = duration == null || duration <= Duration.zero
        ? null
        : duration.inSeconds + 1;
    var before = -1;
    final words = StringBuffer();
    for (final l in lines) {
      final at = l is Map ? l['at_sec'] : null;
      final text = l is Map ? draftText(l['text'], maxLineText) : null;
      if (at is! int || at < 0 || text == null) {
        return 'Each line is an at_sec in seconds, as the transcript gave '
            'it, and a text of 1 to $maxLineText characters.';
      }
      if (at < before) return 'Give the lines in the clip\'s order.';
      if (end != null && at > end) {
        return 'A line is past the end of the clip (${end - 1} seconds).';
      }
      before = at;
      words.write('$text ');
    }
    if (!writtenIn(words.toString(), language)) {
      return 'Write the lines in the language asked for: "$language".';
    }
    return null;
  }

  /// The tool's arguments as a draft, once [problem] found none.
  static TranslationDraft? fromArgs(String from, Object? lines) => fromJson({
    'from': from,
    'lines': [
      if (lines is List)
        for (final l in lines)
          if (l is Map) {'at': l['at_sec'], 'text': l['text']},
    ],
  });
}
