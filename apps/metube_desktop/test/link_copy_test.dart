import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/folders_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/copy_worker.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/local_copies.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import 'speech_test.dart' show until;
import 'support/fake_api.dart';
import 'support/temp_dir.dart';

const _talk = 'https://www.youtube.com/watch?v=talk1';
const _song = 'https://www.youtube.com/watch?v=song1';
const _kids = 'https://www.youtube.com/watch?v=kids1';
const _film = 'https://www.youtube.com/watch?v=film1';

final _library = [
  LibraryItem(
    canonicalUrl: _talk,
    title: 'Home lab hour',
    onServer: true,
    serverFilename: 'Talks/Home lab hour.mp4',
    sizeBytes: 3000,
  ),
  LibraryItem(
    canonicalUrl: _song,
    title: 'A song',
    onServer: true,
    serverFilename: 'Talks/A song.m4a',
    tags: const ['music'],
  ),
  LibraryItem(
    canonicalUrl: _kids,
    title: 'Counting songs',
    onServer: true,
    serverFilename: 'Kids/Counting songs.mp4',
  ),
  LibraryItem(
    canonicalUrl: _film,
    title: 'A long film',
    onServer: true,
    serverFilename: 'Talks/A long film.mkv',
    sizeBytes: 5 * 1024 * 1024 * 1024,
  ),
];

/// The copies' queue without a server: it records what it was asked for,
/// and the test moves each copy along.
class _Copies extends LocalCopies {
  final asked = <CopySource>[];
  final cancelled = <String>[];

  @override
  List<LocalCopy> build() => const [];

  @override
  Future<bool> makeOffline(CopySource source) async {
    asked.add(source);
    state = [
      ...state,
      LocalCopy(
        id: 'copy-${asked.length}',
        kind: CopyKind.offline,
        canonicalUrl: source.canonicalUrl,
        title: source.title,
        serverPath: source.serverPath,
        folder: r'C:\Offline',
      ),
    ];
    return true;
  }

  @override
  void cancel(String id) {
    cancelled.add(id);
    move(id, CopyPhase.cancelled);
  }

  void move(String id, CopyPhase phase, {double progress = 0}) => state = [
    for (final c in state)
      c.id == id ? c.copyWith(phase: phase, progress: progress) : c,
  ];
}

/// Copies from the server for a linked assistant: only for clips in the
/// link scope and not private, only while preparing is allowed, one at a
/// time, through the same offline copies the user makes.
void main() {
  late Directory data;
  late CopyFiles files;
  setUp(() {
    data = Directory.systemTemp.createTempSync('ember_copy_');
    files = CopyFiles(data);
  });
  tearDown(() => removeTempDir(data));

  const allowed = LinkSettings(on: true, folders: {'Talks'}, prepare: true);

  Future<(ProviderContainer, _Copies)> ready(
    LinkSettings settings, {
    List<Override> more = const [],
  }) async {
    final copies = _Copies();
    final c = ProviderContainer(
      overrides: [
        ...more,
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        libraryItemsProvider.overrideWith((ref) async => _library),
        playlistsProvider.overrideWith((ref) async => const []),
        transcriptStoreProvider.overrideWithValue(null),
        linkDataFolderProvider.overrideWithValue(data),
        initialLinkSettingsProvider.overrideWithValue(settings),
        offlineFolderProvider.overrideWith((ref) async => data.path),
        if (more.isEmpty) localCopiesProvider.overrideWith(() => copies),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${data.path}/log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(copyWorkerProvider, (_, _) {});
    await c.read(linkEntriesProvider.future);
    await c.read(aiPrivateProvider.future);
    await c
        .read(aiPrivateProvider.notifier)
        .set(const PrivateList(tags: {'music'}));
    return (c, copies);
  }

  Future<void> ask(String url, {DateTime? at}) =>
      files.request(clipIdFor(url), at ?? DateTime.now().toUtc());

  Future<void> taken() async {
    await until(
      () => !files.inbox.existsSync() || files.inbox.listSync().isEmpty,
    );
    // The worker acts on what it read in the same poll.
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  Future<CopyStatus?> statusOf(String url) => files.readStatus(clipIdFor(url));

  Future<void> statusBecomes(String url, CopyState state) async {
    final clock = Stopwatch()..start();
    while ((await statusOf(url))?.state != state) {
      if (clock.elapsed > const Duration(seconds: 15)) {
        fail('the status of $url is ${(await statusOf(url))?.state}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('**the guard**: a valid request starts exactly one offline copy, '
      'and the status follows it to ready', () async {
    final (c, copies) = await ready(allowed);
    await ask(_talk);
    await statusBecomes(_talk, CopyState.fetching);
    // Asked again while it is under way: still one copy.
    await ask(_talk);
    await taken();
    expect(copies.asked, hasLength(1));
    expect(copies.asked.single.canonicalUrl, _talk);
    expect(copies.asked.single.serverPath, 'Talks/Home lab hour.mp4');

    copies.move('copy-1', CopyPhase.pulling, progress: 0.5);
    await until(
      () => c.read(copyWorkerProvider)[clipIdFor(_talk)]?.percent == 50,
    );
    copies.move('copy-1', CopyPhase.done, progress: 1);
    await statusBecomes(_talk, CopyState.ready);
    // The second request did not wait behind the first to copy it again.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(copies.asked, hasLength(1));
    // The status names no file: the path reaches the assistant only
    // through the snapshot, checked there.
    expect(
      files.statusOf(clipIdFor(_talk)).readAsStringSync(),
      isNot(contains('Offline')),
    );
  });

  test('**the guard**: a private clip, or one outside the scope, is not '
      'copied and gets no status', () async {
    final (_, copies) = await ready(allowed);
    await ask(_song);
    await ask(_kids);
    await taken();
    expect(copies.asked, isEmpty);
    expect(await statusOf(_song), isNull);
    expect(await statusOf(_kids), isNull);
  });

  for (final (why, settings, aiOff) in [
    ('preparing off', allowed.copyWith(prepare: false), false),
    ('the link off', allowed.copyWith(on: false), false),
    ('all AI stopped', allowed, true),
  ]) {
    test('**the guard**: with $why, a request is dropped unread', () async {
      final (c, copies) = await ready(settings);
      if (aiOff) await c.read(aiOffProvider.notifier).set(true);
      await ask(_talk);
      await taken();
      expect(copies.asked, isEmpty);
      expect(await statusOf(_talk), isNull);
    });
  }

  test('a stale request is not acted on', () async {
    final (_, copies) = await ready(allowed);
    await ask(
      _talk,
      at: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
    );
    await taken();
    expect(copies.asked, isEmpty);
  });

  test('a clip past the size limit is refused with that reason', () async {
    final (_, copies) = await ready(allowed);
    await ask(_film);
    await statusBecomes(_film, CopyState.failed);
    expect((await statusOf(_film))!.failure, CopyFailure.tooLarge);
    expect(copies.asked, isEmpty);
  });

  test('one copy at a time: the next starts when the first ends', () async {
    final (_, copies) = await ready(
      allowed.copyWith(folders: {'Talks', 'Kids'}),
    );
    await ask(_talk);
    await ask(_kids);
    await statusBecomes(_kids, CopyState.fetching);
    await taken();
    expect(copies.asked, hasLength(1));
    copies.move('copy-1', CopyPhase.failed);
    await until(() => copies.asked.length == 2);
    final first = copies.asked.first.canonicalUrl;
    await statusBecomes(first, CopyState.failed);
    expect((await statusOf(first))!.failure, CopyFailure.failed);
  });

  test('turning preparing off stops the copy it started', () async {
    final (c, copies) = await ready(allowed);
    await ask(_talk);
    await until(() => copies.asked.isNotEmpty);
    await c.read(linkSettingsProvider.notifier).setPrepare(false);
    await until(() => copies.cancelled.isNotEmpty);
    expect(copies.cancelled, ['copy-1']);
    await statusBecomes(_talk, CopyState.failed);
    expect((await statusOf(_talk))!.failure, CopyFailure.stopped);
  });

  test('through the real copies, the clip lands in the offline index like '
      'any offline copy', () async {
    final api = FakeApi(ServerConfig(baseUrl: 'http://nas:8081'));
    api.files['Talks/Home lab hour.mp4'] = List.filled(3000, 7);
    final (c, _) = await ready(
      allowed,
      more: [
        apiClientProvider.overrideWith((ref) => api),
        transferProvider.overrideWithValue(
          (api) => Transfer(api: api, retries: 1, backoff: const []),
        ),
      ],
    );
    await ask(_talk);
    await statusBecomes(_talk, CopyState.ready);
    final kept = await c.read(offlineIndexProvider).readAll();
    final path = kept[_talk];
    expect(path, isNotNull);
    expect(File(path!).lengthSync(), 3000);
    expect(c.read(localCopiesProvider).single.kind, CopyKind.offline);
  });
}
