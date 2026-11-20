import 'dart:convert';

/// Characters that change how text reads without being seen: direction
/// overrides and isolates, zero-width marks, the byte-order mark, the soft
/// hyphen, and control characters other than line breaks and tabs. A model
/// answer is untrusted text; with these, a tag or a summary could read as
/// something else, or a link could hide where it goes.
final RegExp _hidden = RegExp(
  '[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F'
  '\u00AD\u061C\u200B-\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]',
);

/// A reasoning model that writes its thinking into the answer itself.
final RegExp _thinkBlock = RegExp(
  r'<think(?:ing)?>[\s\S]*?(?:</think(?:ing)?>|$)',
  caseSensitive: false,
);

/// [text] as it may be kept and shown: without hidden characters and
/// without a reasoning model's thinking.
String cleanModelText(String text) =>
    text.replaceAll(_thinkBlock, '').replaceAll(_hidden, '').trim();

/// True when [text] contains a character [cleanModelText] would remove.
bool hasHiddenCharacters(String text) => _hidden.hasMatch(text);

/// The JSON object in a model's answer, read leniently: a small model
/// wraps it in a code fence (gemma3 does, measured on the owner's card) or
/// adds a sentence around it. Null when there is no object to read.
Map<String, Object?>? readJsonObject(String answer) {
  final text = cleanModelText(answer);
  final fenced = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(text);
  for (final candidate in [?fenced?.group(1), text, ?_firstObject(text)]) {
    try {
      final v = jsonDecode(candidate.trim());
      if (v is Map<String, Object?>) return v;
    } on FormatException {
      continue;
    }
  }
  return null;
}

/// The first balanced `{...}` in [text], strings and escapes respected.
String? _firstObject(String text) {
  final start = text.indexOf('{');
  if (start < 0) return null;
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var i = start; i < text.length; i++) {
    final c = text[i];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (c == r'\') {
        escaped = true;
      } else if (c == '"') {
        inString = false;
      }
      continue;
    }
    if (c == '"') {
      inString = true;
    } else if (c == '{') {
      depth++;
    } else if (c == '}' && --depth == 0) {
      return text.substring(start, i + 1);
    }
  }
  return null;
}
