import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The family app has no AI: it neither depends on the AI package nor
/// reads the AI's tags, so nothing a model made on another device ever
/// shows in it.
void main() {
  test('**the guard**: Lite has no AI, and sees none of its tags', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('mt_ai')));
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in sources) {
      final text = file.readAsStringSync();
      for (final word in ['mt_ai', 'AutoTagKeys', 'auto_tags_']) {
        expect(text, isNot(contains(word)), reason: '${file.path}: $word');
      }
    }
  });
}
