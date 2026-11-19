import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

void main() {
  late Directory data;

  setUp(() => data = Directory.systemTemp.createTempSync('mt_ai_files_'));
  tearDown(() => data.deleteSync(recursive: true));

  LibrarySnapshot snap(List<String> titles) => LibrarySnapshot(
    writtenAt: DateTime.utc(2026, 11, 14),
    clips: [
      for (final t in titles)
        SnapshotClip(
          id: clipIdFor('https://e.com/$t'),
          title: t,
          platform: 'e',
        ),
    ],
  );

  group('LinkFiles', () {
    test(
      'writes the snapshot the companion reads, and creates the log',
      () async {
        final files = LinkFiles(data);
        await files.write(snap(['a', 'b']));
        final read = await LinkedLibrary(data).snapshot();
        expect(read.clips.map((c) => c.title), ['a', 'b']);
        expect(files.log.existsSync(), isTrue);
        expect(File('${files.snapshot.path}.new').existsSync(), isFalse);
      },
    );

    test(
      'a rewrite replaces the old snapshot and the companion sees it',
      () async {
        final files = LinkFiles(data);
        final library = LinkedLibrary(data);
        await files.write(snap(['a']));
        expect((await library.snapshot()).clips, hasLength(1));
        // Make sure the file time moves on even on a coarse clock.
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await files.write(snap(['a', 'b', 'c']));
        expect((await library.snapshot()).clips, hasLength(3));
      },
    );

    test('remove leaves nothing for the companion to read', () async {
      final files = LinkFiles(data);
      await files.write(snap(['a']));
      await files.remove();
      expect(files.snapshot.existsSync(), isFalse);
      await expectLater(
        LinkedLibrary(data).snapshot(),
        throwsA(isA<LinkUnavailable>()),
      );
      await files.remove(); // twice is fine
    });
  });

  group('companion log', () {
    test('calls and starts are read back newest first', () async {
      final file = LinkFiles(data).log;
      final log = CompanionLog(file, stderrSink: _NullSink());
      log.write('started, version 0.1.0, pid 1');
      log.call('metube_find_clips', results: 11, chars: 6876, ok: true);
      log.call(
        'metube_get_card',
        clip: 'c_0123456789abcdef',
        chars: 80,
        ok: false,
      );
      log.write('metube: some warning');
      final entries = await readLinkLog(file);
      expect(entries, hasLength(3));
      final card = entries.firstWhere((e) => e.tool == 'metube_get_card');
      expect(card.clip, 'c_0123456789abcdef');
      expect(card.ok, isFalse);
      final find = entries.firstWhere((e) => e.tool == 'metube_find_clips');
      expect(find.results, 11);
      expect(find.chars, 6876);
      expect(find.clip, isNull);
      expect(entries.where((e) => e.isStart), hasLength(1));
      for (var i = 1; i < entries.length; i++) {
        expect(entries[i - 1].at.isBefore(entries[i].at), isFalse);
      }
    });

    test(
      'a clip outside the choice is marked apart from other errors',
      () async {
        // Both answers are 85 characters, so the log alone could not tell a
        // refused clip from one that simply had no transcript yet.
        final file = LinkFiles(data).log;
        final log = CompanionLog(file, stderrSink: _NullSink());
        const clip = 'c_0123456789abcdef';
        log.call('metube_get_transcript', clip: clip, chars: 85, ok: false);
        log.call(
          'metube_get_transcript',
          clip: clip,
          chars: 85,
          ok: false,
          refused: ToolAnswer.notInScope.refused,
        );
        final entries = await readLinkLog(file);
        expect(entries.map((e) => (e.ok, e.refused)).toSet(), {
          (false, false),
          (false, true),
        });
        expect(ToolAnswer.notInScope.refused, isTrue);
        expect(ToolAnswer.emptyScope.refused, isFalse);
        expect(const ToolAnswer.error('x').refused, isFalse);
      },
    );

    test('a full log is emptied in place and kept as .1', () async {
      final file = LinkFiles(data).log..createSync(recursive: true);
      file.writeAsStringSync('x' * (CompanionLog.maxBytes + 1));
      CompanionLog(file, stderrSink: _NullSink()).call('metube_x', ok: true);
      expect(File('${file.path}.1').lengthSync(), CompanionLog.maxBytes + 1);
      expect(file.readAsLinesSync(), hasLength(1));
    });

    test('clear empties both files; a missing log reads as empty', () async {
      final file = LinkFiles(data).log;
      expect(await readLinkLog(file), isEmpty);
      CompanionLog(file, stderrSink: _NullSink()).call('metube_x', ok: true);
      File('${file.path}.1').writeAsStringSync(
        '2026-11-14T10:00:00.000Z [mcp] call metube_y clip=- ok\n',
      );
      expect(await readLinkLog(file), hasLength(2));
      await clearLinkLog(file);
      expect(await readLinkLog(file), isEmpty);
      expect(file.existsSync(), isTrue);
    });

    test('lines that are not calls are skipped', () {
      expect(LinkLogEntry.parse(''), isNull);
      expect(LinkLogEntry.parse('garbage'), isNull);
      expect(LinkLogEntry.parse('notatime [mcp] call x clip=- ok'), isNull);
      expect(
        LinkLogEntry.parse('2026-11-14T10:00:00Z [mcp] metube: warn'),
        isNull,
      );
    });
  });
}

class _NullSink implements IOSink {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
