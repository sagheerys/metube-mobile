import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/addresses_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/incoming_links.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_servers.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/companion.dart' show LinkedLibrary;
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';
import 'support/temp_dir.dart';

const _kids = 'https://www.youtube.com/watch?v=kids1';
const _talk = 'https://www.youtube.com/watch?v=talk1';
const _loose = 'https://www.instagram.com/reel/abc/';

final _library = [
  LibraryItem(
    canonicalUrl: _kids,
    title: 'Counting songs',
    uploader: 'Kid Tunes',
    onServer: true,
    serverFilename: 'Kids/Counting songs.mp4',
    timestamp: DateTime(2026, 11, 1),
    tags: const ['music'],
  ),
  LibraryItem(
    canonicalUrl: _talk,
    title: 'Home lab hour',
    onServer: true,
    serverFilename: 'Talks/Home lab hour.mp4',
    timestamp: DateTime(2026, 11, 2),
  ),
  LibraryItem(
    canonicalUrl: _loose,
    title: 'Video by someone',
    onServer: true,
    serverFilename: 'reel.mp4',
    timestamp: DateTime(2026, 11, 3),
  ),
];

Transcript _transcript(String url, String lang) => Transcript(
  canonicalUrl: url,
  language: lang,
  source: 'captions',
  fetchedAt: DateTime(2026, 11, 1),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 2),
      text: 'hi',
    ),
  ],
);

void main() {
  group('metube://open', () {
    test('a clip id and a second are read; anything else is not', () {
      final m = clipMomentFromProtocol(
        'metube://open?clip=c_0123456789abcdef&t=95',
      )!;
      expect(m.clip, 'c_0123456789abcdef');
      expect(m.at, const Duration(seconds: 95));
      expect(
        clipMomentFromProtocol('metube://open?clip=c_0123456789abcdef')!.at,
        Duration.zero,
      );
      for (final bad in [
        'metube://open?clip=../../x',
        'metube://open?clip=c_0123',
        'metube://add?url=https://e.com/a',
        'https://open?clip=c_0123456789abcdef',
        'metube://open',
      ]) {
        expect(clipMomentFromProtocol(bad), isNull, reason: bad);
      }
      expect(
        clipMomentFromProtocol(
          'metube://open?clip=c_0123456789abcdef&t=99999999999',
        )!.at,
        const Duration(days: 7),
      );
    });

    test('start arguments keep an open address whole, beside add links', () {
      expect(
        linksFromArgs([
          'metube://open?clip=c_0123456789abcdef&t=3',
          'metube://add?url=https://e.com/a',
          'metube://open?clip=bad',
        ]),
        ['metube://open?clip=c_0123456789abcdef&t=3', 'https://e.com/a'],
      );
    });
  });

  group('linkEntries', () {
    test('names each transcript by the file on disk, and fills the rest', () {
      final current = TranscriptStore.nameFor(_kids, 'en');
      final legacy = TranscriptStore.namesFor(_talk, 'ar').last;
      final entries = linkEntries(
        items: _library,
        playlists: [
          SavedPlaylist(
            id: 'p',
            name: 'Morning',
            items: [
              PlaylistEntry(canonicalUrl: _kids, addedAt: DateTime(2026)),
            ],
            createdAt: DateTime(2026),
          ),
        ],
        transcriptsOf: (url) => switch (url) {
          _kids => [_transcript(_kids, 'en'), _transcript(_kids, 'ar')],
          _talk => [_transcript(_talk, 'ar')],
          _ => const [],
        },
        // The Arabic file of the first clip is gone.
        filesOnDisk: {current, legacy},
      );
      final kids = entries.firstWhere((e) => e.canonicalUrl == _kids);
      expect(kids.folder, 'Kids');
      expect(kids.platform, MediaPlatform.youtube.label);
      expect(kids.channel, 'Kid Tunes');
      expect(kids.tags, ['music']);
      expect(kids.playlists, ['Morning']);
      expect(kids.transcripts.map((t) => (t.language, t.file)), [
        ('en', current),
      ]);
      final talk = entries.firstWhere((e) => e.canonicalUrl == _talk);
      expect(talk.transcripts.single.file, legacy);
      expect(
        entries.firstWhere((e) => e.canonicalUrl == _loose).folder,
        isNull,
      );
    });

    test('**the guard**: a clip kept on this computer carries its file, and '
        'one only on the server none', () {
      final entries = linkEntries(
        items: [
          LibraryItem(
            canonicalUrl: _kids,
            title: 'Counting songs',
            localPath: r'C:\Users\me\Videos\MeTube\Counting songs.mp4',
          ),
          _library[1],
        ],
        playlists: const [],
        transcriptsOf: (_) => const [],
        filesOnDisk: const {},
      );
      expect(
        entries.first.localFile,
        r'C:\Users\me\Videos\MeTube\Counting songs.mp4',
      );
      expect(entries.last.localFile, isNull);
    });
  });

  group('the snapshot writer', () {
    late Directory data;
    setUp(() => data = Directory.systemTemp.createTempSync('ember_link_'));
    tearDown(() => removeTempDir(data));

    ProviderContainer container(
      LinkSettings settings, {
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
        ],
      );
      addTearDown(c.dispose);
      c.listen(linkSnapshotWriterProvider, (_, _) {});
      return c;
    }

    Future<void> wait() => Future<void>.delayed(const Duration(seconds: 1));
    Future<List<String>> titles() async => (await LinkedLibrary(
      data,
    ).snapshot()).clips.map((x) => x.title).toList();
    Future<List<String?>> urls() async =>
        (await LinkedLibrary(data).snapshot()).clips.map((x) => x.url).toList();

    // The writer settles before it writes, and on a machine busy with other
    // suites the write can land after the first second; each step waits for
    // the state it expects, and a writer that never gets there still fails.
    Future<void> until(Future<bool> Function() reached) async {
      await wait();
      for (var i = 0; i < 100; i++) {
        try {
          if (await reached()) return;
        } on Object {
          // Read while the writer was still at it; the next look settles it.
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }

    Future<bool> exists() async => LinkFiles(data).snapshot.existsSync();

    test('writes only the chosen folders, and follows a new choice', () async {
      final c = container(const LinkSettings(on: true, folders: {'Kids'}));
      await until(() async => await exists() && (await titles()).isNotEmpty);
      var snap = await LinkedLibrary(data).snapshot();
      expect(snap.clips.map((x) => x.title), ['Counting songs']);
      // The server's address never leaves: a public link stays, and the id
      // is opaque.
      expect(snap.clips.single.url, _kids);
      expect(snap.clips.single.id, clipIdFor(_kids));

      await c.read(linkSettingsProvider.notifier).setWhole(true);
      await until(() async => (await titles()).length == 3);
      snap = await LinkedLibrary(data).snapshot();
      expect(snap.clips, hasLength(3));
    });

    test('**the guard**: a private folder or tag never reaches the '
        'snapshot, even when the whole library is shared', () async {
      final c = container(const LinkSettings(on: true, whole: true));
      await until(() async => await exists() && (await titles()).length == 3);
      expect((await LinkedLibrary(data).snapshot()).clips, hasLength(3));
      await c
          .read(aiPrivateProvider.notifier)
          .set(const PrivateList(folders: {'Kids'}));
      await until(() async => !(await urls()).contains(_kids));
      var snap = await LinkedLibrary(data).snapshot();
      expect(snap.clips.map((x) => x.url), isNot(contains(_kids)));
      expect(snap.clips, hasLength(2));
      await c
          .read(aiPrivateProvider.notifier)
          .set(const PrivateList(tags: {'music'}));
      await wait();
      snap = await LinkedLibrary(data).snapshot();
      expect(snap.clips.map((x) => x.url), isNot(contains(_kids)));
    });

    test('**the guard**: a clip keyed by the server\'s public address is '
        'shared with no link; a YouTube link still is', () async {
      const onServer = 'https://MeTube.example.com/download/Talks/clip.mp4';
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          libraryItemsProvider.overrideWith(
            (ref) async => [
              ..._library,
              LibraryItem(
                canonicalUrl: onServer,
                title: 'Kept on the server',
                onServer: true,
                serverFilename: 'Talks/clip.mp4',
                timestamp: DateTime(2026, 11, 4),
              ),
            ],
          ),
          playlistsProvider.overrideWith((ref) async => const []),
          transcriptStoreProvider.overrideWithValue(null),
          linkDataFolderProvider.overrideWithValue(data),
          initialLinkSettingsProvider.overrideWithValue(
            const LinkSettings(on: true, whole: true),
          ),
          // At home and through a tunnel: the tunnel's name is public.
          initialAddressesProvider.overrideWithValue(
            const ServerAddresses(
              urls: ['http://192.168.2.245:8086', 'https://metube.example.com'],
              active: 'http://192.168.2.245:8086',
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(linkSnapshotWriterProvider, (_, _) {});
      await until(() async => await exists() && (await titles()).length == 4);
      final snap = await LinkedLibrary(data).snapshot();
      final kept = snap.clips.firstWhere(
        (x) => x.title == 'Kept on the server',
      );
      expect(kept.url, isNull);
      expect(kept.id, clipIdFor(onServer));
      expect(await urls(), contains(_kids));
      expect(
        LinkFiles(data).snapshot.readAsStringSync().toLowerCase(),
        isNot(contains('metube.example.com')),
      );
    });

    test('the server hosts hold every saved address and the set-up one', () {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          initialAddressesProvider.overrideWithValue(
            const ServerAddresses(urls: ['https://Tunnel.example.com/']),
          ),
          initialServerSetupProvider.overrideWithValue(
            ServerConfig(baseUrl: 'http://nas.example.org:8086'),
          ),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(linkServerHostsProvider), {
        'tunnel.example.com',
        'nas.example.org',
      });
    });

    test('**the guard**: "stop all AI" removes the snapshot, and turning AI '
        'back on writes it again', () async {
      final c = container(const LinkSettings(on: true, whole: true));
      await until(exists);
      expect(LinkFiles(data).snapshot.existsSync(), isTrue);
      await c.read(aiOffProvider.notifier).set(true);
      await until(() async => !await exists());
      expect(LinkFiles(data).snapshot.existsSync(), isFalse);
      expect(c.read(linkAllowsPrepareProvider), isFalse);
      await c.read(aiOffProvider.notifier).set(false);
      await until(exists);
      expect(LinkFiles(data).snapshot.existsSync(), isTrue);
    });

    test('**the guard**: "stop all AI" while the snapshot is being written '
        'leaves it removed, and turning AI back on writes it again', () async {
      final started = Completer<void>();
      final release = Completer<void>();
      final c = container(
        const LinkSettings(on: true, whole: true),
        more: [
          linkFilesProvider.overrideWithValue(
            (folder) => _HeldFiles(folder, started, release),
          ),
        ],
      );
      await started.future.timeout(const Duration(seconds: 10));
      await c.read(aiOffProvider.notifier).set(true);
      await wait();
      release.complete();
      await wait();
      expect(LinkFiles(data).snapshot.existsSync(), isFalse);
      await c.read(aiOffProvider.notifier).set(false);
      await until(exists);
      expect(LinkFiles(data).snapshot.existsSync(), isTrue);
    });

    test('an empty choice shares nothing; off removes the snapshot', () async {
      final c = container(const LinkSettings(on: true));
      await until(exists);
      expect((await LinkedLibrary(data).snapshot()).clips, isEmpty);
      await c.read(linkSettingsProvider.notifier).setOn(false);
      await until(() async => !await exists());
      expect(LinkFiles(data).snapshot.existsSync(), isFalse);
    });

    test('the choice is kept in the settings store', () async {
      final store = MemoryKeyValueStore();
      final c = ProviderContainer(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      await c
          .read(linkSettingsProvider.notifier)
          .setChoice(folders: {'Kids'}, tags: {'music'});
      await c.read(linkSettingsProvider.notifier).setOn(true);
      final read = await LinkSettings.read(store);
      expect(read.on, isTrue);
      expect(read.whole, isFalse);
      expect(read.folders, {'Kids'});
      expect(read.tags, {'music'});
    });
  });

  group('the page', () {
    final linked = [
      AssistantStatus(
        assistant: LinkedAssistant.claudeDesktop,
        place: AssistantPlace(File('claude.json'), installed: true),
        state: LinkState.linked,
      ),
      AssistantStatus(
        assistant: LinkedAssistant.lmStudio,
        place: AssistantPlace(File('mcp.json'), installed: false),
        state: LinkState.notLinked,
      ),
    ];
    final log = [
      LinkLogEntry(
        at: DateTime.now(),
        tool: 'metube_get_card',
        clip: clipIdFor(_kids),
        chars: 300,
      ),
      LinkLogEntry(
        at: DateTime.now().subtract(const Duration(minutes: 1)),
        tool: 'metube_search_spoken',
        results: 6,
        chars: 4000,
      ),
      LinkLogEntry(
        at: DateTime.now().subtract(const Duration(minutes: 2)),
        tool: 'metube_get_transcript',
        clip: 'c_ffffffffffffffff',
        ok: false,
        refused: true,
      ),
      LinkLogEntry(
        at: DateTime.now().subtract(const Duration(minutes: 3)),
        tool: 'metube_open_clip',
        clip: clipIdFor(_talk),
        chars: 200,
      ),
      LinkLogEntry(
        at: DateTime.now().subtract(const Duration(days: 1)),
        tool: 'metube_library_overview',
        chars: 500,
      ),
    ];

    ShellHarness harness(
      LinkSettings settings, {
      List<AssistantStatus>? statuses,
      List<LinkLogEntry> Function()? readLog,
    }) => ShellHarness(
      library: _library,
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        initialLinkSettingsProvider.overrideWithValue(settings),
        assistantStatusProvider.overrideWith((ref) async => statuses ?? linked),
        companionPresentProvider.overrideWith((ref) async => true),
        companionExeProvider.overrideWithValue(
          File(r'C:\Ember\metube-mcp.exe'),
        ),
        linkLogProvider.overrideWith((ref) async => readLog?.call() ?? log),
        playlistsProvider.overrideWith((ref) async => const []),
      ],
    );

    Future<ShellHarness> open(
      WidgetTester tester,
      LinkSettings settings, {
      List<AssistantStatus>? statuses,
      List<LinkLogEntry> Function()? readLog,
    }) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      final h = harness(settings, statuses: statuses, readLog: readLog);
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/assistant');
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('off: the explanation and the switch only', (tester) async {
      await open(tester, const LinkSettings());
      expect(find.text('Allow reading'), findsOneWidget);
      expect(find.text('Off. No assistant can read anything.'), findsOneWidget);
      expect(find.text('What the assistant sees'), findsNothing);
      expect(find.text('Assistants on this computer'), findsNothing);
      await tester.tap(paneSwitches());
      await tester.pumpAndSettle();
      expect(find.text('What the assistant sees'), findsOneWidget);
      // Turned on, nothing is chosen yet: the assistant sees no clip.
      expect(
        find.text('Nothing chosen yet, so the assistant sees no clips.'),
        findsOneWidget,
      );
    });

    testWidgets('**the guard**: once reading is on, the page says plainly '
        'that the scope does not fence a terminal assistant off the folders', (
      tester,
    ) async {
      await open(tester, const LinkSettings());
      expect(find.textContaining('runs in a terminal'), findsNothing);
      await tester.tap(paneSwitches());
      await tester.pumpAndSettle();
      expect(
        find.textContaining('such as Claude Code, from reading MeTube Ember'),
        findsOneWidget,
      );
    });

    testWidgets('choosing a folder shares it, with the count beside it', (
      tester,
    ) async {
      final h = await open(tester, const LinkSettings(on: true));
      await tester.tap(find.text('Choose folders and tags'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kids'));
      await tester.pumpAndSettle();
      expect(find.text('1 clip chosen'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(
        find.text('1 of 3 clips; 0 of them have a transcript to read.'),
        findsOneWidget,
      );
      expect(
        jsonEncode(await h.store.get(LinkSettings.foldersKey)),
        '["Kids"]',
      );
    });

    testWidgets('assistants, and what the assistant read', (tester) async {
      await open(tester, const LinkSettings(on: true, whole: true));
      expect(find.text('Claude Desktop'), findsOneWidget);
      expect(find.text('Unlink'), findsOneWidget);
      expect(find.text('Copy command'), findsOneWidget);
      expect(find.text('Copy MCP setup'), findsOneWidget);
      expect(find.textContaining('Not installed'), findsOneWidget);
      expect(find.text("Read a clip's details"), findsOneWidget);
      expect(find.text('Counting songs'), findsOneWidget);
      expect(find.text('Searched what was said'), findsOneWidget);
      expect(find.text('6 places'), findsOneWidget);
      expect(find.text('Opened a clip in MeTube'), findsOneWidget);
      expect(find.text('Home lab hour'), findsOneWidget);
      expect(find.text('Asked for a clip outside your choice'), findsOneWidget);
      expect(find.text('Given nothing'), findsOneWidget);
      expect(find.textContaining('read 1 clip today'), findsOneWidget);
      // Only yesterday's call carries its date, above its time.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              RegExp(r'^\S[^\n]*\n\d{1,2}:\d{2}\s?[AP]M$')
                  .hasMatch(w.data ?? ''),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a failed call is called outside the choice only when the '
        'companion refused it', (tester) async {
      // A clip in the choice that had no transcript yet once read "asked
      // for a clip outside your choice", though it was prepared right after.
      await open(
        tester,
        const LinkSettings(on: true, whole: true),
        readLog: () => [
          LinkLogEntry(
            at: DateTime.now(),
            tool: 'metube_get_transcript',
            clip: clipIdFor(_kids),
            ok: false,
          ),
          LinkLogEntry(
            at: DateTime.now().subtract(const Duration(minutes: 1)),
            tool: 'metube_get_transcript',
            clip: 'c_ffffffffffffffff',
            ok: false,
            refused: true,
          ),
        ],
      );
      expect(find.text('Asked for a clip outside your choice'), findsOneWidget);
      expect(find.text('Given nothing'), findsOneWidget);
      expect(find.text('Read part of a transcript'), findsOneWidget);
      expect(find.text('Could not answer'), findsOneWidget);
    });

    testWidgets(
      'in Arabic, an older line writes its date in the app\'s digits',
      (tester) async {
        tester.platformDispatcher.localesTestValue = [const Locale('ar')];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        await open(tester, const LinkSettings(on: true, whole: true));
        final dated = find.byWidgetPredicate(
          (w) => w is Text && (w.data ?? '').contains('\n'),
        );
        expect(dated, findsOneWidget);
        final data = tester.widget<Text>(dated).data!;
        expect(data, isNot(matches(RegExp('[٠-٩]'))));
        expect(data, matches(RegExp(r'\d')));
      },
    );

    testWidgets('coming back to the page shows what was read meanwhile', (
      tester,
    ) async {
      var current = <LinkLogEntry>[];
      await open(
        tester,
        const LinkSettings(on: true, whole: true),
        readLog: () => current,
      );
      expect(find.text('Searched for clips'), findsNothing);
      final router = GoRouter.of(tester.element(find.byType(EmberSidebar)));
      router.go('/settings/desktop');
      await tester.pumpAndSettle();
      current = [
        LinkLogEntry(at: DateTime.now(), tool: 'metube_find_clips', results: 2),
      ];
      router.go('/settings/assistant');
      // Well inside the five seconds of the page's own refresh.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Searched for clips'), findsOneWidget);
    });

    testWidgets('linking Bionic shows its own file and list shape', (
      tester,
    ) async {
      await open(
        tester,
        const LinkSettings(on: true, whole: true),
        statuses: [
          AssistantStatus(
            assistant: LinkedAssistant.lmStudio,
            place: AssistantPlace(
              File(r'C:\home\.lmstudio\apps\bionic\.internal\ng-mcp.json'),
              installed: true,
              shape: SettingsShape.serverList,
            ),
            state: LinkState.notLinked,
          ),
        ],
      );
      // The saving switch made the page longer; the row may sit below the
      // window's edge.
      await tester.ensureVisible(find.text('Link'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Link'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ng-mcp.json'), findsOneWidget);
      expect(find.textContaining('"servers"'), findsOneWidget);
      expect(find.textContaining('"mcpServers"'), findsNothing);
    });

    testWidgets('no overflow, on and populated', (tester) async {
      await expectNoOverflow(
        tester,
        harness(const LinkSettings(on: true, folders: {'Kids'})).app,
        then: (tester) async {
          GoRouter.of(tester.element(find.byType(EmberSidebar)))
              .go('/settings/assistant');
        },
      );
    });
  });

  test('the Claude Code command names the companion by its full path', () {
    expect(
      setupText(r'C:\Program Files\MeTube Ember\metube-mcp.exe'),
      contains(r'MeTube Ember\\metube-mcp.exe'),
    );
  });
}

/// Holds its first write back until [release], once [started] says it is
/// under way: "stop all AI" can then come in the middle of it.
class _HeldFiles extends LinkFiles {
  _HeldFiles(super.dataDir, this.started, this.release);

  final Completer<void> started;
  final Completer<void> release;

  @override
  Future<void> write(LibrarySnapshot s) async {
    if (!started.isCompleted) {
      started.complete();
      await release.future;
    }
    await super.write(s);
  }
}
