/// What kind of clip it is, from a fixed list so the app can name it in
/// any language and filter by it.
enum ClipKind {
  tutorial,
  lecture,
  review,
  news,
  interview,
  discussion,
  vlog,
  story,
  music,
  documentary,
  other,
}

/// What a named thing is. A fixed list for the same reason as [ClipKind].
enum MentionKind {
  service,
  tool,
  program,
  system,
  repository,
  book,
  website,
  person,
  other,
}

/// Where the clip showed a mention: said aloud, written on the screen, or
/// in the video's description.
enum MentionEvidence { spoken, screen, description }

/// How long a card is: the paragraph, and how many points it lists.
enum CardLength {
  short(sentences: 2, points: 3, outputTokens: 900),
  medium(sentences: 4, points: 5, outputTokens: 1400),
  long(sentences: 7, points: 8, outputTokens: 2200);

  const CardLength({
    required this.sentences,
    required this.points,
    required this.outputTokens,
  });

  final int sentences;
  final int points;

  /// Room for the answer: the card and its JSON, in an Arabic answer
  /// (which takes the most tokens) with mentions.
  final int outputTokens;
}

/// The most of the user's own instructions sent with a card: a page of
/// instructions would crowd out the transcript and could talk the model
/// out of the card's shape.
const cardExtraLimit = 400;

/// One moment worth jumping to.
typedef CardPoint = ({Duration at, String text});

/// A titled chapter, made by the model: marked as such wherever it shows.
typedef CardChapter = ({Duration at, String title});

/// A service, tool, repository, book, site or person the clip named.
final class CardMention {
  const CardMention({
    required this.name,
    required this.kind,
    required this.evidence,
    this.at,
    this.url,
  });

  /// As it was said or written, never translated.
  final String name;
  final MentionKind kind;
  final MentionEvidence evidence;
  final Duration? at;

  /// Only ever one written letter for letter in what was sent: the card's
  /// reader drops any other, whatever the model says.
  final String? url;

  Map<String, Object?> toJson() => {
    'name': name,
    'kind': kind.name,
    'evidence': evidence.name,
    'at': ?at?.inSeconds,
    'url': ?url,
  };

  static CardMention? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    if (name is! String || name.isEmpty) return null;
    return CardMention(
      name: name,
      kind:
          MentionKind.values.asNameMap()['${raw['kind']}'] ?? MentionKind.other,
      evidence:
          MentionEvidence.values.asNameMap()['${raw['evidence']}'] ??
          MentionEvidence.spoken,
      at: _seconds(raw['at']),
      url: raw['url'] is String ? raw['url'] as String : null,
    );
  }
}

/// Which text a card was made from: the transcript's source and language,
/// said under the card ("From the platform transcript (Arabic)").
final class CardBasis {
  const CardBasis({
    required this.source,
    required this.language,
    this.parts = 1,
    this.length,
    this.extra,
    this._screen = false,
  });

  /// The source of a card made from what the clip showed alone: a clip
  /// with no speech, or none written down yet.
  static const fromScreen = 'screen';

  /// The source of a card a linked assistant wrote for a clip with no text
  /// on this computer: nothing to name under it but the assistant.
  static const fromAssistant = 'assistant';

  /// The transcript's own source name (`youtube`, `asr`, `screen`, …), or
  /// [fromAssistant].
  final String source;
  final String language;

  /// How many requests the text took: more than one for a model with a
  /// short context, whose parts were summarised and then joined.
  final int parts;

  /// The length it was asked at; null on a card from before lengths were
  /// kept, or one an assistant wrote.
  final CardLength? length;

  /// The user's own instructions it was asked with, as they were sent.
  final String? extra;

  /// What was written on the clip's screen went with the text, read on
  /// the computer; always so for [fromScreen].
  bool get screen => _screen || source == fromScreen;
  final bool _screen;

  /// Made from what was said, whether or not the screen went with it.
  bool get spoken => source != fromScreen && source != fromAssistant;

  Map<String, Object?> toJson() => {
    'source': source,
    'language': language,
    if (parts > 1) 'parts': parts,
    'length': ?length?.name,
    'extra': ?extra,
    if (screen) 'screen': true,
  };

  static CardBasis? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final source = raw['source'], language = raw['language'];
    if (source is! String || language is! String) return null;
    return CardBasis(
      source: source,
      language: language,
      parts: raw['parts'] is int ? raw['parts'] as int : 1,
      length: CardLength.values.asNameMap()['${raw['length']}'],
      // It may come through the sync folder: no longer than could be sent.
      extra: switch (raw['extra']) {
        final String e when e.isNotEmpty && e.length <= cardExtraLimit => e,
        _ => null,
      },
      screen: raw['screen'] == true,
    );
  }
}

/// A clip's card: a paragraph, its key points with their moments, titled
/// chapters, what kind of clip it is, tags to suggest, and what it named.
/// Kept as the data of an artifact of kind [kind], one per output language.
final class ClipCard {
  const ClipCard({
    required this.summary,
    required this.basis,
    this.points = const [],
    this.chapters = const [],
    this.clipKind = ClipKind.other,
    this.tags = const [],
    this.mentions = const [],
  });

  static const kind = 'card';

  final String summary;
  final List<CardPoint> points;
  final List<CardChapter> chapters;
  final ClipKind clipKind;
  final List<String> tags;
  final List<CardMention> mentions;
  final CardBasis basis;

  ClipCard copyWith({
    String? summary,
    List<CardPoint>? points,
    List<CardChapter>? chapters,
    List<String>? tags,
    List<CardMention>? mentions,
  }) => ClipCard(
    summary: summary ?? this.summary,
    basis: basis,
    points: points ?? this.points,
    chapters: chapters ?? this.chapters,
    clipKind: clipKind,
    tags: tags ?? this.tags,
    mentions: mentions ?? this.mentions,
  );

  Map<String, Object?> toJson() => {
    'summary': summary,
    'points': [
      for (final p in points) {'at': p.at.inSeconds, 'text': p.text},
    ],
    'chapters': [
      for (final c in chapters) {'at': c.at.inSeconds, 'title': c.title},
    ],
    'type': clipKind.name,
    'tags': tags,
    'mentions': [for (final m in mentions) m.toJson()],
    'basis': basis.toJson(),
  };

  /// Null for data that is not a card. A part that cannot be read is left
  /// out, not the whole card: a card from a newer app may add fields.
  static ClipCard? fromJson(Map<String, Object?> data) {
    final summary = data['summary'], basis = CardBasis.fromJson(data['basis']);
    if (summary is! String || basis == null) return null;
    List<Map> list(String k) =>
        data[k] is List ? (data[k] as List).whereType<Map>().toList() : [];
    return ClipCard(
      summary: summary,
      basis: basis,
      points: [
        for (final p in list('points'))
          if ((_seconds(p['at']), p['text']) case (final at?, final String t))
            (at: at, text: t),
      ],
      chapters: [
        for (final c in list('chapters'))
          if ((_seconds(c['at']), c['title']) case (final at?, final String t))
            (at: at, title: t),
      ],
      clipKind:
          ClipKind.values.asNameMap()['${data['type']}'] ?? ClipKind.other,
      tags: [
        if (data['tags'] is List) ...(data['tags'] as List).whereType<String>(),
      ],
      mentions: [for (final m in list('mentions')) ?CardMention.fromJson(m)],
    );
  }
}

Duration? _seconds(Object? raw) => switch (raw) {
  final int s when s >= 0 => Duration(seconds: s),
  final double s when s >= 0 && s.isFinite => Duration(seconds: s.round()),
  _ => null,
};
