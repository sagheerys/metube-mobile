import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/platform/program_licenses.dart';
import 'package:mt_ui/mt_ui.dart';

/// The licence page owes a notice to what Ember carries beyond its Dart
/// packages: the fonts, the icon shapes, the player and the speech engine.
void main() {
  tearDown(LicenseRegistry.reset);

  test('**the guard**: startup registers every notice', () async {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('registerEmberLicenses();'));

    LicenseRegistry.reset();
    registerEmberLicenses();
    final listed = {
      await for (final entry in LicenseRegistry.licenses) ...entry.packages,
    };
    expect(
      listed,
      containsAll([
        'Tajawal',
        'Noto Kufi Arabic',
        'Material Symbols',
        'Tabler Icons',
        'mpv',
        'whisper.cpp',
      ]),
    );
  });

  test('the player and the speech engine carry their own licences', () {
    final named = {
      for (final entry in emberProgramLicenses)
        for (final package in entry.packages) package: entry,
    };
    final player = named['mpv']!.paragraphs.map((p) => p.text).join('\n');
    expect(player, contains('GNU LESSER GENERAL PUBLIC LICENSE'));
    final speech = named['whisper.cpp']!.paragraphs.map((p) => p.text);
    expect(speech.join('\n'), contains('MIT License'));
  });

  test('both typefaces carry the Open Font License', () {
    final named = {
      for (final entry in mtFontLicenses) entry.packages.single: entry,
    };
    expect(named.keys, {'Tajawal', 'Noto Kufi Arabic'});
    for (final entry in named.values) {
      final text = entry.paragraphs.map((p) => p.text).join('\n');
      expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
    }
  });
}
