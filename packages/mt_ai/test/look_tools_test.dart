import 'dart:async';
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

/// A closer look at a stretch of a clip: frames Ember takes there when an
/// assistant asks, because the prepared ones pass over what happens
/// between them.
void main() {
  late LibraryFixture f;
  late LookFiles looks;
  final backups = clipIdFor(backupsUrl);

  Future<void> share({required bool prepare}) async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: DateTime.now().toUtc(),
        prepare: prepare,
        clips: old.clips,
      ),
    );
  }

  LibraryTools tools({Duration wait = Duration.zero}) =>
      LibraryTools(LinkedLibrary(f.dir), waitForEmber: wait);

  setUp(() async {
    f = await sampleLibrary();
    looks = LookFiles(f.dir);
    await share(prepare: true);
    await PrepareFiles(f.dir).markAlive(DateTime.now().toUtc());
  });
  tearDown(() => f.dispose());

  /// Ember's side: answers the request with a finished look.
  void emberAnswers({LookFailure? failure}) {
    // One tick at a time: on a busy machine the next tick comes while this
    // one still reads, and both would take the same request.
    var reading = false;
    final t = Timer.periodic(const Duration(milliseconds: 50), (t) async {
      final file = looks.requestOf(backups);
      if (reading || !file.existsSync()) return;
      reading = true;
      final LookRequest r;
      try {
        // Still being written by the companion: read on a later tick.
        final read = await LookFiles.readRequest(file);
        if (read == null) return;
        file.deleteSync();
        r = read;
      } on FileSystemException {
        return;
      } finally {
        reading = false;
      }
      t.cancel();
      final moments = r.region == null
          ? lookMoments(r.fromMs, r.toMs)
          : [r.fromMs];
      if (failure == null) {
        await looks.folderOf(backups).create(recursive: true);
        final picture = r.region == null
            ? looks.sheetOf(backups)
            : looks.zoomOf(backups);
        await picture.writeAsBytes(jpegBytes);
      }
      await looks.writeStatus(
        LookStatus(
          clip: backups,
          fromMs: r.fromMs,
          toMs: r.toMs,
          askedAt: r.at,
          state: failure == null ? LookState.ready : LookState.failed,
          frames: failure == null ? moments : const [],
          failure: failure,
          region: r.region,
          sourceWidth: r.region == null ? null : 3840,
          sourceHeight: r.region == null ? null : 2160,
        ),
      );
    });
    addTearDown(t.cancel);
  }

  group('the moments a look takes', () {
    test('nine at most, from the first second, none closer than one', () {
      expect(lookMoments(60000, 75000), [
        for (var t = 60000; t <= 75000; t += 1875) t,
      ]);
      expect(lookMoments(0, 3000), [0, 1000, 2000, 3000]);
      expect(lookMoments(0, 120000), hasLength(LookLimits.maxFrames));
    });

    test('a request outside the limits is not one', () async {
      Future<LookRequest?> read(Map<String, Object> raw) async {
        final file = File('${f.dir.path}/r.json')
          ..writeAsStringSync(jsonEncode(raw));
        return LookFiles.readRequest(file);
      }

      final at = DateTime.now().toUtc().toIso8601String();
      expect(
        await read({'clip': backups, 'fromMs': 0, 'toMs': 5000, 'at': at}),
        isNotNull,
      );
      expect(
        (await read({
          'clip': backups,
          'fromMs': 5000,
          'toMs': 5000,
          'at': at,
          'region': 'top_left',
        }))!.region,
        LookRegion.topLeft,
      );
      for (final bad in [
        {'clip': backups, 'fromMs': 5000, 'toMs': 5000, 'at': at},
        // A part is of one frame, and only of a part this side knows.
        {'clip': backups, 'fromMs': 0, 'toMs': 5000, 'at': at, 'region': 'top'},
        {'clip': backups, 'fromMs': 0, 'toMs': 0, 'at': at, 'region': 'nose'},
        {'clip': backups, 'fromMs': 0, 'toMs': 121000, 'at': at},
        {'clip': 'c_nope', 'fromMs': 0, 'toMs': 5000, 'at': at},
      ]) {
        expect(await read(bad), isNull, reason: '$bad');
      }
    });
  });

  group('metube_get_frames with from_sec and to_sec', () {
    test('**the guard**: takes frames there, with no preparing first, and '
        'returns them on one sheet', () async {
      emberAnswers();
      final a = await tools(wait: const Duration(seconds: 5))
          .frames(backups, fromSec: 500, toSec: 515);
      final b = body(a);
      expect(b['from_sec'], 500);
      expect(b['to_sec'], 515);
      expect(b['frames_at_sec'], [500, 501, 503, 505, 507, 509, 511, 513, 515]);
      expect(a.pictures, hasLength(1));
      // No prepared frames exist: the look stands on its own.
      expect(PrepareFiles(f.dir).statusOf(backups).existsSync(), isFalse);
    });

    test('**the guard**: a wide stretch says how far apart its frames are '
        'and how to see closer; eight seconds says nothing more', () async {
      emberAnswers();
      final wide = body(
        await tools(wait: const Duration(seconds: 5))
            .frames(backups, fromSec: 400, toSec: 425),
      );
      expect(wide['seconds_between_frames'], 3.1);
      expect(wide['next'], contains('8 seconds or less gives one frame'));
      emberAnswers();
      final close = body(
        await tools(wait: const Duration(seconds: 5))
            .frames(backups, fromSec: 406, toSec: 414),
      );
      expect(close['seconds_between_frames'], 1);
      expect(close['next'], isNot(contains('seconds apart')));
    });

    test('the same stretch again is answered from what was taken', () async {
      emberAnswers();
      await tools(wait: const Duration(seconds: 5))
          .frames(backups, fromSec: 10, toSec: 20);
      final again = await tools().frames(backups, fromSec: 10, toSec: 20);
      expect(body(again)['frames_at_sec'], hasLength(9));
      expect(looks.requestOf(backups).existsSync(), isFalse);
    });

    test('a look still being taken says to call again', () async {
      final b = body(await tools().frames(backups, fromSec: 10, toSec: 20));
      expect(b['state'], 'taking frames');
      expect(looks.requestOf(backups).existsSync(), isTrue);
    });

    test('a look Ember could not take says why', () async {
      emberAnswers(failure: LookFailure.noSource);
      final a = await tools(wait: const Duration(seconds: 5))
          .frames(backups, fromSec: 10, toSec: 20);
      expect(a.isError, isTrue);
      expect(a.text, contains('neither on this computer'));
    });

    test(
      'a stretch out of bounds is refused before anything is asked',
      () async {
        final t = tools();
        expect((await t.frames(backups, fromSec: 30)).text, contains('both'));
        expect(
          (await t.frames(backups, fromSec: 30, toSec: 30)).text,
          contains('after'),
        );
        expect(
          (await t.frames(backups, fromSec: 0, toSec: 200)).text,
          contains('at most 120'),
        );
        // The clip is ten minutes long.
        expect(
          (await t.frames(backups, fromSec: 600, toSec: 610)).text,
          contains('600 seconds long'),
        );
        expect(looks.inbox.existsSync(), isFalse);
      },
    );

    test('a stretch past the end is cut at it', () async {
      emberAnswers();
      final b = body(
        await tools(wait: const Duration(seconds: 5))
            .frames(backups, fromSec: 590, toSec: 640),
      );
      expect(b['to_sec'], 600);
    });

    test('with preparing off, or Ember closed, nothing is asked', () async {
      await share(prepare: false);
      final off = await tools().frames(backups, fromSec: 10, toSec: 20);
      expect(off.text, contains('Preparing clips is off'));
      await share(prepare: true);
      PrepareFiles(f.dir).alive.deleteSync();
      final closed = await tools().frames(backups, fromSec: 10, toSec: 20);
      expect(closed.text, contains('not open'));
      expect(looks.inbox.existsSync(), isFalse);
    });

    test('a clip outside the scope reads as not found', () async {
      final a = await tools().frames(
        clipIdFor(privateUrl),
        fromSec: 10,
        toSec: 20,
      );
      expect(a.text, ToolAnswer.notInScope.text);
    });
  });

  group('metube_get_frames with at_sec and region', () {
    test('**the guard**: takes that part of the frame there, with no '
        'preparing first, at the clip\'s own resolution', () async {
      emberAnswers();
      final a = await tools(wait: const Duration(seconds: 5))
          .frames(backups, atSec: 506, region: 'bottom_right');
      final b = body(a);
      expect(b['at_sec'], 506);
      expect(b['region'], 'bottom_right');
      expect(b['clip_resolution'], '3840x2160');
      expect(b['layout'], contains('bottom right part'));
      expect(b.containsKey('frames_at_sec'), isFalse);
      expect(a.pictures, hasLength(1));
      expect(PrepareFiles(f.dir).statusOf(backups).existsSync(), isFalse);
    });

    test('the same part again is answered from what was taken; another '
        'part is asked for', () async {
      emberAnswers();
      await tools(wait: const Duration(seconds: 5))
          .frames(backups, atSec: 30, region: 'top');
      final again = await tools().frames(backups, atSec: 30, region: 'top');
      expect(body(again)['region'], 'top');
      expect(looks.requestOf(backups).existsSync(), isFalse);
      // The stretch that ends on that second is not the same look.
      final stretch = await tools().frames(backups, fromSec: 30, toSec: 31);
      expect(body(stretch)['state'], 'taking frames');
      final other = await tools().frames(backups, atSec: 30, region: 'bottom');
      expect(body(other)['state'], 'taking frames');
      final r = (await LookFiles.readRequest(looks.requestOf(backups)))!;
      expect((r.fromMs, r.toMs, r.region), (30000, 30000, LookRegion.bottom));
    });

    test('a part asked wrongly is refused before anything is asked', () async {
      final t = tools();
      expect(
        (await t.frames(backups, atSec: 5, region: 'nose')).text,
        contains('top_left'),
      );
      expect(
        (await t.frames(backups, region: 'top')).text,
        contains('Give at_sec'),
      );
      expect(
        (await t.frames(backups, fromSec: 5, toSec: 9, region: 'top')).text,
        contains('not with from_sec'),
      );
      expect(
        (await t.frames(backups, atSec: 600, region: 'top')).text,
        contains('600 seconds long'),
      );
      expect(looks.inbox.existsSync(), isFalse);
    });

    test('a status naming a part this side does not know is not read', () {
      final now = DateTime.now().toUtc();
      final json = LookStatus(
        clip: backups,
        fromMs: 0,
        toMs: 0,
        askedAt: now,
        state: LookState.ready,
        region: LookRegion.center,
        sourceWidth: 1920,
        sourceHeight: 1080,
      ).toJson();
      final back = LookStatus.fromJson(json)!;
      expect((back.region, back.sourceWidth), (LookRegion.center, 1920));
      expect(LookStatus.fromJson({...json, 'region': 'nose'}), isNull);
    });
  });
}
