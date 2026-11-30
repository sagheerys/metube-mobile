import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

/// An assistant's translation: asked for through the companion in parts,
/// joined into one request that waits for the user in Ember.
void main() {
  late LibraryFixture f;
  late SaveRequests requests;
  final now = DateTime.utc(2026, 12, 1, 2);
  final bread = clipIdFor(sourdoughUrl);
  final secret = clipIdFor(privateUrl);

  Future<void> share({required bool save}) async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(writtenAt: now, save: save, clips: old.clips),
    );
  }

  LibraryTools tools() => LibraryTools(LinkedLibrary(f.dir), clock: () => now);

  List<Map<String, Object>> lines(List<(int, String)> l) => [
    for (final (at, text) in l) {'at_sec': at, 'text': text},
  ];

  setUp(() async {
    f = await sampleLibrary();
    requests = SaveRequests(f.dir);
    await share(save: true);
  });
  tearDown(() => f.dispose());

  test('a translation waits for the user, written in full', () async {
    final a = await tools().saveTranslation(
      bread,
      'ar',
      'en',
      lines([(0, 'نعجن العجين'), (4, 'ثم نتركه يرتاح')]),
      assistant: 'claude-ai',
    );
    expect(a.isError, isFalse, reason: a.text);
    final body = jsonDecode(a.text) as Map<String, dynamic>;
    expect(body['state'], 'waiting_for_user');
    expect(body['next'], contains('Nothing is saved yet'));
    final saved = (await requests.list()).single;
    expect(saved.kind, SaveKind.translation);
    expect(saved.name, 'ar');
    expect(saved.clips, [bread]);
    expect(saved.translation!.from, 'en');
    expect(saved.translation!.lines.map((l) => l.text), [
      'نعجن العجين',
      'ثم نتركه يرتاح',
    ]);
  });

  test('**the guard**: the parts of one clip and language join one '
      'request, and a part sent again replaces itself', () async {
    final t = tools();
    await t.saveTranslation(
      bread,
      'ar',
      'en',
      lines([(0, 'نعجن العجين'), (4, 'ثم نتركه يرتاح')]),
    );
    await t.saveTranslation(
      bread,
      'ar',
      'en',
      lines([(9, 'نخبزه ساعة'), (12, 'ونقطعه حين يبرد')]),
    );
    // The second part again, its wording mended.
    final again = await t.saveTranslation(
      bread,
      'ar',
      'en',
      lines([(9, 'نخبزه ساعة كاملة'), (12, 'ونقطعه حين يبرد')]),
    );
    expect(jsonDecode(again.text)['lines_waiting'], 4);
    final saved = (await requests.list()).single;
    expect(saved.translation!.lines.map((l) => l.text), [
      'نعجن العجين',
      'ثم نتركه يرتاح',
      'نخبزه ساعة كاملة',
      'ونقطعه حين يبرد',
    ]);
  });

  test('**the guard**: lines not in the language asked for, or into the '
      'language they came from, or from one the clip has no text in, are '
      'refused', () async {
    final t = tools();
    final english = await t.saveTranslation(
      bread,
      'ar',
      'en',
      lines([(0, 'We knead the dough and let it rest')]),
    );
    expect(english.text, contains('"ar"'));
    final same = await t.saveTranslation(
      bread,
      'en',
      'en',
      lines([(0, 'We knead the dough')]),
    );
    expect(same.isError, isTrue);
    final noText = await t.saveTranslation(
      bread,
      'ar',
      'fr',
      lines([(0, 'نعجن العجين')]),
    );
    expect(noText.text, contains('no transcript in "fr"'));
    final backwards = await t.saveTranslation(
      bread,
      'ar',
      'en',
      lines([(9, 'نخبزه'), (2, 'نعجن')]),
    );
    expect(backwards.text, contains('order'));
    expect(await requests.waiting(), 0);
  });

  test('outside the scope, or with saving off, nothing is written', () async {
    final out = await tools().saveTranslation(
      secret,
      'ar',
      'en',
      lines([(0, 'سر')]),
    );
    expect(out.refused, isTrue);
    await share(save: false);
    final off = await tools().saveTranslation(
      bread,
      'ar',
      'en',
      lines([(0, 'نعجن العجين')]),
    );
    expect(off.text, contains('Allow saving'));
    expect(await requests.waiting(), 0);
  });

  group('the request file', () {
    Map<String, Object?> raw({
      String name = 'ar',
      String from = 'en',
      List<String>? clips,
      List<Object?>? draftLines,
    }) => {
      'id': SaveRequest.newId(now),
      'kind': 'translation',
      'name': name,
      'clips': clips ?? [bread],
      'at': now.toIso8601String(),
      'translation': {
        'from': from,
        'lines':
            draftLines ??
            [
              {'at': 0, 'text': 'نعجن'},
            ],
      },
    };

    test('**the guard**: anything this version would not write is '
        'refused', () {
      expect(SaveRequest.fromJson(raw()), isNotNull);
      expect(SaveRequest.fromJson(raw(from: 'ar')), isNull);
      expect(SaveRequest.fromJson(raw(clips: [bread, secret])), isNull);
      expect(
        SaveRequest.fromJson(
          raw(
            draftLines: [
              {'at': 5, 'text': 'ب'},
              {'at': 1, 'text': 'أ'},
            ],
          ),
        ),
        isNull,
      );
      expect(SaveRequest.fromJson(raw(draftLines: [])), isNull);
    });

    test('a long translation reads, though no other request may be that '
        'large', () async {
      final long = raw(
        draftLines: [
          for (var i = 0; i < 2000; i++) {'at': i, 'text': 'سطر مترجم $i'},
        ],
      );
      final id = long['id']! as String;
      await requests.folder.create(recursive: true);
      await File('${requests.folder.path}/$id.json')
          .writeAsString(jsonEncode(long));
      expect(
        (await requests.list()).single.translation!.lines,
        hasLength(2000),
      );

      final tag = {
        'id': SaveRequest.newId(now.add(const Duration(seconds: 1))),
        'kind': 'tag',
        'name': 'x' * 10,
        'clips': [bread],
        'at': now.toIso8601String(),
        'padding': 'y' * (SaveLimits.maxFileBytes + 1),
      };
      await File('${requests.folder.path}/${tag['id']}.json')
          .writeAsString(jsonEncode(tag));
      expect((await requests.list()).map((r) => r.kind), [
        SaveKind.translation,
      ]);
    });
  });
}
