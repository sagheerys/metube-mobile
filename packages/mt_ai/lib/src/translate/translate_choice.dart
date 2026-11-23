import 'package:mt_transcripts/mt_transcripts.dart';

import '../card/card_prompt.dart' show translationLanguages;

/// The transcript a clip is translated from: the platform's own first,
/// else a machine transcription; never a translation, whose mistakes a
/// second one would only carry further.
Transcript? translationSource(List<Transcript> kept) {
  final open = [
    for (final t in kept)
      if (t.source != Transcript.translation && !t.isEmpty) t,
  ];
  for (final t in open) {
    if (!t.machineMade) return t;
  }
  return open.isEmpty ? null : open.first;
}

/// The languages a clip can be translated into: never one it has a
/// transcript in, which a translation would replace.
List<String> translationTargets(List<Transcript> kept) {
  final have = {for (final t in kept) Transcript.baseLanguage(t.language)};
  return [
    for (final code in translationLanguages)
      if (!have.contains(code)) code,
  ];
}
