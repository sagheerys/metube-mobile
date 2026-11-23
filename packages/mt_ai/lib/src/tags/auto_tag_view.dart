import 'auto_tag_words.dart';

/// What a model read before it put a tag on: the clip's text, or only its
/// title and the like. A clip tagged from its title is tagged once more
/// when its text arrives.
enum AutoTagBasis { title, text }

/// One AI tag on one clip.
final class AutoTag {
  const AutoTag({
    required this.id,
    required this.confidence,
    this.basis = AutoTagBasis.title,
    this.at,
  });

  /// The [AutoTagWord] it is.
  final String id;

  /// From 0 to 1, as the model said.
  final double confidence;
  final AutoTagBasis basis;
  final DateTime? at;

  Map<String, Object?> toJson() => {'c': confidence, 'from': basis.name};

  /// One kept entry, or one from another device, which is untrusted: a
  /// confidence out of range is refused.
  static AutoTag? fromJson(String id, Map<String, Object?>? json, int at) {
    final c = json?['c'];
    if (c is! num || c < 0 || c > 1) return null;
    return AutoTag(
      id: id,
      confidence: c.toDouble(),
      basis: json?['from'] == 'text' ? AutoTagBasis.text : AutoTagBasis.title,
      at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
    );
  }
}

/// **The AI's tags as the library shows them**: only tags still in the
/// list, never one the user took off that clip, and none made before
/// "erase everything AI made".
final class AutoTagView {
  const AutoTagView({this.words = const {}, this.byClip = const {}});

  static const empty = AutoTagView();

  /// The list, by id.
  final Map<String, AutoTagWord> words;

  /// By clip, the surest first.
  final Map<String, List<AutoTag>> byClip;

  bool get isEmpty => byClip.isEmpty;

  List<AutoTag> of(String canonicalUrl) => byClip[canonicalUrl] ?? const [];

  /// The clip's AI tags that are not already among the user's own tags on
  /// it, by name as shown: the user's own tag wins, and the same tag is
  /// never shown twice.
  List<AutoTag> beside(
    String canonicalUrl,
    Iterable<String> own,
    String Function(AutoTagWord word) nameOf,
  ) {
    final mine = {for (final t in own) foldTag(t)};
    return [
      for (final tag in of(canonicalUrl))
        if (words[tag.id] case final w? when !mine.contains(foldTag(nameOf(w))))
          tag,
    ];
  }

  /// How many clips carry each tag, by id.
  Map<String, int> counts() {
    final out = <String, int>{};
    for (final tags in byClip.values) {
      for (final t in tags) {
        out[t.id] = (out[t.id] ?? 0) + 1;
      }
    }
    return out;
  }

  /// The clips carrying [id], for the library's filter.
  List<String> urlsWith(String id) => [
    for (final MapEntry(:key, :value) in byClip.entries)
      if (value.any((t) => t.id == id)) key,
  ];

  /// The tag in the list named [name], by any of its names; null when
  /// none is.
  AutoTagWord? named(String name) {
    final folded = foldTag(name);
    for (final w in words.values) {
      if (foldTag(w.name) == folded ||
          w.aliases.any((a) => foldTag(a) == folded)) {
        return w;
      }
    }
    return null;
  }
}
