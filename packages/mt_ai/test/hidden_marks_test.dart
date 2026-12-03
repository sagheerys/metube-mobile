import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// A model's JSON may carry a hidden mark as an escape, which only turns
/// into the character once decoded, after the raw answer was cleaned.
/// Every string kept from such an answer is cleaned again, and the text a
/// model writes for real (Arabic, emoji, line breaks) is left as it was.
void main() {
  final rlo = String.fromCharCode(0x202E);
  final zeroWidth = String.fromCharCode(0x200B);

  /// The JSON escape for [code], as a model writes it: six characters.
  String escaped(int code) =>
      '${String.fromCharCode(92)}u${code.toRadixString(16).padLeft(4, '0')}';

  /// [value] as JSON, with each `<rlo>`, `<zw>`, `<iso>` and `<bom>` written
  /// as the escape of that mark.
  String json(Object value) =>
      jsonEncode(value)
          .replaceAll('<rlo>', escaped(0x202E))
          .replaceAll('<zw>', escaped(0x200B))
          .replaceAll('<iso>', escaped(0x2066))
          .replaceAll('<bom>', escaped(0xFEFF));

  test('the escapes really decode to the marks', () {
    // Without this, every check below could pass on plain text.
    final raw = jsonDecode(json({'t': 'a<rlo>b<zw>c'})) as Map;
    expect(raw['t'], 'a${rlo}b${zeroWidth}c');
  });

  test('**the guard**: a JSON object has no mark left in any string, '
      'however deep', () {
    final answer = json({
      'tags': ['home<rlo>gpj.exe', 'ba<zw>king'],
      'deep': {
        'list': [
          {'name': '<iso>sale<bom>'},
        ],
      },
      'count': 3,
      'kept': 'خبز 🍞\nline two\tend',
    });
    expect(readJsonObject(answer), {
      'tags': ['homegpj.exe', 'baking'],
      'deep': {
        'list': [
          {'name': 'sale'},
        ],
      },
      'count': 3,
      'kept': 'خبز 🍞\nline two\tend',
    });
  });

  test('**the guard**: translated lines have no mark, and a line that was '
      'only marks is refused as empty', () {
    final lines = readTranslatedLines(
      json({
        'lines': [
          {'n': 1, 't': 'مرحبا<rlo> بكم'},
          {'n': 2, 't': 'second<zw> line'},
        ],
      }),
      first: 1,
      count: 2,
    );
    expect(lines, ['مرحبا بكم', 'second line']);
    expect(
      () => readTranslatedLines(
        json({
          'lines': [
            {'n': 1, 't': '<zw><rlo>'},
          ],
        }),
        first: 1,
        count: 1,
      ),
      throwsA(isA<AiFailure>()),
    );
  });

  test('**the guard**: screen text has no mark, so a link read off the '
      'screen is the link shown', () {
    final lines = readSeen(
      json({
        'lines': [
          {'at': '00:02', 'text': 'example.com/<rlo>gpj.exe'},
          {'at': '00:01', 'text': 'ادعمكم<zw> 👋'},
          {'at': '00:03', 'text': '<zw><iso>'},
        ],
      }),
    )!;
    expect(
      [for (final l in lines) l.text],
      ['ادعمكم 👋', 'example.com/gpj.exe'],
    );
  });

  test('**the guard**: what a model heard, its language and its '
      'translation have no mark', () {
    final heard = readHeard(
      json({
        'language': 'e<zw>n',
        'speech': true,
        'lines': [
          {
            'start': '00:00',
            'text': 'First,<rlo> no phone in bed.',
            'translation': 'أولاً:<zw> لا جوال في السرير.',
          },
        ],
      }),
      canonicalUrl: 'https://www.instagram.com/reel/marks00000/',
      to: 'ar',
      model: 'gemini-test',
      at: DateTime.utc(2026, 12, 4),
    )!;
    expect(heard.said.language, 'en');
    expect(heard.said.segments.single.text, 'First, no phone in bed.');
    expect(heard.translated!.segments.single.text, 'أولاً: لا جوال في السرير.');
  });
}
