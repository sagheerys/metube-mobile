import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/save_pending.dart';
import 'package:metube_desktop/data/link/save_requests_data.dart';
import 'package:metube_desktop/data/link/save_translation_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/settings/manage/manage_table.dart'
    show sourceName;
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'speech_test.dart' show until;
import 'support/shell_harness.dart';

const _talk = 'https://www.youtube.com/watch?v=talk1';

final _talkItem = LibraryItem(
  canonicalUrl: _talk,
  title: 'Talks',
  onServer: true,
  serverFilename: 'Talks.mp4',
  duration: const Duration(minutes: 10),
);

/// The platform's text of an invented talk: two lines in its first
/// second, one at the ninth.
final _platform = Transcript(
  canonicalUrl: _talk,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 20),
  segments: const [
    TranscriptSegment(
      start: Duration(milliseconds: 200),
      end: Duration(milliseconds: 700),
      text: 'Hello.',
    ),
    TranscriptSegment(
      start: Duration(milliseconds: 750),
      end: Duration(milliseconds: 1900),
      text: 'Welcome back.',
    ),
    TranscriptSegment(
      start: Duration(milliseconds: 9300),
      end: Duration(seconds: 12),
      text: 'Backups first.',
    ),
  ],
);

final _now = DateTime.now().toUtc();

SaveRequest _ask(List<DraftLine> lines) => SaveRequest(
  id: SaveRequest.newId(_now),
  kind: SaveKind.translation,
  name: 'ar',
  clips: [clipIdFor(_talk)],
  askedAt: _now,
  assistant: 'claude-ai',
  translation: TranslationDraft(from: 'en', lines: lines),
);

void main() {
  group('a translation request', () {
    late Directory dir;
    late SaveRequests files;
    late TranscriptStore store;
    setUp(() async {
      dir = Directory.systemTemp.createTempSync('ember_translation_');
      files = SaveRequests(dir);
      store = TranscriptStore(Directory('${dir.path}/transcripts'));
      await store.write(_platform);
    });
    tearDown(() async {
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

    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          libraryItemsProvider.overrideWith((ref) async => [_talkItem]),
          transcriptStoreProvider.overrideWithValue(store),
          apiClientProvider.overrideWithValue(null),
          linkDataFolderProvider.overrideWithValue(dir),
          initialLinkSettingsProvider.overrideWithValue(
            const LinkSettings(on: true, whole: true, save: true),
          ),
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

    test(
      '**the guard**: accepted, it is kept beside the platform\'s text '
      'as the assistant\'s, on the times of the lines it translates',
      () async {
        final c = make();
        final r = _ask([
          (at: 0, text: 'مرحباً.'),
          (at: 0, text: 'أهلاً بعودتكم.'),
          (at: 9, text: 'النسخ الاحتياطي أولاً.'),
        ]);
        await files.write(r);
        final p = await shown(c, r.id);
        expect(p.isTranslation, isTrue);
        expect(p.replaces, isFalse);
        final done = await c.read(pendingSavesProvider.notifier).accept(r.id);
        expect((done as SaveDone).added, 3);
        final kept = await store.readFor(_talk);
        expect(
          kept.map((t) => t.source),
          unorderedEquals(['captions', 'assistant']),
        );
        final mine = kept.firstWhere((t) => t.source == Transcript.assistant);
        expect(mine.language, 'ar');
        expect(mine.from, 'en');
        expect(mine.model, 'Claude Desktop');
        expect(mine.machineMade, isTrue);
        expect(
          [for (final s in mine.segments) (s.start, s.end)],
          [for (final s in _platform.segments) (s.start, s.end)],
        );
        expect(await files.waiting(), 0);
      },
    );

    test('**the guard**: a later one replaces only the lines it covers, and '
        'is looked at on its own', () async {
      final c = make();
      final first = _ask([
        (at: 0, text: 'مرحباً.'),
        (at: 0, text: 'أهلاً بعودتكم.'),
        (at: 9, text: 'النسخ الاحتياطي أولاً.'),
      ]);
      await files.write(first);
      await shown(c, first.id);
      await c.read(pendingSavesProvider.notifier).accept(first.id);
      final mended = _ask([(at: 9, text: 'نبدأ بالنسخ الاحتياطي.')]);
      await files.write(mended);
      final p = await shown(c, mended.id);
      expect(p.replaces, isTrue);
      expect(await c.read(pendingSavesProvider.notifier).acceptAll(), isEmpty);
      await c.read(pendingSavesProvider.notifier).accept(mended.id);
      final mine = (await store.readFor(_talk))
          .firstWhere((t) => t.source == Transcript.assistant);
      expect(mine.segments.map((s) => s.text), [
        'مرحباً.',
        'أهلاً بعودتكم.',
        'نبدأ بالنسخ الاحتياطي.',
      ]);
    });

    test('a line with no line at its second runs until the next one', () {
      final lines = timedLines(
        TranslationDraft(
          from: 'en',
          lines: const [(at: 3, text: 'أ'), (at: 7, text: 'ب')],
        ),
        const [],
        const Duration(seconds: 9),
      );
      expect(
        [for (final s in lines) (s.start.inSeconds, s.end.inSeconds)],
        [(3, 7), (7, 9)],
      );
    });
  });

  test('**the guard**: its source is named as the assistant\'s wherever '
      'the computer names a text', () {
    for (final lang in ['en', 'ar']) {
      final l = lookupMTLocalizations(Locale(lang));
      expect(sourceName(l, Transcript.assistant), l.transcriptsManageAssistant);
    }
  });

  group('the page', () {
    final kept = Transcript(
      canonicalUrl: _talk,
      language: 'ar',
      source: Transcript.assistant,
      fetchedAt: _now,
      model: 'Claude Desktop',
      from: 'en',
      segments: [
        for (var i = 0; i < 20; i++)
          TranscriptSegment(
            start: Duration(seconds: i * 3),
            end: Duration(seconds: i * 3 + 2),
            text: 'سطر مترجم رقم $i',
          ),
      ],
    );
    final save = PendingSave(
      request: _ask([
        for (var i = 0; i < 20; i++) (at: i * 3, text: 'سطر مترجم رقم $i'),
      ]),
      items: [_talkItem],
      translation: TranslationCheck(transcript: kept, lines: 20),
    );

    ShellHarness harness(_Held held) => ShellHarness(
      library: [_talkItem],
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

    testWidgets('**the guard**: the row names the clip and its languages, '
        'and its dialog shows the first lines before saving', (tester) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      final held = _Held([save]);
      await tester.pumpWidget(harness(held).app());
      await tester.pumpAndSettle();
      await go(tester);
      final title = find.text(
        'Translation of “\u2068Talks\u2069” into العربية',
      );
      expect(title, findsOneWidget);
      expect(find.textContaining('Lines: 20 · from English'), findsOneWidget);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(
        find.text('The assistant wants to save a translation'),
        findsOneWidget,
      );
      expect(find.text('سطر مترجم رقم 0'), findsOneWidget);
      expect(find.text('سطر مترجم رقم 19'), findsNothing);
      expect(find.text('Lines not shown here: 8'), findsOneWidget);
      expect(held.accepted, isEmpty);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(held.accepted, [save.id]);
      expect(
        find.text('Translation of “\u2068Talks\u2069” saved'),
        findsOneWidget,
      );
    });

    testWidgets('the dialog fits every window, text size and language', (
      tester,
    ) async {
      await expectNoOverflow(
        tester,
        () => harness(_Held([save])).app(),
        then: (tester) async {
          await go(tester);
          final row = find.textContaining('Talks').first;
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();
        },
      );
    });
  });
}

/// The requests, held as the test gives them, noting what is decided.
class _Held extends PendingSaves {
  _Held(this.saves);

  final List<PendingSave> saves;
  final accepted = <String>[];

  @override
  List<PendingSave> build() => saves;

  @override
  Future<SaveOutcome> accept(
    String id, {
    Set<String>? only,
    bool replace = false,
  }) async {
    accepted.add(id);
    state = [...state.where((x) => x.id != id)];
    return const SaveDone(added: 20);
  }
}
