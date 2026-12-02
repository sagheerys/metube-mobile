import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The licence page owes a notice to the fonts and icon shapes the app
/// ships with.
void main() {
  test('**the guard**: startup registers the font and icon licences', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('registerMTFontLicenses();'));
    expect(main, contains('registerMTIconLicenses();'));
  });
}
