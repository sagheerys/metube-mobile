import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The family's app asks nothing of its users: the question for a star on
/// GitHub is for MeTube Super and MeTube Ember alone.
void main() {
  test('**the guard**: Lite never asks for a star', () {
    final hits = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final text = file.readAsStringSync();
      if (text.contains('StarAsk') || text.contains('showMTStarAskSheet')) {
        hits.add(file.path);
      }
    }
    expect(hits, isEmpty);
  });
}
