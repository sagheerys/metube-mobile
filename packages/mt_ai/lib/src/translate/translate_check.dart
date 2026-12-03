import '../provider/ai_failure.dart';
import '../provider/ai_output.dart';

/// The lines of one answer, in order, checked against what was sent:
/// [count] lines numbered from [first], each once, none empty.
///
/// A model given a long part drifts off the numbering: it merges two lines
/// or skips one. A translation off by one line would show every caption
/// after it at the wrong moment, so such an answer is refused whole and
/// the part is asked again in smaller pieces.
List<String> readTranslatedLines(
  String answer, {
  required int first,
  required int count,
}) {
  final raw = readJsonObject(answer)?['lines'];
  if (raw is! List) {
    throw AiFailure(AiFailureKind.malformed, message: 'No "lines" list.');
  }
  final byNumber = <int, String>{};
  for (final entry in raw) {
    if (entry is! Map) continue;
    final n = entry['n'], t = entry['t'];
    if (n is! int || t is! String) continue;
    final text = stripHidden(t).trim();
    if (text.isEmpty || byNumber.containsKey(n)) {
      throw AiFailure(
        AiFailureKind.malformed,
        message: 'Line $n came back empty or twice.',
      );
    }
    byNumber[n] = text;
  }
  final lines = [for (var n = first; n < first + count; n++) ?byNumber[n]];
  if (lines.length != count || byNumber.length != count) {
    throw AiFailure(
      AiFailureKind.malformed,
      message:
          '${byNumber.length} lines came back for $count sent '
          '(numbers $first to ${first + count - 1}).',
    );
  }
  return lines;
}
