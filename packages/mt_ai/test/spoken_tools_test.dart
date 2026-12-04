import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show TranscriptStore;
import 'package:test/test.dart';

import 'support/fixture.dart';

Map<String, dynamic> body(ToolAnswer a) {
  expect(a.isError, isFalse, reason: a.text);
  return jsonDecode(a.text) as Map<String, dynamic>;
}

void main() {
  late LibraryFixture f;
  late LibraryTools tools;
  final backups = clipIdFor(backupsUrl);

  setUp(() async {
    f = await sampleLibrary();
    tools = LibraryTools(LinkedLibrary(f.dir));
  });
  tearDown(() => f.dispose());

  group('search what was said', () {
    test('finds the moment, with its second and a timed link', () async {
      final b = body(await tools.searchSpoken('test the restore'));
      expect(b['source'], 'third_party_video_transcript');
      final first = (b['clips'] as List).first as Map;
      expect(first['clip'], backups);
      final moment = (first['moments'] as List).first as Map;
      expect(moment['at_sec'], 300);
      expect(moment['line'], 'Test the restore. Always.');
      expect(moment['url'], '$backupsUrl&t=300s');
      expect(moment['open_in_app'], 'metube://open?clip=$backups&t=300');
    });

    test('never finds words in a clip outside the scope', () async {
      // The private clip's transcript is on disk and says the phrase too.
      final b = body(await tools.searchSpoken('secret plan'));
      expect(b['total'], 0);
      final all = body(await tools.searchSpoken('restore'));
      final ids = [for (final c in all['clips'] as List) c['clip']];
      expect(ids, isNot(contains(clipIdFor(privateUrl))));
      expect(jsonEncode(all), isNot(contains('secret')));
    });

    test('searches Arabic with its spelling variants folded', () async {
      final b = body(await tools.searchSpoken('القاعده اسمها'));
      expect([for (final c in b['clips'] as List) c['clip']], [backups]);
    });

    test('refuses a phrase too short to mean anything', () async {
      expect((await tools.searchSpoken('a')).isError, isTrue);
    });
  });

  group('transcript', () {
    test('reads a range with the second of each line', () async {
      final b = body(await tools.transcript(backups, fromSec: 100, toSec: 130));
      final lines = b['lines'] as List;
      expect([for (final l in lines) l['at_sec']], [100, 110, 120]);
      expect(b['languages_available'], ['en', 'ar']);
    });

    test('cuts a long range and says where to continue', () async {
      final b = body(await tools.transcript(backups, maxChars: 500));
      final lines = b['lines'] as List;
      expect(lines, isNotEmpty);
      final next = b['continue_from_sec'] as int;
      expect(next, (lines.last as Map)['at_sec'] + 10);
      final rest = body(await tools.transcript(backups, fromSec: next));
      expect((rest['lines'] as List).first['at_sec'], next);
    });

    test('picks the language asked for, or says which exist', () async {
      final ar = body(await tools.transcript(backups, language: 'ar'));
      expect(ar['language'], 'ar');
      final fr = await tools.transcript(backups, language: 'fr');
      expect(fr.isError, isTrue);
      expect(fr.text, contains('en, ar'));
      final junk = await tools.transcript(backups, language: 'en"; drop');
      expect(junk.isError, isTrue);
      expect(junk.text, isNot(contains('drop')));
    });

    test('a clip without a transcript, and screen text, say so', () async {
      final server = await tools.transcript(clipIdFor(serverOnlyUrl));
      expect(server.isError, isTrue);
      expect(server.text, contains('no transcript'));
      final screen = await tools.transcript(backups, text: 'screen');
      expect(screen.isError, isTrue);
      expect(screen.text, contains('metube_prepare_clip'));
    });

    test('a private clip reads as not found', () async {
      final a = await tools.transcript(clipIdFor(privateUrl));
      expect(a.text, ToolAnswer.notInScope.text);
    });

    test('a damaged transcript file reads as no transcript', () async {
      final name = TranscriptStore.nameFor(sourdoughUrl, 'en');
      await File('${f.transcripts.path}${Platform.pathSeparator}$name')
          .writeAsString('{oops');
      final a = await tools.transcript(clipIdFor(sourdoughUrl));
      expect(a.isError, isTrue);
    });
  });

  group('chapters', () {
    test('finds chapters in a long clip, and none in a short one', () async {
      final long = body(await tools.chapters(backups, language: 'en'));
      expect(long['language'], 'en');
      expect(long['chapters'], isA<List>());
      final short = body(await tools.chapters(clipIdFor(sourdoughUrl)));
      expect(short['chapters'], isEmpty);
      expect(short['chapters_note'], isNotNull);
    });
  });

  test('a long transcript is cut by its JSON size, not its words', () async {
    // Measured on the owner's library: 367 short lines came to 23,124
    // characters when only the words were counted.
    const url = 'https://www.youtube.com/watch?v=longtalk01';
    final entry = await f.addTranscript(url, 'en', [
      for (var i = 0; i < 2000; i++) (i * 3, i * 3 + 2, 'Short line $i.'),
    ]);
    await f.writeSnapshot(
      buildSnapshot(
        entries: [
          LibraryEntry(
            canonicalUrl: url,
            title: 'A long talk',
            platform: 'YouTube',
            transcripts: [entry],
          ),
        ],
        scope: const LinkScope.wholeLibrary(),
        serverHosts: const {},
        now: DateTime.utc(2026, 11, 14),
      ),
    );
    await f.snapshotFile.setLastModified(
      DateTime.now().add(const Duration(seconds: 5)),
    );
    final a = await tools.transcript(clipIdFor(url), maxChars: 18000);
    expect(a.length, lessThanOrEqualTo(ToolAnswer.maxChars));
    expect(body(a)['continue_from_sec'], isNotNull);
  });

  test('every answer fits the size cap', () async {
    final answers = [
      await tools.overview(),
      await tools.findClips(limit: 50),
      await tools.searchSpoken('backups', limit: 20),
      await tools.transcript(backups, maxChars: 18000),
    ];
    for (final a in answers) {
      expect(a.length, lessThanOrEqualTo(ToolAnswer.maxChars));
    }
  });
}
