import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The add button folds to its icon while a list is read downwards; the
/// folding itself is tested where the button lives.
void main() {
  test('**the guard**: the shell lets the add button hear its pages '
      'scroll', () {
    final shell = File('lib/features/shell/shell_screen.dart')
        .readAsStringSync();
    expect(shell, contains('_fabShrink.watch(widget.navigationShell)'));
    expect(shell, contains('shrink: _fabShrink'));
    expect(shell, contains('_fabShrink.dispose()'));
  });
}
