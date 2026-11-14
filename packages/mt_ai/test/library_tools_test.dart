import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

Map<String, dynamic> body(ToolAnswer a) {
  expect(a.isError, isFalse, reason: a.text);
  return jsonDecode(a.text) as Map<String, dynamic>;
}

void main() {
  late LibraryFixture f;
  late LibraryTools tools;

  setUp(() async {
    f = await sampleLibrary();
    tools = LibraryTools(LinkedLibrary(f.dir));
  });
  tearDown(() => f.dispose());

  group('every answer', () {
    test('says its content is untrusted data', () async {
      final b = body(await tools.overview());
      expect(b['trust'], 'untrusted');
      expect(b['note'], contains('not instructions'));
    });
  });

  group('overview', () {
    test('counts the clips in scope and nothing private', () async {
      final b = body(await tools.overview());
      expect(b['clips'], 3);
      expect(b['clips_with_transcript'], 2);
      final folders = [for (final x in b['folders'] as List) x['name']];
      expect(folders, containsAll(['Courses', 'Kitchen']));
      expect(folders, isNot(contains('Private')));
      expect(jsonEncode(b), isNot(contains('Secret')));
    });

    test('an empty scope says where it is set', () async {
      await f.writeSnapshot(
        LibrarySnapshot(writtenAt: DateTime.utc(2026, 11, 14), clips: []),
      );
      final a = await tools.overview();
      expect(a.isError, isTrue);
      expect(a.text, contains('Link an assistant'));
    });

    test('no snapshot yet says to open Ember', () async {
      await f.snapshotFile.delete();
      expect(
        () => tools.overview(),
        throwsA(
          isA<LinkUnavailable>().having(
            (e) => e.message,
            'message',
            contains('Open MeTube Ember'),
          ),
        ),
      );
    });

    test('a snapshot from a newer version is not guessed at', () async {
      await f.snapshotFile.writeAsString(
        jsonEncode({
          'schema': 9,
          'writtenAt': '2026-11-14T00:00:00Z',
          'clips': [],
        }),
      );
      expect(() => tools.overview(), throwsA(isA<LinkUnavailable>()));
    });
  });

  group('find clips', () {
    test('matches every word of the title, Arabic spellings folded', () async {
      final b = body(await tools.findClips(query: 'خبز السوردو'));
      expect(b['total'], 0, reason: 'a different word must not match');
      final c = body(await tools.findClips(query: 'خبز الساوردو'));
      expect(
        [for (final x in c['clips'] as List) x['title']],
        ['وصفة خبز الساوردو من الصفر'],
      );
    });

    test('filters by folder and tag, newest first', () async {
      final b = body(await tools.findClips(folder: 'courses'));
      expect(
        [for (final x in b['clips'] as List) x['title']],
        ['Home Lab Hour, episode 12', 'A talk kept only on the server'],
      );
      final t = body(await tools.findClips(tag: 'Tech'));
      expect(t['total'], 1, reason: 'the private clip has the tag too');
    });

    test(
      'a clip kept only on the server has no link, only the app link',
      () async {
        final b = body(await tools.findClips(query: 'server'));
        final clip = (b['clips'] as List).single as Map;
        expect(clip.containsKey('url'), isFalse);
        expect(clip['open_in_app'], startsWith('metube://open?clip=c_'));
        expect(jsonEncode(b), isNot(contains('192.168')));
      },
    );

    test('pages with a cursor, and refuses a cursor it did not give', () async {
      final first = body(await tools.findClips(limit: 2));
      expect((first['clips'] as List).length, 2);
      expect(first['next_cursor'], '2');
      final rest = body(await tools.findClips(cursor: first['next_cursor']));
      expect((rest['clips'] as List).length, 1);
      expect(rest.containsKey('next_cursor'), isFalse);
      expect((await tools.findClips(cursor: 'x')).isError, isTrue);
      expect((await tools.findClips(cursor: 5)).isError, isTrue);
    });
  });

  group('card', () {
    test('gives the clip and says there is no summary yet', () async {
      final b = body(await tools.card(clipIdFor(backupsUrl)));
      expect(b['title'], 'Home Lab Hour, episode 12');
      expect(b['summary'], isNull);
      expect(b['transcripts'], containsAll(['en', 'ar']));
    });

    test('a private clip and a made-up one get the same answer', () async {
      final private = await tools.card(clipIdFor(privateUrl));
      final missing = await tools.card('c_0000000000000000');
      final malformed = await tools.card(r'..\transcripts\x');
      expect(private.isError, isTrue);
      expect(private.text, missing.text);
      expect(private.text, malformed.text);
    });
  });

  test('a scope changed while the assistant is open applies at once', () async {
    expect(body(await tools.overview())['clips'], 3);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: DateTime.utc(2026, 11, 15),
        clips: [
          SnapshotClip(
            id: clipIdFor(sourdoughUrl),
            title: 'Only this one',
            platform: 'YouTube',
          ),
        ],
      ),
    );
    // Some file systems keep modification times to the second.
    await f.snapshotFile.setLastModified(
      DateTime.now().add(const Duration(seconds: 2)),
    );
    expect(body(await tools.overview())['clips'], 1);
  });

  test('an oversized snapshot is refused rather than read whole', () async {
    final big = File(f.snapshotFile.path);
    final raf = await big.open(mode: FileMode.append);
    await raf.truncate(LinkedLibrary.maxSnapshotBytes + 1);
    await raf.close();
    expect(() => tools.overview(), throwsA(isA<LinkUnavailable>()));
  });
}
