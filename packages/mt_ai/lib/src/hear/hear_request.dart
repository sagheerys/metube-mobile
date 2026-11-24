import '../card/card_prompt.dart' show languageName;
import '../provider/ai_reply.dart' show AiUsage;

/// What a clip file is, by its name, for the provider: `video` or `audio`
/// and its MIME type. Null for a container the provider does not read.
({String kind, String mime})? hearingFormat(String fileName) {
  final ext = fileName.toLowerCase().split('.').last;
  return switch (ext) {
    'mp4' || 'm4v' => (kind: 'video', mime: 'video/mp4'),
    'webm' => (kind: 'video', mime: 'video/webm'),
    'mov' => (kind: 'video', mime: 'video/mov'),
    '3gp' => (kind: 'video', mime: 'video/3gpp'),
    'm4a' => (kind: 'audio', mime: 'audio/m4a'),
    'mp3' => (kind: 'audio', mime: 'audio/mp3'),
    'aac' => (kind: 'audio', mime: 'audio/aac'),
    'ogg' || 'oga' => (kind: 'audio', mime: 'audio/ogg'),
    'opus' => (kind: 'audio', mime: 'audio/opus'),
    'wav' => (kind: 'audio', mime: 'audio/wav'),
    'flac' => (kind: 'audio', mime: 'audio/flac'),
    _ => null,
  };
}

/// The instructions: one request writes down what is said and translates
/// it, so the two share their times and a cut connection cannot leave one
/// without the other.
String hearingInstructions(String to) => [
  'You write down what is said in a short video, and translate it.',
  '',
  'Rules:',
  '1. Listen to the speech. Write each spoken sentence as said, in the '
      'language spoken, with the moment it starts as MM:SS.',
  '2. Translate each sentence into ${languageName(to)}. If the speech '
      'is already in that language, repeat it as the translation.',
  '3. Song lyrics, sound effects and background noise are not speech. '
      'Never describe sounds and never invent words.',
  '4. If nobody speaks, answer with "speech": false and no lines.',
  '5. "language" is the code of the language spoken, such as en or ar.',
  '6. Keep names, numbers, code and web addresses as they are said.',
].join('\n');

/// The answer's text, from an interaction's model output steps.
String interactionText(Map<String, Object?> body) => [
  for (final step in (body['steps'] as List?) ?? const [])
    if (step is Map && step['type'] == 'model_output')
      for (final c in (step['content'] as List?) ?? const [])
        if (c is Map && c['type'] == 'text') '${c['text'] ?? ''}',
].join();

/// The model that answered, else the one [asked].
String interactionModel(Map<String, Object?> body, String asked) =>
    switch (body['model']) {
      final String m when m.isNotEmpty => m,
      _ => asked,
    };

/// An interaction's counts; thinking is paid as output.
AiUsage interactionUsage(Object? raw) => raw is Map
    ? AiUsage(
        input: (raw['total_input_tokens'] as num?)?.toInt() ?? 0,
        output:
            ((raw['total_output_tokens'] as num?)?.toInt() ?? 0) +
            ((raw['total_thought_tokens'] as num?)?.toInt() ?? 0),
        thinking: (raw['total_thought_tokens'] as num?)?.toInt() ?? 0,
      )
    : const AiUsage();
