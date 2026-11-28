import 'dart:convert';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

Map<String, dynamic> body(ToolAnswer a) {
  expect(a.isError, isFalse, reason: a.text);
  return jsonDecode(a.text) as Map<String, dynamic>;
}

const _card = StyleCard(
  lengthMs: 43000,
  changes: [1600, 3200, 20000],
  bursts: [
    [0, 200, 400, 600, 800, 1000],
    [1100, 1300, 1500, 1700, 1900, 2100],
  ],
  words: StyleWords(perSecond: 2.8, perWord: false),
  screen: StyleScreen(lines: 31),
  colours: [StyleColour(rgb: 0x1E1A17, percent: 34)],
  silencePercent: 3,
  speechPercent: 88,
);

void main() {
  late LibraryFixture f;
  late PrepareFiles files;
  final backups = clipIdFor(backupsUrl);
  final later = DateTime.now().toUtc().add(const Duration(hours: 20));

  LibraryTools tools() => LibraryTools(
    LinkedLibrary(f.dir),
    clock: () => DateTime.now().toUtc(),
    waitForEmber: Duration.zero,
  );

  Future<void> share() async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: old.writtenAt,
        prepare: true,
        clips: old.clips,
      ),
    );
  }

  Future<void> studied({PreparePart part = PreparePart.done}) async {
    await writePrepared(
      f.dir,
      backups,
      expiresAt: later,
      styleAsked: true,
      style: part,
    );
    if (part != PreparePart.done) return;
    await files.writeStyle(backups, _card);
    for (var i = 0; i < _card.bursts.length; i++) {
      await files.burstOf(backups, i).writeAsBytes(jpegBytes);
    }
  }

  bool askedForStyle() =>
      jsonDecode(files.requestOf(backups).readAsStringSync())['style'] == true;

  setUp(() async {
    f = await sampleLibrary();
    files = PrepareFiles(f.dir);
    await share();
  });
  tearDown(() => f.dispose());

  group('asking for a style card', () {
    test(
      '**the guard**: study_style rides in the request Ember reads',
      () async {
        await tools().prepareClip(backups, style: true);
        expect(askedForStyle(), isTrue);
      },
    );

    test('**the guard**: a clip prepared without a card is asked for again, '
        'not answered from its old preparing', () async {
      await files.markAlive(DateTime.now().toUtc());
      await writePrepared(f.dir, backups, expiresAt: later);

      final plain = body(await tools().prepareClip(backups));
      expect(plain['state'], 'ready');
      expect(files.requestOf(backups).existsSync(), isFalse);

      final styled = body(await tools().prepareClip(backups, style: true));
      expect(styled['state'], 'asked');
      expect(askedForStyle(), isTrue);
    });

    test('a card already asked for is not asked for twice', () async {
      await files.markAlive(DateTime.now().toUtc());
      await studied();
      final b = body(await tools().prepareClip(backups, style: true));
      expect(b['state'], 'ready');
      expect(b['style_card'], 'measured');
      expect(b['next'], contains('metube_get_style_card'));
      expect(files.requestOf(backups).existsSync(), isFalse);
    });
  });

  group('written while a reader holds the file', () {
    test('**the guard**: the status that says a clip is ready is not lost '
        'to the companion reading the last one', () async {
      final working = await writePrepared(
        f.dir,
        backups,
        state: PrepareState.working,
      );
      final reader = await files.statusOf(backups).open();
      final released = Future<void>.delayed(
        const Duration(milliseconds: 120),
        reader.close,
      );
      await files.writeStatus(working.copyWith(state: PrepareState.ready));
      await released;
      expect((await files.readStatus(backups))!.state, PrepareState.ready);
    });

    test('nor is a style card written over one being read', () async {
      await studied();
      final reader = await files.styleOf(backups).open();
      final released = Future<void>.delayed(
        const Duration(milliseconds: 120),
        reader.close,
      );
      const newer = StyleCard(lengthMs: 9000, changes: [4000], bursts: []);
      await files.writeStyle(backups, newer);
      await released;
      expect((await files.readStyle(backups))!.lengthMs, 9000);
    });
  });

  group('the card', () {
    test('**the guard**: facts in seconds, the bursts as pictures, and no '
        'word of music', () async {
      await studied();
      final a = await tools().styleCard(backups);
      final b = body(a);
      expect(a.pictures, hasLength(2));
      expect(b['scene_changes_at_sec'], [1.6, 3.2, 20.0]);
      expect(b['scenes'], 4);
      expect(b['shortest_scene_sec'], 1.6);
      expect(b['longest_scene_sec'], 23.0);
      expect(b['words_per_second'], 2.8);
      expect(b['word_timing'], contains('only each line'));
      expect(b['lines_written_on_screen'], 31);
      expect(b['new_writing_per_minute'], 43.3);
      expect(b['main_colours'], [
        {'colour': '#1E1A17', 'percent': 34},
      ]);
      expect(b['silence_percent'], 3);
      expect(b['sound_note'], contains('are not measured'));
      expect(
        b.keys.where((k) => k.contains('beat') || k.contains('music')),
        isEmpty,
      );
    });

    test('a clip never studied says how to ask for it', () async {
      await writePrepared(f.dir, backups, expiresAt: later);
      final a = await tools().styleCard(backups);
      expect(a.isError, isTrue);
      expect(a.text, contains('study_style true'));
    });

    test('a sound-only clip has no card, and says so', () async {
      await studied(part: PreparePart.none);
      final a = await tools().styleCard(backups);
      expect(a.text, contains('sound only'));
    });

    test('**the guard**: past its day the card is erased with the frames, '
        'even before Ember cleans up', () async {
      await studied();
      await writePrepared(
        f.dir,
        backups,
        expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
        styleAsked: true,
        style: PreparePart.done,
      );
      final a = await tools().styleCard(backups);
      expect(a.isError, isTrue);
      expect(a.text, contains('erased'));
    });

    test('**the guard**: six large bursts never pass what an assistant takes '
        'in one answer, and the rest come with from_burst', () async {
      // The size of the card that came back refused (1.1 MB as base64).
      const big = 150 * 1024;
      final card = StyleCard(
        lengthMs: 43000,
        changes: const [4600, 8600, 15500, 22900, 32200],
        bursts: [
          for (var b = 0; b < StyleLimits.bursts; b++)
            [for (var i = 0; i < 6; i++) b * 5000 + i * 200],
        ],
      );
      await studied();
      await files.writeStyle(backups, card);
      for (var i = 0; i < card.bursts.length; i++) {
        await files.burstOf(backups, i).writeAsBytes([
          ...jpegBytes,
          ...List.filled(big, i),
        ]);
      }

      int wire(ToolAnswer a) =>
          a.text.length +
          a.pictures.fold(0, (n, p) => n + base64Encode(p).length);

      final first = await tools().styleCard(backups);
      final b1 = body(first);
      expect(wire(first), lessThan(1000 * 1000));
      expect(first.pictures.length, lessThan(StyleLimits.bursts));
      final next = first.pictures.length;
      expect(b1['next'], contains('from_burst $next'));

      final second = await tools().styleCard(backups, fromBurst: next);
      final b2 = body(second);
      expect(wire(second), lessThan(1000 * 1000));
      expect(b2['bursts_in_this_answer'], [
        for (var i = next; i < StyleLimits.bursts; i++) i,
      ]);
      expect(b2['next'], isNot(contains('from_burst')));
      expect([...first.pictures, ...second.pictures].map((p) => p.last), [
        for (var i = 0; i < StyleLimits.bursts; i++) i,
      ]);
    });

    test('a burst past the last is told how many there are', () async {
      await studied();
      final a = await tools().styleCard(backups, fromBurst: 5);
      expect(a.isError, isTrue);
      expect(a.text, contains('2 bursts'));
    });

    test('a missing burst picture is told as erased, not sent half', () async {
      await studied();
      await files.burstOf(backups, 1).delete();
      expect((await tools().styleCard(backups)).text, contains('erased'));
    });

    test('with preparing off, the card is not given', () async {
      await studied();
      final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
      await f.writeSnapshot(
        LibrarySnapshot(
          writtenAt: old.writtenAt,
          prepare: false,
          clips: old.clips,
        ),
      );
      expect(
        (await tools().styleCard(backups)).text,
        contains('Allow preparing'),
      );
    });
  });
}
