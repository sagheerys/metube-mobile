import 'dart:convert';

import 'package:mt_transcripts/mt_transcripts.dart';

import '../asr/whisper_output.dart';
import '../provider/ai_output.dart';

/// What a model that hears wrote from one clip: what was said, in the
/// language said, and its translation, line for line at the same times.
final class HeardClip {
  const HeardClip({required this.said, this.translated});

  /// Empty when nobody spoke.
  final Transcript said;

  /// Null when the clip was already in the language asked for, or silent.
  final Transcript? translated;

  bool get silent => said.isEmpty;
}

/// How far into the clip [heard] reaches: where its last line starts.
Duration heardReach(HeardClip heard) => heard.said.segments.isEmpty
    ? Duration.zero
    : heard.said.segments.last.start;

/// True when the lines stop well short of a long clip. A model has been
/// seen to write 79 s of a 17-minute clip and call it done, then all of it
/// when asked again (2026-11-24). A clip whose speech really ends early
/// answers short twice, and the second answer is kept as it is.
bool heardLooksCut(HeardClip heard, Duration? length) =>
    length != null &&
    length >= const Duration(minutes: 3) &&
    !heard.silent &&
    heardReach(heard) * 2 < length;

/// The answer's shape, sent with the request so the model is held to it.
/// Each line gives its start only, as the provider's own transcription
/// example does; a line ends where the next begins.
const heardSchema = <String, Object?>{
  'type': 'object',
  'properties': {
    'language': {'type': 'string'},
    'speech': {'type': 'boolean'},
    'lines': {
      'type': 'array',
      'items': {
        'type': 'object',
        'properties': {
          'start': {'type': 'string'},
          'text': {'type': 'string'},
          'translation': {'type': 'string'},
        },
        'required': ['start', 'text', 'translation'],
      },
    },
  },
  'required': ['language', 'speech', 'lines'],
};

/// The longest a last line is taken to run when the clip's length is not
/// known: about one spoken sentence.
const _lastLine = Duration(seconds: 5);

/// [answer], the model's JSON, as transcripts of [canonicalUrl]; null for
/// an answer that is not that JSON. [to] is the language asked for, and
/// [length] the clip's, when known, so no line runs past its end.
HeardClip? readHeard(
  String answer, {
  required String canonicalUrl,
  required String to,
  required String model,
  required DateTime at,
  Duration? length,
}) {
  final Object? json;
  try {
    json = stripHiddenDeep(jsonDecode(_unfenced(answer)));
  } on FormatException {
    return null;
  }
  if (json is! Map) return null;
  final lines = json['lines'];
  if (lines is! List) return null;
  final spoken = Transcript.baseLanguage('${json['language'] ?? ''}');
  final found = <(Duration, String, String)>[];
  for (final line in lines) {
    if (line is! Map) continue;
    final start = readMoment(line['start']);
    final text = '${line['text'] ?? ''}'.trim();
    if (start == null || text.isEmpty) continue;
    found.add((start, text, '${line['translation'] ?? ''}'.trim()));
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));

  List<TranscriptSegment> timed(
    String Function((Duration, String, String)) of,
  ) => [
    for (final (i, line) in found.indexed)
      TranscriptSegment(
        start: line.$1,
        end: _endOf(found, i, length),
        text: of(line),
      ),
  ];

  var said = json['speech'] == false
      ? <TranscriptSegment>[]
      : timed((l) => l.$2);
  said = cleanSpeech(said);
  if (onlySignOffs(said)) said = const [];
  final language = spoken.isEmpty ? to : spoken;
  Transcript transcript(
    String lang,
    String source,
    List<TranscriptSegment> segments, {
    String? from,
  }) => Transcript(
    canonicalUrl: canonicalUrl,
    language: lang,
    source: source,
    fetchedAt: at.toUtc(),
    segments: segments,
    reader: SubtitleParser.version,
    model: model,
    from: from,
    approxTiming: true,
  );

  final heard = transcript(language, Transcript.speech, said);
  if (said.isEmpty || language == Transcript.baseLanguage(to)) {
    return HeardClip(said: heard);
  }
  // Only the lines kept as speech are translated; a translation the model
  // left empty keeps the line as said rather than leaving a gap.
  final kept = {for (final s in said) s.start};
  final translated = [
    for (final (i, line) in found.indexed)
      if (kept.contains(line.$1))
        TranscriptSegment(
          start: line.$1,
          end: _endOf(found, i, length),
          text: line.$3.isEmpty ? line.$2 : line.$3,
        ),
  ];
  return HeardClip(
    said: heard,
    translated: transcript(
      Transcript.baseLanguage(to),
      Transcript.translation,
      cleanSpeech(translated),
      from: language,
    ),
  );
}

/// A line runs to the next line's start; the last to the clip's end, or
/// [_lastLine] past its start when the end is not known.
Duration _endOf(
  List<(Duration, String, String)> lines,
  int i,
  Duration? length,
) {
  final start = lines[i].$1;
  if (i + 1 < lines.length && lines[i + 1].$1 > start) return lines[i + 1].$1;
  final guess = start + _lastLine;
  if (length == null || length <= start) return guess;
  return length < guess ? length : guess;
}

/// A moment as models write it: `MM:SS`, `H:MM:SS`, either with a decimal
/// part, or a plain number of seconds. Null for anything else.
Duration? readMoment(Object? raw) {
  if (raw is num) {
    return raw < 0 ? null : Duration(milliseconds: (raw * 1000).round());
  }
  final text = '${raw ?? ''}'.trim();
  final parts = text.split(':');
  if (parts.length > 3 || text.isEmpty) return null;
  var seconds = 0.0;
  for (final part in parts) {
    final v = double.tryParse(part);
    if (v == null || v < 0) return null;
    seconds = seconds * 60 + v;
  }
  return Duration(milliseconds: (seconds * 1000).round());
}

/// An answer some models wrap in a Markdown code fence despite the schema.
String _unfenced(String answer) {
  final t = answer.trim();
  final fence = RegExp(r'^```(?:json)?\s*([\s\S]*?)\s*```$').firstMatch(t);
  return fence?.group(1) ?? t;
}
