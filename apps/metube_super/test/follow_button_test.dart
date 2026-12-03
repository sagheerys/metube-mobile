import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The subscriptions' add button: a plus with the channel glyph, so it is
/// never taken for the library's plain plus (owner's decision 2026-12-03).
void main() {
  test('**the guard**: following a channel is a plus with the channel '
      'glyph', () {
    final screen = File('lib/features/subscriptions/subscriptions_screen.dart')
        .readAsStringSync();
    expect(screen, contains('icon: MTIcons.subscriptions,'));
    expect(screen, contains('adds: true,'));
  });
}
