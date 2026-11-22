import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// Ember polls the inboxes from another process. A request it reads there
/// must be whole: an empty one is taken for nothing and deleted, and the
/// assistant waits for an answer that never comes.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mt_ai_whole_'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// Reads [path] over and over until [stop] exists; returns how many
  /// times it found the file there but not whole.
  Future<int> watch(String path, String stop) => Isolate.run(() {
    var broken = 0;
    while (!File(stop).existsSync()) {
      final file = File(path);
      try {
        if (!file.existsSync()) continue;
        final raw = jsonDecode(file.readAsStringSync());
        if (raw is! Map || raw['clip'] == null) broken++;
      } on FormatException {
        broken++;
      } on FileSystemException {
        // Moved or deleted between the two calls: not a half request.
      }
    }
    return broken;
  });

  Future<void> deleteSoon(File f) async {
    for (var i = 0; i < 20; i++) {
      try {
        if (f.existsSync()) f.deleteSync();
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }
  }

  const clip = 'c_7f58dfdadc54738a';

  test('**the guard**: a request is never seen empty or half '
      'written', () async {
    final prepare = PrepareFiles(dir);
    final looks = LookFiles(dir);
    final stop = '${dir.path}/stop';
    final seen = [
      watch(prepare.requestOf(clip).path, stop),
      watch(looks.requestOf(clip).path, stop),
    ];
    for (var i = 0; i < 300; i++) {
      final now = DateTime.now().toUtc();
      await prepare.request(clip, now);
      await looks.request(clip, 0, 5000, now);
      await deleteSoon(prepare.requestOf(clip));
      await deleteSoon(looks.requestOf(clip));
    }
    File(stop).writeAsStringSync('');
    expect(await Future.wait(seen), [0, 0]);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('no side file is left beside the inboxes', () async {
    await PrepareFiles(dir).request(clip, DateTime.now().toUtc());
    await LookFiles(dir).request(clip, 0, 5000, DateTime.now().toUtc());
    final link = Directory('${dir.path}/link');
    expect([
      for (final e in link.listSync(recursive: true))
        if (e.path.endsWith('.part')) e.path,
    ], isEmpty);
  });
}
