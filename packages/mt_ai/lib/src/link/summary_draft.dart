import '../card/clip_card.dart';
import '../card/written_in.dart';

/// A summary a linked assistant wrote, as it waits in a save request: the
/// paragraph, its key moments, and what the clip mentions. Ember makes it
/// a card only once the user accepts it, and checks it again then.
///
/// Free of the transcript library, like everything the companion runs.
final class SummaryDraft {
  const SummaryDraft({
    required this.summary,
    this.points = const [],
    this.mentions = const [],
  });

  /// The same ceilings a card made in the app is held to.
  static const maxSummary = 2000;
  static const maxPoints = 12;
  static const maxPointText = 300;
  static const maxMentions = 40;
  static const maxName = 80;
  static const maxUrl = 400;

  final String summary;
  final List<CardPoint> points;

  /// Each with the moment it is named at, when given. An address is kept
  /// here as the assistant wrote it; Ember keeps it on the card only when
  /// the clip's own text holds it letter for letter.
  final List<CardMention> mentions;

  Map<String, Object?> toJson() => {
    'summary': summary,
    'points': [
      for (final p in points) {'at': p.at.inSeconds, 'text': p.text},
    ],
    'mentions': [
      for (final m in mentions)
        {
          'name': m.name,
          'kind': m.kind.name,
          'at': ?m.at?.inSeconds,
          'url': ?m.url,
        },
    ],
  };

  /// Null for anything past the limits or not of this shape: the request
  /// folder can be written by any program on the computer.
  static SummaryDraft? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final summary = draftText(raw['summary'], maxSummary, lines: true);
    final points = raw['points'] ?? const [];
    final mentions = raw['mentions'] ?? const [];
    if (summary == null || points is! List || mentions is! List) return null;
    if (points.length > maxPoints || mentions.length > maxMentions) {
      return null;
    }
    final read = <CardPoint>[];
    for (final p in points) {
      if (p is! Map) return null;
      final at = _seconds(p['at']);
      final text = draftText(p['text'], maxPointText);
      if (at == null || text == null) return null;
      read.add((at: at, text: text));
    }
    final named = <CardMention>[];
    for (final m in mentions) {
      if (m is! Map) return null;
      final name = draftText(m['name'], maxName);
      final url = m['url'];
      if (name == null || url != null && draftText(url, maxUrl) == null) {
        return null;
      }
      final at = m['at'];
      if (at != null && _seconds(at) == null) return null;
      named.add(
        CardMention(
          name: name,
          kind:
              MentionKind.values.asNameMap()['${m['kind']}'] ??
              MentionKind.other,
          evidence: MentionEvidence.spoken,
          at: _seconds(at),
          url: url == null ? null : draftText(url, maxUrl),
        ),
      );
    }
    return SummaryDraft(summary: summary, points: read, mentions: named);
  }

  /// Why the assistant's summary cannot be asked to be saved, in words it
  /// can act on; null when it can. [duration] is the clip's length when
  /// known, [language] the one the summary must be written in.
  static String? problem(
    Object? summary,
    Object? points,
    Object? mentions, {
    required String language,
    Duration? duration,
  }) {
    final text = draftText(summary, maxSummary, lines: true);
    if (text == null) {
      return 'The summary is 1 to $maxSummary characters of plain text.';
    }
    if (!writtenIn(text, language)) {
      return 'Write the summary in the language MeTube shows summaries in: '
          '"$language".';
    }
    if (points != null && (points is! List || points.length > maxPoints)) {
      return 'At most $maxPoints points, each with at_sec and text.';
    }
    if (mentions != null &&
        (mentions is! List || mentions.length > maxMentions)) {
      return 'At most $maxMentions mentions, each with a name.';
    }
    final end = duration == null || duration <= Duration.zero
        ? null
        : duration + const Duration(seconds: 1);
    for (final p in [if (points is List) ...points]) {
      if (p is! Map ||
          _seconds(p['at_sec']) == null ||
          draftText(p['text'], maxPointText) == null) {
        return 'Each point is an at_sec in seconds and a text of 1 to '
            '$maxPointText characters.';
      }
      if (end != null && _seconds(p['at_sec'])! > end) {
        return 'A point is past the end of the clip '
            '(${duration!.inSeconds} seconds).';
      }
    }
    for (final m in [if (mentions is List) ...mentions]) {
      if (m is! Map || draftText(m['name'], maxName) == null) {
        return 'Each mention has a name of 1 to $maxName characters.';
      }
      final at = m['at_sec'], url = m['url'];
      if (at != null && _seconds(at) == null ||
          url != null && draftText(url, maxUrl) == null) {
        return 'A mention\'s at_sec is in seconds and its url is a plain '
            'address of at most $maxUrl characters.';
      }
    }
    return null;
  }

  /// The tool's arguments as a draft, once [problem] found none.
  static SummaryDraft? fromArgs(
    Object? summary,
    Object? points,
    Object? mentions,
  ) => fromJson({
    'summary': summary,
    'points': [
      if (points is List)
        for (final p in points)
          if (p is Map) {'at': p['at_sec'], 'text': p['text']},
    ],
    'mentions': [
      if (mentions is List)
        for (final m in mentions)
          if (m is Map)
            {
              'name': m['name'],
              'kind': m['kind'],
              'at': m['at_sec'],
              'url': m['url'],
            },
    ],
  });
}

/// [raw] as text a draft may hold: hidden direction and width marks taken
/// out, runs of spaces folded, trimmed. Null when it is not a string, holds
/// a control character (a line break is let through only with [lines]), is
/// empty, or is longer than [max].
String? draftText(Object? raw, int max, {bool lines = false}) {
  if (raw is! String) return null;
  final written = lines ? raw.replaceAll('\r\n', '\n') : raw;
  if ((lines ? _controlInLines : _control).hasMatch(written)) return null;
  final text = written
      .replaceAll(_marks, '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();
  if (text.isEmpty || text.length > max) return null;
  return text;
}

final _control = RegExp('[\u0000-\u0008\u000a-\u001f\u007f-\u009f]');
final _controlInLines = RegExp('[\u0000-\u0008\u000b-\u001f\u007f-\u009f]');

/// Shown as plain text, a summary has no use for these, and a direction
/// override in a name would turn the words around it.
final _marks = RegExp('[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]');

Duration? _seconds(Object? raw) => switch (raw) {
  final int s when s >= 0 => Duration(seconds: s),
  final double s when s >= 0 && s.isFinite => Duration(seconds: s.round()),
  _ => null,
};
