import 'dart:io';

import 'package:test/test.dart';

import 'support/import_graph.dart';

/// Provider replies are saved as test material in a public repository: no
/// key may ride along. The same patterns run over every fixture, and the
/// check is shown to catch a key when one is there.
final _keyLike = RegExp(
  r'sk-(?!REDACTED)[A-Za-z0-9_\-]{12,}|AIza[0-9A-Za-z_\-]{30,}|gsk_[A-Za-z0-9]{20,}',
);

List<String> keysIn(Directory dir) => [
  for (final f in dir.listSync(recursive: true).whereType<File>())
    if (_keyLike.hasMatch(f.readAsStringSync())) f.path,
];

void main() {
  test('no key in any saved provider reply', () {
    expect(keysIn(Directory('test/fixtures')), isEmpty);
  });

  test('the check finds a key when there is one', () {
    final dir = Directory.systemTemp.createTempSync('mt_ai_keys_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(
      '${dir.path}/leak.json',
    ).writeAsStringSync('{"body": "key sk-live9999zzzz8888yyyy is invalid"}');
    expect(keysIn(dir), hasLength(1));
  });

  test('the companion reaches none of the provider code', () {
    final g = ImportGraph.walk('bin/metube_mcp.dart');
    final provider = Directory('lib/src/provider').absolute.path;
    expect(g.files.where((f) => f.startsWith(provider)), isEmpty);
    expect(g.files.where((f) => f.endsWith('provider.dart')), isEmpty);
  });
}
