import 'package:flutter/widgets.dart' show Widget;
import 'package:mt_transcripts/mt_transcripts.dart';

/// The transcript to show first: the language the user last picked, in the
/// music player or with the video's subtitle switch, then the app's own
/// language, then English. **One choice for every player** (owner's
/// decision, 2026-11-01): picking English under the music player also
/// turns the video's subtitles to English.
///
/// Null when none of those has words: a transcript in another language is
/// never put in front of the reader unasked (owner's decision 2026-11-04),
/// though a switch or the full transcript still offers it.
Transcript? preferredTranscript(
  List<Transcript> transcripts, {
  required String? chosen,
  required String interface,
}) {
  final spoken = [
    for (final t in transcripts)
      if (!t.isEmpty) t,
  ];
  for (final code in [chosen, interface, 'en']) {
    for (final t in spoken) {
      if (t.language == code) return t;
    }
  }
  return null;
}

/// The language after [current] among the transcripts with words, back to
/// the first after the last, so one tap switches between two.
String nextLanguage(List<Transcript> transcripts, String current) {
  final codes = [
    for (final t in transcripts)
      if (!t.isEmpty) t.language,
  ];
  final at = codes.indexOf(current);
  return codes[(at + 1) % codes.length];
}

/// The language a transcript opens in: the one holding the words searched
/// for; with nothing searched, the one chosen last, else the interface's.
Transcript openingTranscript(
  List<Transcript> transcripts, {
  required String query,
  required String? chosen,
  required String interface,
}) {
  if (query.trim().isEmpty) {
    return preferredTranscript(
          transcripts,
          chosen: chosen,
          interface: interface,
        ) ??
        transcripts.first;
  }
  var best = transcripts.first;
  var bestCount = -1;
  for (final transcript in transcripts) {
    final count = transcriptMatches(transcript, query).length;
    if (count > bestCount) (best, bestCount) = (transcript, count);
  }
  return best;
}

/// The lines of [transcript] holding [query], by their index.
List<int> transcriptMatches(Transcript transcript, String query) => [
  if (query.trim().isNotEmpty)
    for (var i = 0; i < transcript.segments.length; i++)
      if (SearchText.matchRanges(transcript.segments[i].text, query).isNotEmpty)
        i,
];

/// [kept] with [made] in, in place of one in its language, or last.
List<Transcript> withLanguage(List<Transcript> kept, Transcript made) => [
  for (final t in kept) t.language == made.language ? made : t,
  if (!kept.any((t) => t.language == made.language)) made,
];

/// What a transcript sheet shows of translation: "+ Translate" at the end
/// of the languages' row, and the translation under way under it.
typedef TranslateParts = ({Widget action, Widget note});
