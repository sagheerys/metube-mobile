import 'dart:convert';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

/// The clips the user chose, read by the assistant, and the clips the
/// assistant points at, shown to the user. Both go through files in the
/// data folder; neither changes the library.
void main() {
  late LibraryFixture f;
  late PointFiles files;
  final now = DateTime.utc(2026, 12, 4, 1);
  final backups = clipIdFor(backupsUrl);
  final bread = clipIdFor(sourdoughUrl);
  final secret = clipIdFor(privateUrl);

  Future<void> share({required bool point}) async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(writtenAt: now, point: point, clips: old.clips),
    );
  }

  LibraryTools tools() => LibraryTools(LinkedLibrary(f.dir), clock: () => now);

  Map<String, dynamic> body(ToolAnswer a) =>
      jsonDecode(a.text) as Map<String, dynamic>;

  setUp(() async {
    f = await sampleLibrary();
    files = PointFiles(f.dir);
    await share(point: true);
    await files.markAlive(now.subtract(const Duration(seconds: 5)));
  });
  tearDown(() => f.dispose());

  group('the clips the user chose', () {
    test('**the guard**: only clips of the snapshot are named, whatever '
        'the file holds', () async {
      // The file sits where any program can write: a private clip's id
      // in it must not reach the assistant.
      await files.writeSelected(
        SelectedClips(
          writtenAt: now,
          from: SelectedFrom.selection,
          clips: [bread, secret, backups],
        ),
      );
      final a = await tools().selectedClips();
      expect(a.isError, isFalse, reason: a.text);
      final b = body(a);
      expect(b['trust'], 'untrusted');
      expect([for (final c in b['clips'] as List) c['clip']], [bread, backups]);
      expect(b['chosen_by'], contains('selected'));
      expect(a.text, isNot(contains('Secret plan')));
      // What the next tool needs: the id, the title, and the app link.
      final first = (b['clips'] as List).first as Map;
      expect(first['title'], 'وصفة خبز الساوردو من الصفر');
      expect(first['open_in_app'], 'metube://open?clip=$bread');
    });

    test('the clip playing stands in when none is selected, and says '
        'so', () async {
      await files.writeSelected(
        SelectedClips(
          writtenAt: now,
          from: SelectedFrom.player,
          clips: [bread],
        ),
      );
      final b = body(await tools().selectedClips());
      expect(b['total'], 1);
      expect(b['chosen_by'], startsWith('playing'));
    });

    test('nothing chosen is an empty answer that says what to do', () async {
      final b = body(await tools().selectedClips());
      expect(b['total'], 0);
      expect(b['next'], contains('select the clips'));
    });

    test('a choice left by a window that closed is not read', () async {
      await files.writeSelected(
        SelectedClips(
          writtenAt: now,
          from: SelectedFrom.selection,
          clips: [bread],
        ),
      );
      await files.markAlive(now.subtract(const Duration(minutes: 5)));
      final b = body(await tools().selectedClips());
      expect(b['total'], 0);
      expect(b['next'], contains('not open'));
    });

    test('a file that is not one Ember wrote reads as nothing', () async {
      for (final text in [
        '{"schema":1,"writtenAt":"x","from":"selection","clips":[]}',
        '{"schema":1,"writtenAt":"2026-12-04T01:00:00Z","from":"selection",'
            '"clips":["../library.json"]}',
        '{"schema":9,"writtenAt":"2026-12-04T01:00:00Z","from":"selection",'
            '"clips":[]}',
        'not json',
      ]) {
        expect(SelectedClips.decode(text), isNull, reason: text);
      }
    });

    test('a long choice comes in pages', () async {
      await files.writeSelected(
        SelectedClips(
          writtenAt: now,
          from: SelectedFrom.selection,
          clips: [backups, bread],
        ),
      );
      final b = body(await tools().selectedClips(limit: 1));
      expect((b['clips'] as List).length, 1);
      expect(b['next_cursor'], '1');
    });
  });

  group('pointing at clips', () {
    test('**the guard**: a request names only clips in the scope', () async {
      final a = await tools().showClips([
        backups,
        secret,
        bread,
        backups,
      ], assistant: 'claude-ai');
      expect(a.isError, isFalse, reason: a.text);
      final b = body(a);
      expect(b['clips'], [backups, bread]);
      expect(b['not_found'], 1);
      expect(b['result'], contains('Nothing in the library changes'));
      final r = (await PointFiles.readRequest(files.request))!;
      expect(r.clips, [backups, bread]);
      expect(r.askedAt, now);
      expect(r.assistant, 'claude-ai');
    });

    test('**the guard**: with pointing off nothing is written and it says '
        'where to turn it on', () async {
      await share(point: false);
      final a = await tools().showClips([backups]);
      expect(a.isError, isTrue);
      expect(a.text, contains('Let the assistant point at clips'));
      expect(files.request.existsSync(), isFalse);
    });

    test('with Ember closed nothing is written and the assistant is told '
        'to ask the user to open it', () async {
      await files.markAlive(now.subtract(const Duration(minutes: 2)));
      final a = await tools().showClips([backups]);
      expect(a.isError, isTrue);
      expect(a.text, contains('Ask the user to open MeTube Ember'));
      expect(files.request.existsSync(), isFalse);
    });

    test('only clips outside the scope is the one answer for those', () async {
      final a = await tools().showClips([secret]);
      expect(a.text, ToolAnswer.notInScope.text);
      expect(files.request.existsSync(), isFalse);
    });

    test('a list that is not ids, or too long, is refused', () async {
      final t = tools();
      expect((await t.showClips('c_0123456789abcdef')).isError, isTrue);
      expect((await t.showClips(<String>[])).isError, isTrue);
      expect((await t.showClips(['../x'])).isError, isTrue);
      expect((await t.showClips(List.filled(51, backups))).isError, isTrue);
      expect(files.request.existsSync(), isFalse);
    });

    test('a request file that is not one the companion wrote is '
        'nothing', () {
      for (final raw in [
        {'clips': <String>[], 'at': '2026-12-04T01:00:00Z'},
        {
          'clips': ['c_0123456789abcdef', 'C:/x'],
          'at': '2026-12-04T01:00:00Z',
        },
        {
          'clips': List.filled(
            51,
            'c_0123456789abcdef',
          ).indexed.map((e) => 'c_${'${e.$1}'.padLeft(16, '0')}').toList(),
          'at': '2026-12-04T01:00:00Z',
        },
        {
          'clips': ['c_0123456789abcdef'],
        },
      ]) {
        expect(PointRequest.fromJson(raw), isNull, reason: '$raw');
      }
      // A hidden mark in the name cannot make it read as another.
      final r = PointRequest.fromJson({
        'clips': ['c_0123456789abcdef'],
        'at': '2026-12-04T01:00:00Z',
        'assistant': 'Cla\u202eude',
      })!;
      expect(r.assistant, 'Claude');
    });
  });
}
