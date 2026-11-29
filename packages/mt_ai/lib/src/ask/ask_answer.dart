import '../provider/ai_output.dart' show cleanModelText;
import '../provider/ai_reply.dart' show AiUsage;
import 'ask_models.dart';

/// The most sentences an answer keeps: past this it is no longer an
/// answer to one question.
const _maxSentences = 12;

/// Citations of one clip this close together are one moment: one line
/// of speech often spans two excerpts a second apart.
const _sameMomentSec = 10;

/// A clip code as the excerpts name it (`C3`), standing alone.
final _code = RegExp(r'\bC(\d+)\b');

/// The answer as checked: a citation of an excerpt the model was never
/// shown is dropped, and the sentence with no citation left reads as
/// the model's own knowledge. Citations of one moment are merged, and a
/// clip code the model wrote anyway is replaced with the clip's title:
/// [names] gives each clip's code.
AskAnswer checkedAnswer(
  Object? raw,
  List<AskExcerpt> excerpts, {
  Map<String, String> names = const {},
  required int steps,
  required AiUsage usage,
  required String model,
  required AskStop stop,
  AskTrail? trail,
}) {
  final numbers = <int, int>{};
  final citations = <AskCitation>[];
  final sentences = <AskSentence>[];
  final titles = {
    for (final MapEntry(key: clip, value: code) in names.entries)
      code: excerpts.where((e) => e.clip == clip).firstOrNull?.title,
  };
  String plain(String text) => text.replaceAllMapped(_code, (m) {
    final title = titles[m[0]];
    return title == null || title.isEmpty ? m[0]! : '«$title»';
  });
  for (final item in raw is List ? raw.take(_maxSentences) : const []) {
    if (item is! Map) continue;
    final text = plain(cleanModelText('${item['text'] ?? ''}'));
    if (text.isEmpty) continue;
    final cited = <int>[];
    for (final n in item['evidence'] is List ? item['evidence'] as List : []) {
      if (n is! int || n < 1 || n > excerpts.length) continue;
      final number = numbers.putIfAbsent(n, () {
        final e = excerpts[n - 1];
        final same = citations
            .where(
              (c) =>
                  c.clip == e.clip &&
                  (c.atSec - e.atSec).abs() < _sameMomentSec,
            )
            .firstOrNull;
        if (same != null) return same.number;
        citations.add(
          AskCitation(
            number: citations.length + 1,
            clip: e.clip,
            title: e.title,
            atSec: e.atSec,
            quote: e.text,
          ),
        );
        return citations.length;
      });
      if (!cited.contains(number)) cited.add(number);
    }
    sentences.add(
      AskSentence(text.length > 600 ? text.substring(0, 600) : text, cited),
    );
  }
  return AskAnswer(
    sentences: sentences,
    citations: citations,
    steps: steps,
    usage: usage,
    model: model,
    stop: stop,
    trail: trail,
  );
}
