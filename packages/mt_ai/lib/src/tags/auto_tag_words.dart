import 'package:mt_transcripts/mt_transcripts.dart' show SearchText;

import '../provider/ai_output.dart';

/// The tags every library starts from, by a key that never changes. The
/// app shows each in the interface's language; the key is what is kept,
/// so the tag follows the language when it changes.
const starterTags = [
  'education',
  'programming',
  'ai',
  'tech',
  'music',
  'religion',
  'cooking',
  'sports',
  'kids',
  'news',
  'entertainment',
  'travel',
  'health',
  'business',
  'science',
  'history',
  'languages',
  'gaming',
  'cars',
  'documentary',
];

/// The most tags a library's list holds.
const autoTagVocabMax = 30;

/// The most AI tags one clip carries.
const autoTagsPerClip = 3;

/// Below this, a tag is not put on: a clip with a vague title and no text
/// is better left without one than given a guess.
const autoTagMinConfidence = 0.6;

/// As long as a tag the user types may be.
const autoTagMaxLength = 24;

/// One tag in the AI's list.
final class AutoTagWord {
  const AutoTagWord({
    required this.id,
    required this.name,
    this.aliases = const [],
    this.starter,
  });

  /// `s:<key>` for a starter tag, `w:<folded name>` for one the model
  /// named: two devices naming the same tag land on the same id.
  final String id;

  /// The name as kept. A starter tag is shown in the interface's language
  /// instead, until the user renames it.
  final String name;

  /// Older names, after a rename, so an answer that still uses one lands
  /// on this tag.
  final List<String> aliases;

  /// The [starterTags] key, for a starter tag not renamed.
  final String? starter;

  static String starterId(String key) => 's:$key';

  static String wordId(String name) => 'w:${foldTag(name)}';

  Map<String, Object?> toJson() => {
    'name': name,
    if (aliases.isNotEmpty) 'aliases': aliases,
    'starter': ?starter,
  };

  /// One entry as kept or as it came from another device by sync, which is
  /// untrusted: a name that is not one a user could type is refused.
  static AutoTagWord? fromJson(String id, Map<String, Object?>? json) {
    if (json == null || !(id.startsWith('s:') || id.startsWith('w:'))) {
      return null;
    }
    final name = autoTagName(json['name']);
    if (name == null) return null;
    final starter = json['starter'];
    return AutoTagWord(
      id: id,
      name: name,
      aliases: [
        if (json['aliases'] case final List list)
          for (final a in list) ?autoTagName(a),
      ],
      starter: starter is String && starterTags.contains(starter)
          ? starter
          : null,
    );
  }
}

/// A tag as one form to compare by: a name written with a hamza or
/// without one, in capitals or not, is one tag.
String foldTag(String name) => SearchText.fold(name).trim();

/// [raw] as a tag name the app would take typed: one to three words,
/// short, without hidden characters; null otherwise.
String? autoTagName(Object? raw) {
  if (raw is! String) return null;
  final name = cleanModelText(raw).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (name.isEmpty || name.length > autoTagMaxLength) return null;
  if (name.split(' ').length > 3 || foldTag(name).isEmpty) return null;
  if (RegExp(r'[<>{}\[\]`#]').hasMatch(name)) return null;
  return name;
}
