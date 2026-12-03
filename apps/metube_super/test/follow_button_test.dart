import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The subscriptions' add button: one glyph, the channel's waves with
/// their plus, so it is never taken for the library's plain plus and is
/// the same size (owner's decision 2026-12-03).
void main() {
  test('**the guard**: following a channel is the waves-with-plus glyph', () {
    final screen = File('lib/features/subscriptions/subscriptions_screen.dart')
        .readAsStringSync();
    expect(screen, contains('icon: MTIcons.subscriptionsAdd,'));
  });
}
