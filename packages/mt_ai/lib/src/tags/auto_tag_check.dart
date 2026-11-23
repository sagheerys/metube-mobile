import '../provider/ai_failure.dart';
import '../provider/ai_output.dart';
import 'auto_tag_view.dart';
import 'auto_tag_words.dart';

/// Round one's answer: the names as the app would take them typed, in the
/// model's order, a name written twice kept once.
List<String> readVocab(String answer) {
  final raw = readJsonObject(answer)?['tags'];
  if (raw is! List) {
    throw AiFailure(AiFailureKind.malformed, message: 'No "tags" list.');
  }
  final seen = <String>{};
  return [
    for (final t in raw)
      if (autoTagName(t) case final name? when seen.add(foldTag(name))) name,
  ];
}

/// What one clip was given, checked.
final class AutoTagPick {
  const AutoTagPick({this.tags = const [], this.newName});

  /// From the list, each sure enough, the surest first, at most
  /// [autoTagsPerClip].
  final List<AutoTag> tags;

  /// A tag the list did not have, when one was allowed and named.
  final String? newName;
}

/// Round two's answer, by the clip's number from 1. **Only tags of the
/// list** ([byName], folded name to id) are taken, each at least
/// [autoTagMinConfidence], at most [autoTagsPerClip] a clip: whatever a
/// title written to steer the model asks for, nothing outside the list
/// and nothing past the cap is put on.
///
/// An answer not in the shape asked for is refused whole, so half of it is
/// never kept. A clip it does not answer is left out, to be asked again.
Map<int, AutoTagPick> readAssign(
  String answer, {
  required int count,
  required Map<String, String> byName,
  required bool allowNew,
  required AutoTagBasis basis,
}) {
  AiFailure bad(String why) => AiFailure(AiFailureKind.malformed, message: why);
  final clips = readJsonObject(answer)?['clips'];
  if (clips is! List) throw bad('No "clips" list.');
  final out = <int, AutoTagPick>{};
  for (final entry in clips) {
    if (entry is! Map) throw bad('A clip is not an object.');
    final n = entry['n'];
    if (n is! int || n < 1 || n > count) throw bad('A clip number is off.');
    if (out.containsKey(n)) throw bad('Clip $n is answered twice.');
    final tags = entry['tags'];
    if (tags is! List) throw bad('Clip $n has no "tags" list.');
    final picked = <String, AutoTag>{};
    for (final t in tags) {
      if (t is! Map || t['tag'] is! String || t['confidence'] is! num) {
        throw bad('A tag of clip $n is not in the shape asked for.');
      }
      final id = byName[foldTag(t['tag'] as String)];
      final c = (t['confidence'] as num).toDouble();
      if (id == null || c < autoTagMinConfidence || c > 1) continue;
      if ((picked[id]?.confidence ?? -1) >= c) continue;
      picked[id] = AutoTag(id: id, confidence: c, basis: basis);
    }
    final named = allowNew ? autoTagName(entry['new']) : null;
    // A "new" tag the list already has, spelled another way, is that tag.
    final known = named == null ? null : byName[foldTag(named)];
    if (known != null && !picked.containsKey(known)) {
      picked[known] = AutoTag(
        id: known,
        confidence: autoTagMinConfidence,
        basis: basis,
      );
    }
    final sorted = picked.values.toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    out[n] = AutoTagPick(
      tags: sorted.take(autoTagsPerClip).toList(),
      newName: known == null && sorted.isEmpty ? named : null,
    );
  }
  return out;
}
