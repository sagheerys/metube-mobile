import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

void main() {
  late LibraryFixture f;
  late SaveRequests requests;
  final now = DateTime.utc(2026, 11, 19, 9);
  final backups = clipIdFor(backupsUrl);
  final bread = clipIdFor(sourdoughUrl);
  final secret = clipIdFor(privateUrl);

  /// The sample library shared again, with saving allowed or not.
  Future<void> share({required bool save}) async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(writtenAt: now, save: save, clips: old.clips),
    );
  }

  LibraryTools tools() => LibraryTools(LinkedLibrary(f.dir), clock: () => now);

  setUp(() async {
    f = await sampleLibrary();
    requests = SaveRequests(f.dir);
    await share(save: true);
  });
  tearDown(() => f.dispose());

  test('with saving off, nothing is written and it says where', () async {
    await share(save: false);
    final a = await tools().tagClips('backups', [backups]);
    expect(a.isError, isTrue);
    expect(a.text, contains('Allow saving'));
    expect(await requests.waiting(), 0);
  });

  test('a tag request waits for the user, written in full', () async {
    final a = await tools().tagClips('  home   lab ', [
      backups,
      bread,
      backups,
    ], assistant: 'Claude Desktop');
    final body = jsonDecode(a.text) as Map<String, dynamic>;
    expect(a.isError, isFalse, reason: a.text);
    expect(body['state'], 'waiting_for_user');
    expect(body['next'], contains('Nothing is saved yet'));
    expect(a.results, 2);
    final saved = (await requests.list()).single;
    expect(saved.kind, SaveKind.tag);
    expect(saved.name, 'home lab');
    expect(saved.clips, [backups, bread]);
    expect(saved.assistant, 'Claude Desktop');
    expect(saved.askedAt, now);
    expect(saved.id, body['request']);
  });

  test('a playlist request keeps the order it was given', () async {
    await tools().makePlaylist('Bread & backups', [bread, backups]);
    final saved = (await requests.list()).single;
    expect(saved.kind, SaveKind.playlist);
    expect(saved.clips, [bread, backups]);
  });

  test('**the guard**: a clip outside the scope sinks the whole '
      'request', () async {
    final a = await tools().tagClips('x', [backups, secret]);
    expect(a.text, ToolAnswer.notInScope.text);
    expect(a.refused, isTrue);
    expect(await requests.waiting(), 0);
  });

  test('names past the app\'s limits, or with control characters, are '
      'refused', () async {
    final t = tools();
    expect((await t.tagClips('x' * 25, [backups])).isError, isTrue);
    expect((await t.tagClips('a\u0007b', [backups])).isError, isTrue);
    expect((await t.makePlaylist('x' * 81, [backups])).isError, isTrue);
    expect((await t.tagClips('x' * 24, [backups])).isError, isFalse);
    // A line break is folded into a space, as any run of spaces is.
    expect((await t.tagClips('a\nb', [backups])).isError, isFalse);
    expect(await requests.waiting(), 2);
    expect((await requests.list()).map((r) => r.name), contains('a b'));
  });

  test('**the guard**: a direction override or a zero-width mark is taken '
      'out of a name, so the name asked about is the one saved', () async {
    final rlo = String.fromCharCode(0x202E);
    final marks = [0x200B, 0x200F, 0x2066, 0x2069, 0xFEFF];
    final hidden = String.fromCharCodes(marks);
    final t = tools();
    final tagged = await t.tagClips('Tra${rlo}vel$hidden', [backups]);
    expect(tagged.isError, isFalse);
    expect((await t.makePlaylist('${rlo}Kids', [backups])).isError, isFalse);
    expect(
      (await requests.list()).map((r) => r.name),
      unorderedEquals(['Travel', 'Kids']),
    );
    // A name of marks alone is no name.
    expect((await t.tagClips('$rlo$hidden', [backups])).isError, isTrue);
    expect(SaveRequest.cleanName(SaveKind.tag, 'خبز$rlo'), 'خبز');
    expect(SaveRequest.assistantName('Cl${hidden}aude$rlo'), 'Claude');
    expect(SaveRequest.assistantName(hidden), isNull);
  });

  test('no clips, or more than fifty, are refused', () async {
    final t = tools();
    expect((await t.tagClips('x', [])).isError, isTrue);
    expect((await t.tagClips('x', 'c_0000000000000000')).isError, isTrue);
    final many = [
      for (var i = 0; i < 51; i++) backups.replaceRange(14, 18, '${1000 + i}'),
    ];
    expect((await t.tagClips('x', many)).text, contains('At most 50'));
    expect(await requests.waiting(), 0);
  });

  test('**the guard**: past twenty waiting, no more pile up', () async {
    final t = tools();
    for (var i = 0; i < SaveLimits.maxWaiting; i++) {
      expect((await t.tagClips('t$i', [backups])).isError, isFalse);
    }
    final over = await t.tagClips('one more', [backups]);
    expect(over.isError, isTrue);
    expect(over.text, contains('already wait'));
    expect(await requests.waiting(), SaveLimits.maxWaiting);
  });

  group('the request files', () {
    SaveRequest sample({String name = 'x'}) => SaveRequest(
      id: SaveRequest.newId(now),
      kind: SaveKind.tag,
      name: name,
      clips: [backups],
      askedAt: now,
    );

    test('two ids made in the same moment differ', () {
      final ids = {for (var i = 0; i < 50; i++) SaveRequest.newId(now)};
      expect(ids, hasLength(50));
      expect(ids.every(SaveRequest.isRequestId), isTrue);
    });

    test('a file this version did not write is skipped, then '
        'cleared', () async {
      await requests.write(sample());
      final dir = requests.folder;
      File('${dir.path}/r_00000000000000aa.json').writeAsStringSync(
        jsonEncode({
          ...sample().toJson(),
          'id': 'r_00000000000000aa',
          'clips': ['../../secret'],
        }),
      );
      // A good request under another file's name is not that file.
      File('${dir.path}/r_00000000000000bb.json')
          .writeAsStringSync(jsonEncode(sample().toJson()));
      File('${dir.path}/notes.txt').writeAsStringSync('hello');
      expect(await requests.list(), hasLength(1));
      await requests.removeBad();
      expect(await requests.waiting(), 1);
      expect(File('${dir.path}/notes.txt').existsSync(), isFalse);
    });

    test('remove and removeAll leave nothing behind', () async {
      final a = sample(), b = sample();
      await requests.write(a);
      await requests.write(b);
      await requests.remove(a.id);
      expect((await requests.list()).single.id, b.id);
      await requests.removeAll();
      expect(await requests.waiting(), 0);
    });

    test('an id that is not one cannot name a file', () {
      expect(() => requests.fileOf(r'..\x'), throwsArgumentError);
    });
  });
}
