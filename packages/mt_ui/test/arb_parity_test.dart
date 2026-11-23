import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// **The two-language parity guard.**
///
/// Every interface string is written into `app_en.arb` and `app_ar.arb`
/// **together, in the same batch**. That used to be a written rule that
/// could be forgotten; this makes it a test that **fails** when a key is
/// missing from either file, when its placeholders differ, or when it is
/// left untranslated.
///
/// It is never disabled or bypassed: a one-legged key means an English
/// string shown to an Arabic-speaking family member, or an
/// `undefined_getter` crash at build time.
void main() {
  final dir = Directory('lib/src/l10n');

  Map<String, dynamic> load(String name) {
    final file = File('${dir.path}/$name');
    expect(file.existsSync(), isTrue, reason: 'ملف الترجمة مفقود: $name');
    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }

  /// The string keys only, without `@@locale` and without the `@key`
  /// metadata blocks.
  Set<String> messageKeys(Map<String, dynamic> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toSet();

  /// Placeholder names inside the text: `{percent}`, `{count}`. Plural
  /// forms are picked up from their branches so the two files match.
  Set<String> placeholdersOf(String value) =>
      RegExp(r'\{(\w+)\}').allMatches(value).map((m) => m.group(1)!).toSet();

  late Map<String, dynamic> en;
  late Map<String, dynamic> ar;

  setUpAll(() {
    en = load('app_en.arb');
    ar = load('app_ar.arb');
  });

  test('the key sets are identical in both files', () {
    final enKeys = messageKeys(en);
    final arKeys = messageKeys(ar);
    expect(
      enKeys.difference(arKeys).toList()..sort(),
      isEmpty,
      reason: 'مفاتيح في الإنجليزية بلا مقابل عربي',
    );
    expect(
      arKeys.difference(enKeys).toList()..sort(),
      isEmpty,
      reason: 'مفاتيح في العربية بلا مقابل إنجليزي',
    );
  });

  test('no empty text in either language', () {
    for (final MapEntry(:key, :value) in {...en, ...ar}.entries) {
      if (key.startsWith('@')) continue;
      expect(en[key], isNotNull, reason: 'قيمة إنجليزية مفقودة: $key');
      expect(ar[key], isNotNull, reason: 'قيمة عربية مفقودة: $key');
      expect((en[key] as String).trim(), isNotEmpty, reason: 'EN فارغ: $key');
      expect((ar[key] as String).trim(), isNotEmpty, reason: 'AR فارغ: $key');
      expect(value, isNotNull);
    }
  });

  test("every key's placeholders match across the two languages", () {
    for (final key in messageKeys(en)) {
      if (!ar.containsKey(key)) continue; // covered by the first test
      expect(
        placeholdersOf(ar[key] as String),
        placeholdersOf(en[key] as String),
        reason:
            'معاملات مختلفة في المفتاح "$key" — '
            'EN: ${en[key]} · AR: ${ar[key]}',
      );
    }
  });

  /// **The metadata block is required in the template (`app_en.arb`)
  /// only**, verified against `gen-l10n`'s actual behaviour rather than
  /// assumed: `resultsFound` is a plural in both languages with its block
  /// in English alone, and generation passes. Requiring it in Arabic too
  /// used to fail the test on **healthy** files.
  test('every plural key has an @ block in the English template', () {
    for (final key in messageKeys(en)) {
      final isPlural =
          (en[key] as String).contains(', plural,') ||
          ((ar[key] as String?) ?? '').contains(', plural,');
      if (!isPlural) continue;
      expect(
        en['@$key'],
        isNotNull,
        reason:
            'صيغة جمع بلا كتلة @$key في app_en.arb — '
            'gen-l10n لن يعرف نوع المعامل',
      );
    }
  });

  /// An Arabic letter glued to a Latin word (the "and" letter before
  /// "Ember") is laid out after that word, so it reads as one more Latin
  /// letter ("Emberg"). Arabic text keeps a space or a whole word before
  /// any Latin name.
  test('no Arabic letter is glued to a Latin word', () {
    final glued = RegExp(r'[\u0600-\u06FF][A-Za-z]');
    final bad = [
      for (final key in messageKeys(ar))
        if (glued.hasMatch(ar[key] as String)) key,
    ];
    expect(bad, isEmpty, reason: 'حرف عربي ملتصق بكلمة لاتينية');
  });

  /// **The licence guard** (open-sourcing, 2026-09-09).
  ///
  /// The About screen used to say "all rights reserved", which is the
  /// literal opposite of GPL-3.0: the licence grants copying, modification
  /// and redistribution, and that sentence forbids them. Any return of that
  /// claim in any string fails here.
  test('no all rights reserved claim to contradict the GPL', () {
    for (final name in ['app_en.arb', 'app_ar.arb']) {
      final values = load(name).entries
          .where((e) => !e.key.startsWith('@'))
          .map((e) => e.value.toString().toLowerCase());
      for (final v in values) {
        expect(
          v.contains('all rights reserved'),
          isFalse,
          reason: 'نصّ يناقض GPL في $name',
        );
        expect(
          v.contains('جميع الحقوق محفوظة'),
          isFalse,
          reason: 'نصّ يناقض GPL في $name',
        );
      }
    }
  });

  /// The licence expects the user to find its name and the warranty
  /// disclaimer **inside the program**.
  test('the licence strings are present, and name it', () {
    for (final name in ['app_en.arb', 'app_ar.arb']) {
      final arb = load(name);
      expect(
        arb['licensedUnder'].toString(),
        contains('GPL-3.0'),
        reason: name,
      );
      expect(arb['copyright'].toString(), contains('2026'), reason: name);
      expect(arb['notAffiliated'].toString(), contains('MeTube'), reason: name);
      expect(arb['noWarranty'], isNotNull, reason: name);
    }
  });

  // The generated method takes its arguments in the order the @ block
  // declares them. Two of one type declared out of the text's order swap
  // silently: the compiler cannot tell, and the screen shows each number
  // in the other's place.
  test('two placeholders of one type are declared in the order the English '
      'text uses them', () {
    for (final key in messageKeys(en)) {
      final meta = en['@$key'];
      if (meta is! Map) continue;
      final declared = (meta['placeholders'] as Map? ?? const {})
          .cast<String, dynamic>();
      final types = <String, List<String>>{};
      for (final MapEntry(key: name, :value) in declared.entries) {
        final type = (value as Map?)?['type']?.toString() ?? 'Object';
        (types[type] ??= []).add(name);
      }
      final text = en[key].toString();
      for (final names in types.values.where((n) => n.length > 1)) {
        final used = <String>{
          for (final m in RegExp(r'\{(\w+)[,}]').allMatches(text))
            if (names.contains(m.group(1))) m.group(1)!,
        };
        expect(names, used.toList(), reason: key);
      }
    }
  });
}
