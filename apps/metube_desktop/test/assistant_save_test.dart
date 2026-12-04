import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/save_pending.dart';
import 'package:metube_desktop/data/link/save_requests_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import 'desktop_matrix.dart';
import 'speech_test.dart' show until;
import 'support/shell_harness.dart';

const _kids = 'https://www.youtube.com/watch?v=kids1';
const _talk = 'https://www.youtube.com/watch?v=talk1';
const _home = 'https://www.youtube.com/watch?v=home1';

LibraryItem _item(String url, String title, {List<String> tags = const []}) =>
    LibraryItem(
      canonicalUrl: url,
      title: title,
      onServer: true,
      serverFilename: '$title.mp4',
      tags: tags,
    );

final _now = DateTime.now().toUtc();

SaveRequest _request(SaveKind kind, String name, List<String> urls) =>
    SaveRequest(
      id: SaveRequest.newId(_now),
      kind: kind,
      name: name,
      clips: [for (final u in urls) clipIdFor(u)],
      askedAt: _now,
      // What Claude Desktop calls itself over MCP.
      assistant: 'claude-ai',
    );

void main() {
  test('**the guard**: the companion\'s tag limit is the app\'s', () {
    expect(SaveLimits.maxTagLength, MTConstants.maxTagLength);
  });

  test('an assistant Ember does not know keeps the name it sent', () {
    expect(shownAssistant('LM Studio'), 'LM Studio');
    expect(shownAssistant('Claude-AI'), 'Claude Desktop');
  });

  group('the requests', () {
    late Directory dir;
    late MemoryKeyValueStore store;
    late SaveRequests files;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('ember_save_');
      store = MemoryKeyValueStore();
      files = SaveRequests(dir);
    });
    tearDown(() async {
      // The log file is let go a moment after the container closes.
      for (var tries = 0; ; tries++) {
        try {
          dir.deleteSync(recursive: true);
          return;
        } on FileSystemException {
          if (tries >= 20) rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
    });

    ProviderContainer make({
      LinkSettings settings = const LinkSettings(
        on: true,
        whole: true,
        save: true,
      ),
      List<LibraryItem>? items,
    }) {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(store),
          libraryItemsProvider.overrideWith(
            (ref) async =>
                items ??
                [
                  _item(_kids, 'Kids'),
                  _item(_talk, 'Talks', tags: ['home lab']),
                  _item(_home, 'Home'),
                ],
          ),
          transcriptStoreProvider.overrideWithValue(null),
          apiClientProvider.overrideWithValue(null),
          linkDataFolderProvider.overrideWithValue(dir),
          initialLinkSettingsProvider.overrideWithValue(settings),
          loggerProvider.overrideWithValue(
            MTLogger(filePath: '${dir.path}/log.txt'),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(pendingSavesProvider, (_, _) {});
      return c;
    }

    Future<PendingSave> shown(ProviderContainer c, String id) async {
      await until(() => c.read(pendingSavesProvider).any((s) => s.id == id));
      return c.read(pendingSavesProvider).firstWhere((s) => s.id == id);
    }

    test('a tag goes only on the clips the user kept ticked', () async {
      final c = make();
      final r = _request(SaveKind.tag, 'home lab', [_kids, _talk, _home]);
      await files.write(r);
      final p = await shown(c, r.id);
      // The talk already carries the tag: shown faded, never added twice.
      expect(p.tagExists, isTrue);
      expect(p.already, {_talk});
      expect(p.adds.map((i) => i.canonicalUrl), [_kids, _home]);
      final done = await c
          .read(pendingSavesProvider.notifier)
          .accept(r.id, only: {_home});
      expect((done as SaveDone).added, 1);
      final tags = c.read(tagsIndexProvider);
      expect(await tags.tagsOf(_home), ['home lab']);
      expect(await tags.tagsOf(_kids), isEmpty);
      expect(await files.waiting(), 0);
      expect(c.read(pendingSavesProvider), isEmpty);
    });

    test('a playlist is made in the assistant\'s order, then added to '
        'without repeats', () async {
      final c = make();
      final first = _request(SaveKind.playlist, 'Bread', [_home, _kids]);
      await files.write(first);
      await shown(c, first.id);
      final made = await c.read(pendingSavesProvider.notifier).accept(first.id);
      final store = c.read(playlistsStoreProvider);
      final list = (await store.byName('Bread'))!;
      expect((made as SaveDone).playlistId, list.id);
      expect(list.items.map((e) => e.canonicalUrl), [_home, _kids]);

      final again = _request(SaveKind.playlist, 'Bread', [_kids, _talk]);
      await files.write(again);
      final p = await shown(c, again.id);
      expect(p.playlist?.id, list.id);
      expect(p.already, {_kids});
      await c.read(pendingSavesProvider.notifier).accept(again.id);
      expect((await store.byName('Bread'))!.items.map((e) => e.canonicalUrl), [
        _home,
        _kids,
        _talk,
      ]);
      expect(
        (await store.readAll()).where((l) => l.name == 'Bread'),
        hasLength(1),
      );
    });

    test('**the guard**: a clip outside the scope is never shown or saved, '
        'and a request with none left goes', () async {
      final c = make(
        settings: const LinkSettings(on: true, save: true, tags: {'home lab'}),
      );
      final mixed = _request(SaveKind.tag, 'x', [_kids, _talk]);
      final outside = _request(SaveKind.tag, 'y', [_home]);
      await files.write(mixed);
      await files.write(outside);
      final p = await shown(c, mixed.id);
      expect(p.items.map((i) => i.canonicalUrl), [_talk]);
      await until(() => !files.fileOf(outside.id).existsSync());
      await c.read(pendingSavesProvider.notifier).accept(mixed.id);
      expect(await c.read(tagsIndexProvider).tagsOf(_kids), isEmpty);
    });

    test('**the guard**: with saving off, requests are dropped '
        'unread', () async {
      await files.write(_request(SaveKind.tag, 'x', [_kids]));
      final c = make(settings: const LinkSettings(on: true, whole: true));
      await until(() => !files.folder.existsSync());
      expect(c.read(pendingSavesProvider), isEmpty);
    });

    test('turning saving off drops what was waiting', () async {
      final c = make();
      final r = _request(SaveKind.tag, 'x', [_kids]);
      await files.write(r);
      await shown(c, r.id);
      await c.read(linkSettingsProvider.notifier).setSave(false);
      await until(() => !files.folder.existsSync());
      expect(c.read(pendingSavesProvider), isEmpty);
    });

    test('**the guard**: stopping all AI drops what was waiting, so '
        'nothing an assistant asked can still be saved', () async {
      final c = make();
      final r = _request(SaveKind.tag, 'x', [_kids]);
      await files.write(r);
      await shown(c, r.id);
      await c.read(aiOffProvider.notifier).set(true);
      await until(() => !files.folder.existsSync());
      expect(c.read(pendingSavesProvider), isEmpty);
    });

    test('**the guard**: a new tag past the limit saves nothing and keeps '
        'the request', () async {
      final c = make(
        items: [
          _item(
            _kids,
            'Kids',
            tags: [for (var i = 0; i < MTConstants.maxTags; i++) 't$i'],
          ),
        ],
      );
      final tags = c.read(tagsIndexProvider);
      for (var i = 0; i < MTConstants.maxTags; i++) {
        await tags.toggleTag(_kids, 't$i');
      }
      final r = _request(SaveKind.tag, 'one more', [_kids]);
      await files.write(r);
      await shown(c, r.id);
      final out = await c.read(pendingSavesProvider.notifier).accept(r.id);
      expect(out, isA<SaveTagLimit>());
      expect(await tags.tagsOf(_kids), isNot(contains('one more')));
      expect(files.fileOf(r.id).existsSync(), isTrue);
    });

    test('declining removes the request and saves nothing', () async {
      final c = make();
      final r = _request(SaveKind.playlist, 'Nope', [_kids]);
      await files.write(r);
      await shown(c, r.id);
      await c.read(pendingSavesProvider.notifier).decline(r.id);
      expect(await files.waiting(), 0);
      expect(await c.read(playlistsStoreProvider).byName('Nope'), isNull);
    });
  });

  group('the page', () {
    final kids = _item(_kids, 'Kids');
    final talk = _item(_talk, 'Video by someone___', tags: ['home lab']);
    final home = _item(_home, 'Home');
    final tag = PendingSave(
      request: _request(SaveKind.tag, 'home lab', [_kids, _talk, _home]),
      items: [kids, talk, home],
      already: {_talk},
      tagExists: true,
    );
    final list = PendingSave(
      request: _request(SaveKind.playlist, 'Bread recipes', [_home, _kids]),
      items: [home, kids],
    );

    ShellHarness harness(_HeldSaves held) => ShellHarness(
      library: [kids, talk, home],
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        initialLinkSettingsProvider.overrideWithValue(
          const LinkSettings(on: true, whole: true, save: true),
        ),
        assistantStatusProvider.overrideWith((ref) async => const []),
        companionPresentProvider.overrideWith((ref) async => true),
        companionExeProvider.overrideWithValue(
          File(r'C:\Ember\metube-mcp.exe'),
        ),
        linkLogProvider.overrideWith((ref) async => const []),
        playlistsProvider.overrideWith((ref) async => const []),
        pendingSavesProvider.overrideWith(() => held),
      ],
    );

    Future<void> go(WidgetTester tester) async {
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/assistant');
      await tester.pumpAndSettle();
    }

    Future<_HeldSaves> open(WidgetTester tester) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      final held = _HeldSaves([tag, list]);
      await tester.pumpWidget(harness(held).app());
      await tester.pumpAndSettle();
      await go(tester);
      return held;
    }

    testWidgets('the requests wait under the switches, each with what it '
        'adds and who asked', (tester) async {
      await open(tester);
      expect(find.text('Allow saving'), findsOneWidget);
      expect(find.textContaining('never touches the server'), findsOneWidget);
      expect(find.text('Requests waiting for your approval'), findsOneWidget);
      expect(
        find.text('Accept those that replace nothing (2)'),
        findsOneWidget,
      );
      expect(find.text('Tag “\u2068home lab\u2069”'), findsOneWidget);
      expect(
        find.textContaining('Existing tag · added to 2 clips'),
        findsOneWidget,
      );
      expect(find.text('Playlist “\u2068Bread recipes\u2069”'), findsOneWidget);
      expect(find.textContaining('New playlist · 2 clips'), findsOneWidget);
      expect(find.textContaining('Claude Desktop'), findsNWidgets(2));
      expect(find.textContaining('claude-ai'), findsNothing);
    });

    testWidgets('a row opens its clips; a tick taken off is not saved', (
      tester,
    ) async {
      final held = await open(tester);
      await tester.tap(find.text('Tag “\u2068home lab\u2069”'));
      await tester.pumpAndSettle();
      expect(find.text('The assistant wants to add a tag'), findsOneWidget);
      expect(find.text('Already has the tag'), findsOneWidget);
      expect(
        find.text('Added to 2 of the 2 clips the assistant asked for.'),
        findsOneWidget,
      );
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(
        find.text('Added to 1 of the 2 clips the assistant asked for.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(held.accepted.single.$1, tag.id);
      expect(held.accepted.single.$2, {_home});
      expect(
        find.text('Tag “\u2068home lab\u2069” added to 1 clip'),
        findsOneWidget,
      );
    });

    testWidgets('Decline in a row saves nothing', (tester) async {
      final held = await open(tester);
      await tester.tap(find.text('Decline').last);
      await tester.pumpAndSettle();
      expect(held.declined, [list.id]);
      expect(held.accepted, isEmpty);
    });

    testWidgets('fits every window, text size and language', (tester) async {
      await expectNoOverflow(
        tester,
        () => harness(_HeldSaves([tag, list])).app(),
        then: go,
      );
    });

    testWidgets('the dialog fits too', (tester) async {
      await expectNoOverflow(
        tester,
        () => harness(_HeldSaves([tag, list])).app(),
        then: (tester) async {
          await go(tester);
          final row = find.textContaining('Bread recipes').first;
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();
        },
      );
    });
  });
}

/// The requests, set by the test; accepting and declining are recorded.
class _HeldSaves extends PendingSaves {
  _HeldSaves(this.saves);

  final List<PendingSave> saves;
  final accepted = <(String, Set<String>?)>[];
  final declined = <String>[];
  final replaced = <String>[];

  @override
  List<PendingSave> build() => saves;

  @override
  Future<SaveOutcome> accept(
    String id, {
    Set<String>? only,
    bool replace = false,
  }) async {
    accepted.add((id, only));
    if (replace) replaced.add(id);
    final s = state.firstWhere((x) => x.id == id);
    state = [...state.where((x) => x.id != id)];
    return SaveDone(
      added: only?.length ?? s.adds.length,
      playlistId: s.isTag ? null : 'list-1',
    );
  }

  @override
  Future<void> decline(String id) async {
    declined.add(id);
    state = [...state.where((x) => x.id != id)];
  }
}
