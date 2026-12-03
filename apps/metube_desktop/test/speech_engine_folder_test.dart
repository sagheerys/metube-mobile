import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/speech/speech_files.dart';

/// The transcription engine loads its parts from its own folder by name,
/// so the folder must hold the pinned files and nothing else.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_engine_'));
  tearDown(() => dir.deleteSync(recursive: true));

  const pinned = ['whisper-cli.exe', 'ggml.dll'];

  test('the pinned files alone pass, whatever the case of their names', () {
    File('${dir.path}/whisper-cli.exe').writeAsStringSync('x');
    File('${dir.path}/GGML.dll').writeAsStringSync('x');
    expect(holdsOnly(dir, pinned), isTrue);
  });

  test('**the guard**: a library added beside the engine fails the check, '
      'so the engine is fetched again before it can load it', () {
    for (final name in pinned) {
      File('${dir.path}/$name').writeAsStringSync('x');
    }
    File('${dir.path}/ggml-evil.dll').writeAsStringSync('x');
    expect(holdsOnly(dir, pinned), isFalse);
  });

  test('a folder inside it fails the check too', () {
    for (final name in pinned) {
      File('${dir.path}/$name').writeAsStringSync('x');
    }
    Directory('${dir.path}/plugins').createSync();
    expect(holdsOnly(dir, pinned), isFalse);
  });
}
