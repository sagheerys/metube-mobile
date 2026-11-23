import 'package:mt_transcripts/offline.dart' show SearchText, TranscriptIndex;

import 'clip_card.dart';

/// Where in a card the searched words were found.
enum CardHitPlace { point, summary }

/// One clip whose card holds the searched words: the key point that holds
/// them, with its moment, or else the paragraph.
final class CardHit {
  const CardHit({
    required this.canonicalUrl,
    required this.place,
    required this.text,
    this.at,
  });

  final String canonicalUrl;
  final CardHitPlace place;

  /// The point, or the paragraph, as the card wrote it.
  final String text;

  /// The point's moment; null for the paragraph.
  final Duration? at;
}

/// A name the clips mentioned, and where: one entry for every clip that
/// named it, each at its first moment there.
final class MentionHit {
  const MentionHit({
    required this.name,
    required this.kind,
    required this.clips,
  });

  /// As the first card to name it wrote it.
  final String name;
  final MentionKind kind;

  /// The clips that named it, each with its moment when the card gave one.
  final List<({String canonicalUrl, Duration? at})> clips;
}

/// The clips whose cards hold every word of [query], at most one hit each:
/// a key point first, since it has a moment to play from, else the
/// paragraph. Folded as the transcripts are searched, so a word typed
/// without a hamza finds one written with it. In the order of [cards].
List<CardHit> searchCards(Map<String, ClipCard> cards, String query) {
  final words = _wordsOf(query);
  if (words == null) return const [];
  bool has(String text) {
    final folded = SearchText.fold(text);
    return words.every(folded.contains);
  }

  return [
    for (final MapEntry(key: url, value: card) in cards.entries)
      if (card.points.where((p) => has(p.text)).firstOrNull case final p?)
        CardHit(
          canonicalUrl: url,
          place: CardHitPlace.point,
          text: p.text,
          at: p.at,
        )
      else if (has(card.summary))
        CardHit(
          canonicalUrl: url,
          place: CardHitPlace.summary,
          text: card.summary,
        ),
  ];
}

/// The names in the clips' cards that hold every word of [query], each
/// once however many clips named it, those named most first.
List<MentionHit> searchMentions(Map<String, ClipCard> cards, String query) {
  final words = _wordsOf(query);
  if (words == null) return const [];
  final byName = <String, MentionHit>{};
  for (final MapEntry(key: url, value: card) in cards.entries) {
    for (final m in card.mentions) {
      final folded = SearchText.fold(m.name);
      if (!words.every(folded.contains)) continue;
      final hit = byName[folded] ??= MentionHit(
        name: m.name,
        kind: m.kind,
        clips: [],
      );
      // A clip that names it twice is listed once, at the first.
      if (!hit.clips.any((c) => c.canonicalUrl == url)) {
        hit.clips.add((canonicalUrl: url, at: m.at));
      }
    }
  }
  return byName.values.toList()
    ..sort((a, b) => b.clips.length.compareTo(a.clips.length));
}

/// The query's words, or null when it is too short to search for.
List<String>? _wordsOf(String query) {
  final phrase = query.trim();
  if (phrase.length < TranscriptIndex.minQueryLength) return null;
  final words = SearchText.wordsOf(phrase);
  return words.isEmpty ? null : words;
}
