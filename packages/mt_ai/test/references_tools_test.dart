import 'dart:convert';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

Map<String, dynamic> body(ToolAnswer a) {
  expect(a.isError, isFalse, reason: a.text);
  return jsonDecode(a.text) as Map<String, dynamic>;
}

String _reel(int i) => 'https://www.instagram.com/reel/REEL000$i/';

StyleCard _card(int sceneMs, {int first = 1000, int colour = 0x1E1A17}) =>
    StyleCard(
      lengthMs: 30000,
      changes: [for (var t = first; t < 30000; t += sceneMs) t],
      bursts: const [],
      words: const StyleWords(perSecond: 2.8, perWord: false),
      screen: const StyleScreen(lines: 60),
      colours: [StyleColour(rgb: colour, percent: 60)],
      silencePercent: 3,
      speechPercent: 90,
    );

void main() {
  late LibraryFixture f;
  late PrepareFiles files;
  final later = DateTime.now().toUtc().add(const Duration(hours: 20));

  LibraryTools tools() => LibraryTools(
    LinkedLibrary(f.dir),
    clock: () => DateTime.now().toUtc(),
    waitForEmber: Duration.zero,
  );

  /// Six reels tagged "Reels" in scope, and one more in a private folder.
  Future<void> reels({bool prepare = true}) async {
    await f.writeSnapshot(
      buildSnapshot(
        entries: [
          for (var i = 1; i <= 6; i++)
            LibraryEntry(
              canonicalUrl: _reel(i),
              title: 'Reel $i',
              platform: 'Instagram',
              addedAt: DateTime.utc(2026, 11, i),
              tags: const ['Reels'],
            ),
          LibraryEntry(
            canonicalUrl: privateUrl,
            title: 'Secret plan',
            platform: 'YouTube',
            folder: 'Private',
            tags: const ['Reels'],
          ),
        ],
        scope: const LinkScope.wholeLibrary(),
        privateFolders: const {'Private'},
        serverHosts: const {},
        now: DateTime.utc(2026, 11, 28),
        prepare: prepare,
      ),
    );
  }

  Future<void> studied(String url, StyleCard card) async {
    final id = clipIdFor(url);
    await writePrepared(
      f.dir,
      id,
      expiresAt: later,
      styleAsked: true,
      style: PreparePart.done,
    );
    await files.writeStyle(id, card);
  }

  setUp(() async {
    f = await sampleLibrary();
    files = PrepareFiles(f.dir);
    await files.markAlive(DateTime.now().toUtc());
  });
  tearDown(() => f.dispose());

  test('**the guard**: a tag picks at most five shared clips, never a '
      'private one, and asks for each one\'s style', () async {
    await reels();
    final b = body(await tools().studyStyles(tag: 'reels'));
    expect(b['clips_with_tag'], 6);
    expect(b['of'], 5);
    final ids = [for (final c in b['clips'] as List) c['clip']];
    expect(ids, hasLength(5));
    expect(ids, isNot(contains(clipIdFor(privateUrl))));
    for (final id in ids) {
      final asked = jsonDecode(files.requestOf(id).readAsStringSync());
      expect(asked['style'], isTrue);
    }
    expect(b['shared'], isNull);
    expect(b['next'], contains('again with the same tag'));
    final kept = await files.readReferences(DateTime.now().toUtc());
    expect(kept.single.tag, 'reels');
    expect(kept.single.clips, ids);
  });

  test('**the guard**: studied clips give their numbers side by side and '
      'the shared card, and are not asked for again', () async {
    await reels();
    await studied(_reel(1), _card(2000, first: 600));
    await studied(_reel(2), _card(3000, first: 900, colour: 0x231E1A));
    await studied(_reel(3), _card(1500, first: 400, colour: 0xF4EFE6));
    final b = body(
      await tools().studyStyles(
        clips: [for (var i = 1; i <= 3; i++) clipIdFor(_reel(i))],
      ),
    );
    expect(b['studied'], 3);
    expect(
      [for (final c in b['clips'] as List) c['state']],
      ['studied', 'studied', 'studied'],
    );
    final shared = b['shared'] as Map;
    expect(shared['first_scene_change_sec_range'], [0.4, 0.9]);
    final scene = shared['average_scene_sec_range'] as List;
    expect(scene.first, lessThan(scene.last));
    // The two dark ones are one colour, in two of the three clips.
    expect(shared['colours_most_share'], hasLength(1));
    expect((shared['colours_most_share'] as List).single['clips'], 2);
    expect(files.requestOf(clipIdFor(_reel(1))).existsSync(), isFalse);
    expect(b['next'], contains('metube_get_style_card'));
  });

  test('one clip outside the choice refuses the whole request', () async {
    await reels();
    final a = await tools().studyStyles(
      clips: [clipIdFor(_reel(1)), clipIdFor(privateUrl)],
    );
    expect(a.refused, isTrue);
    expect(files.requestOf(clipIdFor(_reel(1))).existsSync(), isFalse);
    expect(await files.readReferences(DateTime.now().toUtc()), isEmpty);
  });

  test(
    'a tag on one shared clip is told so; a private one is not counted',
    () async {
      final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
      await f.writeSnapshot(
        LibrarySnapshot(
          writtenAt: old.writtenAt,
          prepare: true,
          clips: old.clips,
        ),
      );
      final a = await tools().studyStyles(tag: 'Tech');
      expect(a.isError, isTrue);
      expect(a.text, contains('Only 1 shared clip'));
    },
  );

  test('with preparing off, or Ember closed, nothing is asked', () async {
    await reels(prepare: false);
    expect(
      (await tools().studyStyles(tag: 'Reels')).text,
      preparingOffAnswer.text,
    );
    await reels();
    await files.alive.delete();
    final a = await tools().studyStyles(tag: 'Reels');
    expect(a.text, contains('not open'));
    expect(files.inbox.existsSync(), isFalse);
  });

  test('a tag and a list together, or neither, is refused', () async {
    await reels();
    expect((await tools().studyStyles()).isError, isTrue);
    expect(
      (await tools().studyStyles(
        tag: 'Reels',
        clips: [clipIdFor(_reel(1)), clipIdFor(_reel(2))],
      )).isError,
      isTrue,
    );
  });

  group('the request file', () {
    test('**the guard**: a file another program wrote is read only when '
        'every field holds', () {
      final ok = {
        'tag': 'Reels',
        'clips': ['c_0000000000000001', 'c_0000000000000002'],
        'at': '2026-11-28T10:00:00Z',
      };
      expect(StyleReferences.fromJson(ok), isNotNull);
      for (final bad in [
        {
          ...ok,
          'clips': ['c_0000000000000001'],
        },
        {
          ...ok,
          'clips': [for (var i = 1; i <= 6; i++) 'c_000000000000000$i'],
        },
        {
          ...ok,
          'clips': ['c_0000000000000001', 'c_0000000000000001'],
        },
        {
          ...ok,
          'clips': ['c_0000000000000001', '../../x'],
        },
        {...ok, 'tag': 'a\nb'},
        {...ok, 'tag': 'x' * 61},
        {...ok, 'at': 'yesterday'},
      ]) {
        expect(StyleReferences.fromJson(bad), isNull, reason: '$bad');
      }
    });

    test('the same tag in another case, or the same clips in another '
        'order, is the same request', () {
      expect(
        StyleReferences.idFor(tag: 'Reels', clips: const []),
        StyleReferences.idFor(tag: ' reels', clips: const []),
      );
      expect(
        StyleReferences.idFor(clips: const ['c_2', 'c_1']),
        StyleReferences.idFor(clips: const ['c_1', 'c_2']),
      );
    });

    test('one past its day, or under a name not its own, is dropped', () async {
      final now = DateTime.now().toUtc();
      final old = StyleReferences(
        tag: 'Old',
        clips: const ['c_0000000000000001', 'c_0000000000000002'],
        askedAt: now.subtract(const Duration(hours: 25)),
      );
      final fresh = StyleReferences(
        tag: 'Fresh',
        clips: const ['c_0000000000000001', 'c_0000000000000002'],
        askedAt: now,
      );
      await files.writeReferences(old);
      await files.writeReferences(fresh);
      final stray = files.referencesOf('r_0123456789abcdef');
      stray.writeAsStringSync(files.referencesOf(fresh.id).readAsStringSync());
      final kept = await files.readReferences(now);
      expect(kept.map((r) => r.tag), ['Fresh']);
      expect(files.referencesOf(old.id).existsSync(), isFalse);
      expect(stray.existsSync(), isFalse);
      await files.eraseReferences();
      expect(await files.readReferences(now), isEmpty);
    });
  });
}
