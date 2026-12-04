import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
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
import 'package:metube_desktop/shell/panel/summary_card.dart';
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
const _home = 'https://www.youtube.com/watch?v=home1';
const _paragraph =
    'A walk through home backups: the three, two, one rule, a nightly job, '
    'and a restore test at the end.';

LibraryItem _item(String url, String title) => LibraryItem(
  canonicalUrl: url,
  title: title,
  onServer: true,
  serverFilename: '$title.mp4',
  duration: const Duration(minutes: 10),
);

/// An invented talk: `restic.net` is the one address written in it.
final _text = Transcript(
  canonicalUrl: _talk,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 20),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 20),
      text: 'We copy every night with restic, from restic.net.',
    ),
  ],
);

final _now = DateTime.now().toUtc();

SaveRequest _summary(String url, {String language = 'en'}) => SaveRequest(
  id: SaveRequest.newId(_now),
  kind: SaveKind.summary,
  name: language,
  clips: [clipIdFor(url)],
  askedAt: _now,
  assistant: 'claude-ai',
  summary: const SummaryDraft(
    summary: _paragraph,
    points: [(at: Duration(seconds: 60), text: 'Test the restore.')],
    mentions: [
      CardMention(
        name: 'restic',
        kind: MentionKind.tool,
        evidence: MentionEvidence.spoken,
        url: 'https://restic.net',
      ),
      CardMention(
        name: 'Backblaze',
        kind: MentionKind.service,
        evidence: MentionEvidence.spoken,
        url: 'https://backblaze.example/made-up',
      ),
    ],
  ),
);

Artifact _card(String url, {bool edited = false, String? assistant}) =>
    Artifact(
      id: ArtifactId(ClipCard.kind, url, 'en'),
      model: assistant ?? 'deepseek-chat',
      createdAt: DateTime(2026, 11, 2),
      edited: edited,
      assistant: assistant,
      data: const ClipCard(
        summary: 'The summary the app made.',
        basis: CardBasis(source: 'captions', language: 'en'),
      ).toJson(),
    );

/// Every clip given is being summarised in the app.
class _Busy extends CardJobs {
  _Busy(this.urls);
  final Set<String> urls;
  @override
  Map<String, CardJob> build() => {for (final u in urls) u: const CardJob()};
}

void main() {
  group('a summary request', () {
    late Directory dir;
    late SaveRequests files;
    late ArtifactStore results;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('ember_summary_');
      files = SaveRequests(dir);
      results = ArtifactStore(Directory('${dir.path}/ai/results'));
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

    ProviderContainer make({String language = 'en', Set<String>? busy}) {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          libraryItemsProvider.overrideWith(
            (ref) async => [_item(_talk, 'Talks'), _item(_home, 'Home')],
          ),
          transcriptStoreProvider.overrideWithValue(null),
          transcriptForProvider.overrideWith(
            (ref, key) async => key.canonicalUrl == _talk ? _text : null,
          ),
          apiClientProvider.overrideWithValue(null),
          aiArtifactStoreProvider.overrideWithValue(results),
          cardLanguageProvider.overrideWithValue(language),
          if (busy != null) cardJobsProvider.overrideWith(() => _Busy(busy)),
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

    test('**the guard**: accepted, it becomes the clip\'s card, marked as '
        'the assistant\'s and held to the clip\'s text', () async {
      final c = make();
      final r = _summary(_talk);
      await files.write(r);
      final p = await shown(c, r.id);
      expect(p.isSummary, isTrue);
      expect(p.replaces, isFalse);
      final done = await c.read(pendingSavesProvider.notifier).accept(r.id);
      expect((done as SaveDone).replaced, isNull);
      final saved = (await results.read(
        ArtifactId(ClipCard.kind, _talk, 'en'),
      ))!;
      expect(saved.assistant, 'Claude Desktop');
      expect(saved.model, 'Claude Desktop');
      expect(saved.edited, isFalse);
      expect(saved.textPrint, isNotNull);
      final card = ClipCard.fromJson(saved.data)!;
      expect(card.summary, _paragraph);
      expect(card.basis.source, Transcript.captions);
      // The address the talk writes stays; the one made up goes.
      expect(card.mentions.map((m) => m.url), ['restic.net', null]);
      expect(await files.waiting(), 0);
      expect(c.read(pendingSavesProvider), isEmpty);
    });

    test('a clip with no text here keeps the summary, without addresses '
        'and naming no text', () async {
      final c = make();
      final r = _summary(_home);
      await files.write(r);
      await shown(c, r.id);
      await c.read(pendingSavesProvider.notifier).accept(r.id);
      final card = ClipCard.fromJson(
        (await results.read(ArtifactId(ClipCard.kind, _home, 'en')))!.data,
      )!;
      expect(card.basis.source, CardBasis.fromAssistant);
      expect(card.mentions.map((m) => m.url), [null, null]);
    });

    test('**the guard**: over a summary the user edited, the request is '
        'never shown and the edit stays', () async {
      await results.write(_card(_talk, edited: true));
      final c = make();
      final r = _summary(_talk);
      await files.write(r);
      await until(() => !files.fileOf(r.id).existsSync());
      expect(c.read(pendingSavesProvider), isEmpty);
      final kept = (await results.read(
        ArtifactId(ClipCard.kind, _talk, 'en'),
      ))!;
      expect(kept.edited, isTrue);
      expect(kept.assistant, isNull);
    });

    test('**the guard**: over the app\'s own summary it waits for the user '
        'to choose, and the one it replaced comes back with Undo', () async {
      await results.write(_card(_talk));
      final c = make();
      final r = _summary(_talk);
      await files.write(r);
      final p = await shown(c, r.id);
      expect(p.replaces, isTrue);
      final notifier = c.read(pendingSavesProvider.notifier);
      // "Accept all" passes over it, and a plain accept does not replace.
      await notifier.acceptAll();
      expect(await files.waiting(), 1);
      expect(await notifier.accept(r.id), isA<SaveChanged>());
      final id = ArtifactId(ClipCard.kind, _talk, 'en');
      expect((await results.read(id))!.assistant, isNull);
      final done = await notifier.accept(r.id, replace: true);
      expect((done as SaveDone).replaced, id);
      expect((await results.read(id))!.assistant, 'Claude Desktop');
      expect(await results.undo(id), isTrue);
      expect((await results.read(id))!.assistant, isNull);
    });

    test('while the app summarises the clip, the request waits', () async {
      final c = make(busy: {_talk});
      final r = _summary(_talk);
      await files.write(r);
      final p = await shown(c, r.id);
      expect(p.busy, isTrue);
      final notifier = c.read(pendingSavesProvider.notifier);
      expect(await notifier.accept(r.id), isA<SaveBusy>());
      await notifier.acceptAll();
      expect(await files.waiting(), 1);
    });

    test('one written for another language than the app shows is '
        'dropped', () async {
      final c = make(language: 'ar');
      final r = _summary(_talk);
      await files.write(r);
      await until(() => !files.fileOf(r.id).existsSync());
      expect(c.read(pendingSavesProvider), isEmpty);
    });
  });

  test('**the guard**: the snapshot names each clip\'s card, in the '
      'language summaries are shown in', () {
    final entries = linkEntries(
      items: [_item(_talk, 'Talks'), _item(_home, 'Home')],
      playlists: const [],
      transcriptsOf: (_) => const [],
      filesOnDisk: const {},
      cardUrls: {_talk},
      cardLanguage: 'ar',
    );
    final snap = buildSnapshot(
      entries: entries,
      scope: const LinkScope.wholeLibrary(),
      serverHosts: const {},
      now: _now,
      summaryLanguage: 'ar',
    );
    expect(snap.summaryLanguage, 'ar');
    expect(
      snap.clip(clipIdFor(_talk))!.card,
      ArtifactId(ClipCard.kind, _talk, 'ar').fileName,
    );
    expect(snap.clip(clipIdFor(_home))!.card, isNull);
  });

  group('the page', () {
    final talk = _item(_talk, 'Talks');
    final home = _item(_home, 'Home');
    final check = SummaryCheck(
      card: const ClipCard(
        summary: _paragraph,
        basis: CardBasis(source: 'captions', language: 'en'),
        points: [(at: Duration(seconds: 60), text: 'Test the restore.')],
        mentions: [
          CardMention(
            name: 'restic',
            kind: MentionKind.tool,
            evidence: MentionEvidence.spoken,
          ),
        ],
      ),
    );
    final fresh = PendingSave(
      request: _summary(_home),
      items: [home],
      summary: check,
    );
    final over = PendingSave(
      request: _summary(_talk),
      items: [talk],
      summary: SummaryCheck(card: check.card, existing: _card(_talk)),
    );

    ShellHarness harness(_Held held) => ShellHarness(
      library: [talk, home],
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

    Future<_Held> open(WidgetTester tester) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      final held = _Held([fresh, over]);
      await tester.pumpWidget(harness(held).app());
      await tester.pumpAndSettle();
      await go(tester);
      return held;
    }

    testWidgets('**the guard**: each says what accepting does, and "accept '
        'all" counts only the one that replaces nothing', (tester) async {
      final held = await open(tester);
      expect(
        find.textContaining('The assistant asks to save a summary'),
        findsOneWidget,
      );
      expect(find.text('Summary of “\u2068Home\u2069”'), findsOneWidget);
      expect(find.textContaining('No summary yet'), findsOneWidget);
      expect(find.text('Summary of “\u2068Talks\u2069”'), findsOneWidget);
      expect(
        find.textContaining('Has a summary · this one would replace it'),
        findsOneWidget,
      );
      await tester.tap(find.text('Accept those that replace nothing (1)'));
      await tester.pumpAndSettle();
      expect(held.accepted, [(fresh.id, false)]);
    });

    testWidgets('the one that replaces opens with the summary, the warning, '
        'and Keep beside Replace', (tester) async {
      final held = await open(tester);
      await tester.tap(find.text('Accept').last);
      await tester.pumpAndSettle();
      expect(
        find.text('The assistant wants to save a summary'),
        findsOneWidget,
      );
      expect(find.text(_paragraph), findsOneWidget);
      expect(find.text('Test the restore.'), findsOneWidget);
      expect(find.textContaining('Undo brings it back'), findsOneWidget);
      expect(find.text('Keep the current one'), findsOneWidget);
      // Nothing was saved by the row's own button.
      expect(held.accepted, isEmpty);
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();
      expect(held.accepted, [(over.id, true)]);
      expect(
        find.text('Summary of “\u2068Talks\u2069” replaced'),
        findsOneWidget,
      );
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('Keep the current one saves nothing', (tester) async {
      final held = await open(tester);
      await tester.tap(find.text('Summary of “\u2068Talks\u2069”'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep the current one'));
      await tester.pumpAndSettle();
      expect(held.declined, [over.id]);
      expect(held.accepted, isEmpty);
    });

    testWidgets('the dialog fits every window, text size and language', (
      tester,
    ) async {
      await expectNoOverflow(
        tester,
        () => harness(_Held([fresh, over])).app(),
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

  testWidgets('**the guard**: a summary an assistant saved says so, at its '
      'head and its foot', (tester) async {
    final card = _card(_talk, assistant: 'Claude Desktop');
    await tester.pumpWidget(
      MTDesktopApp(
        child: MaterialApp(
          theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SummaryCard(
              title: 'Talks',
              artifact: card,
              card: ClipCard.fromJson(card.data)!,
              player: FakePlayer(),
              stale: false,
              onRegenerate: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('From the assistant'), findsOneWidget);
    expect(
      find.textContaining('Saved by your assistant · \u2068Claude Desktop'),
      findsOneWidget,
    );
    expect(find.textContaining('AI-generated'), findsNothing);
  });
}

/// The requests, set by the test; accepting and declining are recorded.
class _Held extends PendingSaves {
  _Held(this.saves);

  final List<PendingSave> saves;
  final accepted = <(String, bool)>[];
  final declined = <String>[];

  @override
  List<PendingSave> build() => saves;

  @override
  Future<SaveOutcome> accept(
    String id, {
    Set<String>? only,
    bool replace = false,
  }) async {
    accepted.add((id, replace));
    final s = state.firstWhere((x) => x.id == id);
    state = [...state.where((x) => x.id != id)];
    return SaveDone(
      added: 1,
      replaced: s.replaces ? s.summary!.existing!.id : null,
    );
  }

  @override
  Future<void> decline(String id) async {
    declined.add(id);
    state = [...state.where((x) => x.id != id)];
  }
}
