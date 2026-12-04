import 'dart:convert';

import '../text/hidden_characters.dart';

/// The set [cleanModelText] removes; see [hiddenCharacters].
final RegExp _hidden = hiddenCharacters;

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

/// [text] without the hidden characters, and nothing else changed: no trim,
/// no thinking removed. For a string decoded from a model's JSON, where an
/// escape such as `\u202e` only becomes the character once decoded, after
/// [cleanModelText] ran over the raw answer.
String stripHidden(String text) => text.replaceAll(_hidden, '');

/// [value], decoded JSON, with [stripHidden] applied to every string in it,
/// however deep.
Object? stripHiddenDeep(Object? value) => switch (value) {
  final String s => stripHidden(s),
  final List<Object?> l => [for (final v in l) stripHiddenDeep(v)],
  final Map<String, Object?> m => {
    for (final e in m.entries) e.key: stripHiddenDeep(e.value),
  },
  _ => value,
};

/// The JSON object in a model's answer, read leniently: a small model wraps it
/// in a code fence (gemma3 does, measured on a local graphics card) or adds a
/// sentence around it. Null when there is no object to read.
Map<String, Object?>? readJsonObject(String answer) {
  final text = cleanModelText(answer);
  final fenced = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(text);
  for (final candidate in [?fenced?.group(1), text, ?_firstObject(text)]) {
    try {
      final v = jsonDecode(candidate.trim());
      if (v is Map<String, Object?>) {
        return stripHiddenDeep(v) as Map<String, Object?>;
      }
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
