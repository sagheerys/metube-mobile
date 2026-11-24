/// A provider's API key, held so that it cannot leak by being printed.
///
/// Turning it into text gives stars, so a key that reaches an exception
/// message, a log line or a debug print shows nothing. The value is read
/// only where a request header is built, through [reveal].
final class AiSecret {
  AiSecret(String value) : _value = cleanPastedKey(value);

  final String _value;

  bool get isEmpty => _value.isEmpty;

  /// The key itself, for the one header that carries it.
  String reveal() => _value;

  @override
  String toString() => '****';

  @override
  bool operator ==(Object other) => other is AiSecret && other._value == _value;

  @override
  int get hashCode => _value.hashCode;
}

/// [raw] as a key, with what pasting tends to add around one: spaces and
/// line breaks, quotes, and a leading `Bearer ` copied from a curl line.
String cleanPastedKey(String raw) {
  var k = raw.trim();
  if (k.length >= 2 &&
      (k.startsWith('"') && k.endsWith('"') ||
          k.startsWith("'") && k.endsWith("'"))) {
    k = k.substring(1, k.length - 1).trim();
  }
  k = k.replaceFirst(RegExp(r'^bearer\s+', caseSensitive: false), '');
  return k.replaceAll(RegExp(r'\s'), '');
}

/// The patterns of provider keys and the headers that carry them. A key is
/// removed from text when it is written anywhere a person or a log can see
/// it: a provider may quote part of the key back in its error message.
final List<RegExp> _keyPatterns = [
  // OpenAI, Anthropic (sk-ant-), DeepSeek, OpenRouter (sk-or-).
  RegExp(r'\bsk-[A-Za-z0-9_\-]{8,}'),
  // Google (Gemini): the older keys, and AI Studio's new ones.
  RegExp(r'\bAIza[0-9A-Za-z_\-]{20,}'),
  RegExp(r'\bAQ\.[0-9A-Za-z_\-]{20,}'),
  // Groq.
  RegExp(r'\bgsk_[A-Za-z0-9]{16,}'),
  // A key some providers echo back half-hidden.
  RegExp(r'\*{3,}[A-Za-z0-9]{2,8}\b'),
];

final RegExp _keyHeader = RegExp(
  r'''((?:x-api-key|x-goog-api-key|api-key|authorization)["']?\s*[:=]\s*["']?)'''
  r'''(?:bearer\s+)?[^\s,;}"')\]]+''',
  caseSensitive: false,
);

final RegExp _keyInQuery = RegExp(
  r'([?&](?:key|api_key|apikey|access_token)=)[^&\s#"]+',
  caseSensitive: false,
);

/// [text] with every provider key in it replaced by stars, whether it is
/// [known] or only looks like one.
String scrubKeys(String text, {AiSecret? known}) {
  var t = text;
  final k = known?.reveal() ?? '';
  if (k.length >= 4) t = t.replaceAll(k, '****');
  t = t.replaceAllMapped(_keyHeader, (m) => '${m[1]}****');
  t = t.replaceAllMapped(_keyInQuery, (m) => '${m[1]}****');
  for (final p in _keyPatterns) {
    t = t.replaceAll(p, '****');
  }
  return t;
}
