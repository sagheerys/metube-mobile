import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

Map<String, dynamic> body(ToolAnswer a) {
  expect(a.isError, isFalse, reason: a.text);
  return jsonDecode(a.text) as Map<String, dynamic>;
}

void main() {
  late LibraryFixture f;
  late PrepareFiles files;
  final now = DateTime.utc(2026, 11, 19, 9);
  final backups = clipIdFor(backupsUrl);
  final secret = clipIdFor(privateUrl);

  /// The sample library shared again, with preparing allowed or not.
  Future<void> share({required bool prepare, String? screenFile}) async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: now,
        prepare: prepare,
        clips: [
          for (final c in old.clips)
            c.id == backups && screenFile != null
                ? SnapshotClip(
                    id: c.id,
                    title: c.title,
                    platform: c.platform,
                    transcripts: c.transcripts,
                    screen: screenFile,
                  )
                : c,
        ],
      ),
    );
  }

  LibraryTools tools({DateTime? at, Duration wait = Duration.zero}) =>
      LibraryTools(
        LinkedLibrary(f.dir),
        clock: () => at ?? DateTime.now().toUtc(),
        waitForEmber: wait,
      );

  setUp(() async {
    f = await sampleLibrary();
    files = PrepareFiles(f.dir);
    await share(prepare: true);
  });
  tearDown(() => f.dispose());

  group('asking for a clip to be prepared', () {
    test('with the switch off, nothing is asked and it says where', () async {
      await share(prepare: false);
      await files.markAlive(DateTime.now().toUtc());
      final a = await tools().prepareClip(backups);
      expect(a.isError, isTrue);
      expect(a.text, contains('Allow preparing clips'));
      expect(files.requestOf(backups).existsSync(), isFalse);
    });

    test('a clip outside the scope is not asked for', () async {
      await files.markAlive(DateTime.now().toUtc());
      final a = await tools().prepareClip(secret);
      expect(a.text, ToolAnswer.notInScope.text);
      expect(files.inbox.existsSync(), isFalse);
    });

    test('with Ember closed, the request waits and the user is told', () async {
      final a = await tools().prepareClip(backups);
      expect(a.isError, isTrue);
      expect(a.text, contains('not open'));
      expect(files.requestOf(backups).existsSync(), isTrue);
    });

    test('Ember picks it up and the answer says it is ready', () async {
      await files.markAlive(DateTime.now().toUtc());
      // Ember: answers the request with a finished preparation.
      final ember = Timer.periodic(const Duration(milliseconds: 50), (t) {
        final request = files.requestOf(backups);
        if (!request.existsSync()) return;
        final at = DateTime.parse(
          jsonDecode(request.readAsStringSync())['at'] as String,
        );
        request.deleteSync();
        t.cancel();
        unawaited(writePrepared(f.dir, backups, askedAt: at));
      });
      addTearDown(ember.cancel);
      final b = body(
        await tools(wait: const Duration(seconds: 5)).prepareClip(backups),
      );
      expect(b['state'], 'ready');
      expect(b['frames'], 18);
      expect(b['spoken'], 'transcribed now');
      expect(b['screen'], 'nothing is written on screen');
      expect(b['next'], contains('metube_get_frames'));
    });

    test('**the guard**: subtitles read from the server now are not told '
        'as something the clip had already', () async {
      await files.markAlive(DateTime.now().toUtc());
      final later = DateTime.now().toUtc().add(const Duration(hours: 20));
      await writePrepared(
        f.dir,
        backups,
        speech: PreparePart.server,
        expiresAt: later,
      );
      final fromServer = body(await tools().prepareClip(backups));
      // Before preparing, the clip had no transcript in Ember: "MeTube had
      // it already" read to an assistant as a contradiction.
      expect(fromServer['spoken'], contains('read now from the subtitles'));
      expect(fromServer['spoken'], isNot(contains('already')));

      await writePrepared(
        f.dir,
        backups,
        speech: PreparePart.had,
        screen: PreparePart.had,
        expiresAt: later,
      );
      final saved = body(await tools().prepareClip(backups));
      expect(saved['spoken'], 'saved in MeTube Ember before this');
      expect(saved['screen'], 'read by MeTube Ember before this');
    });

    test('a companion older than a new part reads it as not tried', () {
      final s = PrepareStatus.fromJson({
        'schema': 1,
        'clip': backups,
        'state': 'ready',
        'askedAt': '2026-11-22T08:00:00Z',
        'speech': 'a_part_not_known_yet',
      });
      expect(s, isNotNull);
      expect(s!.speech, isNull);
    });

    test(
      'a clip still being prepared says how far, without asking twice',
      () async {
        await files.markAlive(DateTime.now().toUtc());
        await files.writeStatus(
          PrepareStatus(
            clip: backups,
            state: PrepareState.working,
            askedAt: DateTime.now().toUtc(),
            step: PrepareStep.speech,
            percent: 34,
          ),
        );
        final b = body(await tools().prepareClip(backups));
        expect(b['state'], 'preparing');
        expect(b['step'], 'transcribing the speech');
        expect(b['percent'], 34);
        expect(files.requestOf(backups).existsSync(), isFalse);
      },
    );

    test('a prepared clip whose frames expired is asked for again', () async {
      await files.markAlive(DateTime.now().toUtc());
      await writePrepared(
        f.dir,
        backups,
        expiresAt: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
      );
      await tools().prepareClip(backups);
      expect(files.requestOf(backups).existsSync(), isTrue);
    });
  });

  group('seeing the frames', () {
    test('three sheets at most in one call, with the next page', () async {
      await writePrepared(f.dir, backups, sheets: 5);
      final a = await tools(at: now).frames(backups);
      final b = body(a);
      expect(a.pictures, hasLength(PrepareLimits.sheetsPerCall));
      expect(b['pages'], 2);
      expect(b['next_page'], 2);
      expect((b['sheets'] as List).first['frames_at_sec'], [
        0,
        3,
        6,
        9,
        12,
        15,
        18,
        21,
        24,
      ]);
      expect(a.results, 27);
      final last = await tools(at: now).frames(backups, page: 2);
      expect(last.pictures, hasLength(2));
      expect(body(last).containsKey('next_page'), isFalse);
    });

    test('one frame near a second, at full size', () async {
      await writePrepared(f.dir, backups);
      final a = await tools(at: now).frames(backups, atSec: 10);
      expect(body(a)['frame_at_sec'], 9);
      expect(a.pictures.single, jpegBytes);
    });

    test('frames past their 24 hours are gone, even before Ember erases '
        'them', () async {
      await writePrepared(f.dir, backups);
      final later = now.add(PrepareLimits.frameLife);
      final a = await tools(at: later).frames(backups);
      expect(a.isError, isTrue);
      expect(a.text, contains('erased'));
      expect(a.pictures, isEmpty);
    });

    test(
      'a clip never prepared, or outside the scope, shows nothing',
      () async {
        expect((await tools().frames(backups)).text, contains('not prepared'));
        await writePrepared(f.dir, secret);
        final outside = await tools(at: now).frames(secret);
        expect(outside.text, ToolAnswer.notInScope.text);
        expect(outside.pictures, isEmpty);
      },
    );

    test('with the switch off, prepared frames are not shown', () async {
      await writePrepared(f.dir, backups);
      await share(prepare: false);
      final a = await tools(at: now).frames(backups);
      expect(a.text, contains('Allow preparing clips'));
      expect(a.pictures, isEmpty);
    });
  });

  group('the shared files', () {
    test('a status Ember did not write reads as none', () async {
      await writePrepared(f.dir, backups);
      final file = files.statusOf(backups);
      file.writeAsStringSync(
        file.readAsStringSync().replaceFirst('"schema":1', '"schema":2'),
      );
      expect(await files.readStatus(backups), isNull);
      file.writeAsStringSync('{"schema":1,"clip":"../../x","state":"ready"}');
      expect(await files.readStatus(backups), isNull);
    });

    test('only a clip id becomes a path', () {
      expect(() => files.requestOf(r'..\..\evil'), throwsArgumentError);
      expect(() => files.folderOf('c_0123'), throwsArgumentError);
      expect(PrepareFiles.clipOfRequest('$backups.json'), backups);
      expect(PrepareFiles.clipOfRequest('notes.txt'), isNull);
      expect(PrepareFiles.clipOfRequest('c_zz.json'), isNull);
    });

    test('Ember counts as open only while its sign of life is fresh', () async {
      await files.markAlive(now);
      expect(await files.isAlive(now.add(const Duration(seconds: 30))), isTrue);
      expect(await files.isAlive(now.add(PrepareLimits.aliveFor)), isFalse);
    });

    test('**the guard**: only a clip past four and a half minutes is taken '
        'at keyframes; a reel stays exact', () {
      expect(
        PrepareLimits.candidatesOnly(const Duration(seconds: 43)),
        isFalse,
      );
      expect(
        PrepareLimits.candidatesOnly(const Duration(seconds: 270)),
        isFalse,
      );
      expect(
        PrepareLimits.candidatesOnly(const Duration(seconds: 300)),
        isTrue,
      );
      expect(PrepareLimits.candidatesOnly(const Duration(hours: 2)), isTrue);
    });

    test('a long clip gives at most 270 frames to pick 90 from', () {
      expect(
        PrepareLimits.step(const Duration(seconds: 60)),
        PrepareLimits.finest,
      );
      // Up to four and a half minutes, every three seconds, as for a short
      // clip.
      expect(
        PrepareLimits.step(const Duration(seconds: 270)),
        PrepareLimits.finest,
      );
      final hour = PrepareLimits.step(const Duration(hours: 1));
      expect(
        (const Duration(hours: 1).inMilliseconds / hour.inMilliseconds).ceil(),
        PrepareLimits.maxCandidates,
      );
    });

    test('the snapshot keeps the switch and the screen text file', () {
      final s = LibrarySnapshot(
        writtenAt: now,
        prepare: true,
        clips: [
          SnapshotClip(
            id: backups,
            title: 't',
            platform: 'YouTube',
            screen: TranscriptStore.nameFor(backupsUrl, 'screen'),
          ),
          SnapshotClip(
            id: secret,
            title: 'u',
            platform: 'YouTube',
            screen: r'..\secret.json',
          ),
        ],
      );
      final back = LibrarySnapshot.decode(s.encode())!;
      expect(back.prepare, isTrue);
      expect(back.clip(backups)!.screen, isNotNull);
      expect(back.clip(secret)!.screen, isNull);
      expect(
        LibrarySnapshot.decode(
          LibrarySnapshot(writtenAt: now, clips: const []).encode(),
        )!.prepare,
        isFalse,
      );
    });
  });

  group('what was written on screen', () {
    test('reads by second, like what was said', () async {
      final name = TranscriptStore.nameFor(backupsUrl, 'screen');
      await ScreenTextStore(
        Directory([f.dir.path, 'ai', 'screen'].join(Platform.pathSeparator)),
      ).write(
        ScreenText(
          canonicalUrl: backupsUrl,
          readAt: now,
          lines: const [
            ScreenLine(Duration(seconds: 2), 'https://appmonkey.io/api/'),
            ScreenLine(Duration(seconds: 40), 'Three copies, no fewer'),
          ],
        ),
      );
      await share(prepare: true, screenFile: name);
      final b = body(await tools().transcript(backups, text: 'screen'));
      expect(b['text'], 'screen');
      expect([for (final l in b['lines'] as List) l['at_sec']], [2, 40]);
      expect(b['lines'].first['text'], 'https://appmonkey.io/api/');
      expect(jsonEncode(b), isNot(contains(backupsUrl)));
    });

    test('**the guard**: a clip with no transcript saved yet says the '
        'server may keep subtitles, read by preparing it', () async {
      final clip = clipIdFor(serverOnlyUrl);
      await share(prepare: true);
      final allowed = await tools().transcript(clip);
      expect(allowed.isError, isTrue);
      expect(allowed.text, contains('no transcript saved for this clip yet'));
      expect(allowed.text, contains('metube_prepare_clip reads the subtitles'));
      // Preparing not allowed: no tool the assistant cannot call.
      await share(prepare: false);
      final refused = await tools().transcript(clip);
      expect(refused.text, contains('no transcript saved for this clip yet'));
      expect(refused.text, isNot(contains('metube_prepare_clip')));
    });

    test('a clip whose screen was never read says how to read it', () async {
      final a = await tools().transcript(backups, text: 'screen');
      expect(a.isError, isTrue);
      expect(a.text, contains('metube_prepare_clip'));
    });
  });
}
