import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_selection.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/point_worker.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/library/selection.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import 'speech_test.dart' show until;
import 'support/temp_dir.dart';

const _kids = 'https://www.youtube.com/watch?v=kids1';
const _talk = 'https://www.youtube.com/watch?v=talk1';
const _song = 'https://www.youtube.com/watch?v=song1';

final _library = [
  LibraryItem(
    canonicalUrl: _kids,
    title: 'Counting songs',
    onServer: true,
    serverFilename: 'Kids/Counting songs.mp4',
  ),
  LibraryItem(
    canonicalUrl: _talk,
    title: 'Home lab hour',
    onServer: true,
    serverFilename: 'Talks/Home lab hour.mp4',
  ),
  LibraryItem(
    canonicalUrl: _song,
    title: 'A song',
    onServer: true,
    serverFilename: 'Talks/A song.mp4',
    tags: const ['music'],
  ),
];

/// What the link tells the assistant of the user's choice, and what it lets
/// the assistant show the user: both only ever about clips in the link
/// scope and not private.
void main() {
  late Directory data;
  late PointFiles files;
  setUp(() {
    data = Directory.systemTemp.createTempSync('ember_point_');
    files = PointFiles(data);
  });
  tearDown(() => removeTempDir(data));

  ProviderContainer make(
    LinkSettings settings, {
    String? playing,
    List<Override> more = const [],
  }) {
    final c = ProviderContainer(
      overrides: [
        ...more,
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        libraryItemsProvider.overrideWith((ref) async => _library),
        playlistsProvider.overrideWith((ref) async => const []),
        transcriptStoreProvider.overrideWithValue(null),
        linkDataFolderProvider.overrideWithValue(data),
        initialLinkSettingsProvider.overrideWithValue(settings),
        linkPlayingProvider.overrideWith((ref) => Stream.value(playing)),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${data.path}/log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<List<String>> chosen() async =>
      (await files.readSelected())?.clips ?? const [];

  /// Waits for the file to say [ids], or for it to go when [ids] is empty.
  Future<void> chosenBecomes(List<String> ids) async {
    final clock = Stopwatch()..start();
    while (true) {
      final now = await chosen();
      final there = files.selected.existsSync();
      if (ids.isEmpty ? !there : now.join() == ids.join()) return;
      if (clock.elapsed > const Duration(seconds: 15)) {
        fail('the choice on disk is $now, not $ids');
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  group('the choice the assistant reads', () {
    const on = LinkSettings(on: true, folders: {'Talks'});

    test('**the guard**: only the chosen clips in the link scope and not '
        'private are written, in the order chosen', () async {
      final c = make(on);
      c.listen(linkSelectionWriterProvider, (_, _) {});
      await c.read(linkEntriesProvider.future);
      await c.read(aiPrivateProvider.future);
      await c
          .read(aiPrivateProvider.notifier)
          .set(const PrivateList(tags: {'music'}));
      final pick = c.read(librarySelectionProvider.notifier);
      // Kids is outside the scope; the song carries a private tag.
      pick.toggle(_talk);
      pick.toggle(_kids);
      pick.toggle(_song);
      await chosenBecomes([clipIdFor(_talk)]);
      final s = (await files.readSelected())!;
      expect(s.from, SelectedFrom.selection);
      expect(s.clips, [clipIdFor(_talk)]);
    });

    test('the clip playing stands in when nothing is selected', () async {
      final c = make(on, playing: _talk);
      c.listen(linkSelectionWriterProvider, (_, _) {});
      await chosenBecomes([clipIdFor(_talk)]);
      expect((await files.readSelected())!.from, SelectedFrom.player);
    });

    test('**the guard**: the choice goes when the link turns off, and when '
        'nothing shared is chosen', () async {
      final c = make(on);
      c.listen(linkSelectionWriterProvider, (_, _) {});
      await c.read(linkEntriesProvider.future);
      final pick = c.read(librarySelectionProvider.notifier)..toggle(_talk);
      await chosenBecomes([clipIdFor(_talk)]);
      await c.read(linkSettingsProvider.notifier).setOn(false);
      await chosenBecomes(const []);

      await c.read(linkSettingsProvider.notifier).setOn(true);
      await chosenBecomes([clipIdFor(_talk)]);
      pick.clear();
      await chosenBecomes(const []);
    });

    test('"stop all AI" takes the choice away too', () async {
      final c = make(on);
      c.listen(linkSelectionWriterProvider, (_, _) {});
      await c.read(linkEntriesProvider.future);
      c.read(librarySelectionProvider.notifier).toggle(_talk);
      await chosenBecomes([clipIdFor(_talk)]);
      await c.read(aiOffProvider.notifier).set(true);
      await chosenBecomes(const []);
    });

    test('a choice left by the last run goes at start', () async {
      await files.writeSelected(
        SelectedClips(
          writtenAt: DateTime.now().toUtc(),
          from: SelectedFrom.selection,
          clips: [clipIdFor(_kids)],
        ),
      );
      final c = make(on);
      c.listen(linkSelectionWriterProvider, (_, _) {});
      await chosenBecomes(const []);
    });
  });

  group('pointing at clips', () {
    const on = LinkSettings(on: true, folders: {'Talks'});

    Future<void> ask(List<String> urls, {DateTime? at}) => files.writeRequest(
      PointRequest(
        clips: [for (final u in urls) clipIdFor(u)],
        askedAt: at ?? DateTime.now().toUtc(),
        assistant: 'claude-ai',
      ),
    );

    Future<ProviderContainer> ready(LinkSettings settings) async {
      final c = make(settings);
      c.listen(pointWorkerProvider, (_, _) {});
      await c.read(linkEntriesProvider.future);
      await c.read(aiPrivateProvider.future);
      return c;
    }

    Future<void> requestTaken() async {
      final clock = Stopwatch()..start();
      while (files.request.existsSync()) {
        if (clock.elapsed > const Duration(seconds: 10)) {
          fail('the request was never read');
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      // The worker acts on what it read in the same poll.
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }

    test('**the guard**: a private clip, or one outside the scope, is not '
        'marked; the rest are, named by the assistant', () async {
      final c = await ready(on);
      await c
          .read(aiPrivateProvider.notifier)
          .set(const PrivateList(tags: {'music'}));
      await ask([_kids, _song, _talk]);
      await until(() => c.read(pointWorkerProvider) != null);
      final p = c.read(pointWorkerProvider)!;
      expect(p.urls, [_talk]);
      expect(p.assistant, 'Claude Desktop');
    });

    test('a request naming only clips it may not show marks nothing', () async {
      final c = await ready(on);
      await c
          .read(aiPrivateProvider.notifier)
          .set(const PrivateList(tags: {'music'}));
      await ask([_kids, _song]);
      await requestTaken();
      expect(c.read(pointWorkerProvider), isNull);
    });

    test('**the guard**: with the switch off a request is dropped unread '
        'and nothing is marked', () async {
      final c = await ready(on.copyWith(point: false));
      await ask([_talk]);
      await requestTaken();
      expect(c.read(pointWorkerProvider), isNull);
    });

    test('turning the switch off takes the marks away', () async {
      final c = await ready(on);
      await ask([_talk]);
      await until(() => c.read(pointWorkerProvider) != null);
      await c.read(linkSettingsProvider.notifier).setPoint(false);
      expect(c.read(pointWorkerProvider), isNull);
    });

    test('a stale request is not acted on', () async {
      final c = await ready(on);
      await ask([
        _talk,
      ], at: DateTime.now().toUtc().subtract(const Duration(minutes: 5)));
      await requestTaken();
      expect(c.read(pointWorkerProvider), isNull);
    });

    test('Clear lets go of the marks, and pointing again is new', () async {
      final c = await ready(on);
      await ask([_talk]);
      await until(() => c.read(pointWorkerProvider) != null);
      final first = c.read(pointWorkerProvider)!.serial;
      c.read(pointWorkerProvider.notifier).clear();
      expect(c.read(pointWorkerProvider), isNull);
      await ask([_talk]);
      await until(() => c.read(pointWorkerProvider) != null);
      expect(c.read(pointWorkerProvider)!.serial, greaterThan(first));
    });

    test('the sign of life is kept while the link is on, and goes when it '
        'turns off', () async {
      final c = await ready(on);
      await until(() => files.alive.existsSync());
      expect(await files.isAlive(DateTime.now().toUtc()), isTrue);
      await c.read(linkSettingsProvider.notifier).setOn(false);
      await until(() => !files.alive.existsSync());
    });

    test('the switch is on by default and kept with the other link '
        'settings', () async {
      final store = MemoryKeyValueStore();
      expect((await LinkSettings.read(store)).point, isTrue);
      final c = ProviderContainer(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      await c.read(linkSettingsProvider.notifier).setPoint(false);
      expect(await store.getBool(LinkSettings.pointKey), isFalse);
      expect((await LinkSettings.read(store)).point, isFalse);
    });
  });
}
