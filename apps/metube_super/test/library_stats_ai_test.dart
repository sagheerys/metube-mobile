import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/auto_tags_data.dart';
import 'package:metube_super/features/ai/card_data.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/stats/library_stats_screen.dart';
import 'package:metube_super/features/stats/stats_ai_parts.dart';
import 'package:metube_super/features/stats/stats_data.dart';
import 'package:metube_super/features/stats/stats_parts.dart';
import 'package:metube_super/features/stats/stats_usage.dart';
import 'package:metube_super/features/tags/auto_tags_section.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show PlaybackPositionStore;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// **Guard: «Your library» with the AI beside it.** The AI's figures and
/// the month's use show only with a provider set up and AI on; without a
/// provider a quiet offer takes their place, and with AI stopped a plain
/// word. The top tags and the clips begun and left show either way.
void main() {
  const a = 'https://youtu.be/aaaaaaaaaaa';
  const b = 'https://youtu.be/bbbbbbbbbbb';
  const c = 'https://youtu.be/ccccccccccc';
  const d = 'https://youtu.be/ddddddddddd';
  LibraryItem clip(String url, String name, {List<String> tags = const []}) =>
      LibraryItem(
        canonicalUrl: url,
        title: 'Clip $name',
        uploader: 'Rivers',
        onServer: true,
        serverFilename: '$name.mp4',
        sizeBytes: 10 * 1024 * 1024,
        duration: const Duration(minutes: 30),
        timestamp: DateTime(2026, 10, 1),
        tags: tags,
      );
  final library = [
    clip(a, 'a', tags: ['Tech', 'Coffee']),
    clip(b, 'b', tags: ['Tech']),
    clip(c, 'c'),
    clip(d, 'd'),
  ];

  Transcript translation(String url, String language) => Transcript(
    canonicalUrl: url,
    language: language,
    source: Transcript.translation,
    fetchedAt: DateTime(2026, 11),
    segments: const [
      TranscriptSegment(
        start: Duration.zero,
        end: Duration(seconds: 2),
        text: 'words',
      ),
    ],
  );

  const month = AiMonth({
    'summary': AiTally(input: 4000, output: 600),
    'translation': AiTally(input: 2000, output: 800),
    'tags': AiTally(input: 1500, output: 300),
    'questions': AiTally(input: 700, output: 100),
  }, {});

  late MemoryKeyValueStore prefs;
  late ProviderContainer container;

  /// The phone as a test finds it: a provider set up or not, and two
  /// clips begun and left, the later stopped at 2:14; one played to the
  /// end, whose point was cleared.
  Future<void> prepare({bool provider = true}) async {
    prefs = MemoryKeyValueStore();
    final mutex = PrefsMutex();
    if (provider) {
      await AiProviderStore(
        store: prefs,
        secrets: MemorySecretStore(),
        mutex: mutex,
      ).save(
        AiProviderSettings(
          templateId: 'deepseek',
          address: AiTemplates.deepSeek.address,
          addedAt: DateTime(2026, 11, 20),
        ),
      );
    }
    PlaybackPositionStore at(DateTime when) =>
        PlaybackPositionStore(store: prefs, mutex: mutex, clock: () => when);
    const length = Duration(minutes: 30);
    await at(DateTime(2026, 11, 1))
        .save(d, const Duration(minutes: 1), duration: length);
    await at(DateTime(2026, 11, 2))
        .save(c, const Duration(minutes: 2, seconds: 14), duration: length);
    await at(DateTime(2026, 11, 3)).save(b, length, duration: length);
  }

  Widget host({
    bool off = false,
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
  }) {
    container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(prefs),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(
          const SuperSettings(activeUrl: 'http://nas.local:8081'),
        ),
        initialAiOffProvider.overrideWithValue(off),
        libraryItemsProvider.overrideWith((ref) async => library),
        cardUrlsProvider.overrideWith((ref) async => {a, b}),
        transcriptIndexProvider.overrideWith(
          (ref) async => TranscriptIndex()
            ..add(translation(a, 'ar'))
            ..add(translation(b, 'ar'))
            ..add(translation(b, 'es')),
        ),
        autoTagViewProvider.overrideWith(
          (ref) async => const AutoTagView(
            words: {
              'w:music': AutoTagWord(id: 'w:music', name: 'Music'),
              'w:tech': AutoTagWord(id: 'w:tech', name: 'Tech'),
            },
            byClip: {
              c: [AutoTag(id: 'w:music', confidence: 0.9)],
              d: [AutoTag(id: 'w:tech', confidence: 0.9)],
            },
          ),
        ),
        statsScreenNamesProvider.overrideWith(
          (ref) async => {TranscriptStore.nameFor(c, 'screen')},
        ),
        aiUsageProvider.overrideWith((ref) async => month),
      ],
    );
    addTearDown(container.dispose);
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: mtTheme(MTVariant.superApp, brightness),
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        routerConfig: GoRouter(
          initialLocation: '/stats',
          routes: [
            GoRoute(path: '/', builder: (_, _) => const Text('LIBRARY')),
            GoRoute(
              path: '/settings/provider',
              builder: (_, _) => const Text('PROVIDER'),
            ),
            GoRoute(
              path: '/stats',
              builder: (_, _) => const LibraryStatsScreen(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> show(WidgetTester tester, {bool off = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 3200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(off: off));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The card whose heading holds [heading].
  Finder cardOf(String heading) => find.ancestor(
    of: find.textContaining(heading),
    matching: find.byType(StatsCard),
  );

  testWidgets('**the guard**: the AI in the library shows only with a '
      'provider set up and AI on', (tester) async {
    await prepare();
    await show(tester);
    expect(find.text('AI in your library'), findsOneWidget);
    expect(find.text('2 of 4 clips'), findsOneWidget);
    expect(find.textContaining('العربية 2'), findsOneWidget);
    expect(find.textContaining('Español 1'), findsOneWidget);
    expect(find.textContaining('2 tagged'), findsOneWidget);
    expect(find.textContaining('2 untagged'), findsOneWidget);
    expect(find.text('1 clip'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('AI features, if you want them'), findsNothing);
    expect(find.text('AI is off'), findsNothing);
  });

  testWidgets('**the guard**: the summarized figure joins the three only '
      'with a provider, and they sit two by two on a phone', (tester) async {
    await prepare();
    await show(tester);
    expect(find.text('Summarized'), findsOneWidget);
    expect(find.text('2 of 4'), findsOneWidget);
    expect(find.byType(StatsFigures), findsNWidgets(2));

    await prepare(provider: false);
    await show(tester);
    expect(find.text('Summarized'), findsNothing);
    expect(find.text('2 of 4'), findsNothing);
    // The three of today, in their one row.
    final figures = tester.widget<StatsFigures>(find.byType(StatsFigures));
    expect(figures.figures, hasLength(3));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('**the guard**: without a provider, one quiet offer and no '
      'figures; its button opens the provider page', (tester) async {
    await prepare(provider: false);
    await show(tester);
    expect(find.text('AI features, if you want them'), findsOneWidget);
    expect(find.textContaining('Optional, and the app is complete'), findsOne);
    expect(find.text('2 of 4 clips'), findsNothing);
    expect(find.byType(StatsUsageCard), findsNothing);
    await tester.tap(find.text('Add a key'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('PROVIDER'), findsOneWidget);
  });

  testWidgets('**the guard**: with AI stopped, a plain word and no button, '
      'no figures and no use', (tester) async {
    await prepare();
    await show(tester, off: true);
    expect(find.text('AI is off'), findsOneWidget);
    expect(find.textContaining('What was made before is kept'), findsOne);
    expect(find.text('Add a key'), findsNothing);
    expect(find.text('2 of 4 clips'), findsNothing);
    expect(find.text('Summarized'), findsNothing);
    expect(find.byType(StatsUsageCard), findsNothing);
  });

  testWidgets('**the guard**: the month bar is split by task from the '
      "ledger's month", (tester) async {
    await prepare();
    await show(tester);
    final card = find.byType(StatsUsageCard);
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.textContaining(text));
    expect(inCard('10,000'), findsOneWidget);
    for (final share in [
      'Summary',
      for (final n in [46, 28, 18, 8]) mtLtrRun('$n%'),
    ]) {
      expect(inCard(share), findsOneWidget, reason: share);
    }
    final segments = find.descendant(
      of: card,
      matching: find.byWidgetPredicate(
        (w) => w is Expanded && w.child is ColoredBox,
      ),
    );
    expect(segments, findsNWidgets(4));
    expect(tester.widget<Expanded>(segments.first).flex, 460);
    // Drawn, not only laid out: each part has the bar's height.
    expect(tester.getSize(segments.first).height, greaterThan(0));
  });

  testWidgets('**the guard**: a top tag opens the library filtered to it, '
      "and the AI's own keeps its dashed edge", (tester) async {
    await prepare(provider: false);
    await show(tester);
    expect(find.text('Top tags'), findsOneWidget);
    // Music only the AI gave; Tech the user gave too, so it is theirs.
    expect(find.byType(AutoTagChip), findsOneWidget);
    expect(find.textContaining('# Music'), findsOneWidget);
    await tester.tap(find.textContaining('# Tech'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('LIBRARY'), findsOneWidget);
    expect(container.read(libraryViewProvider).tags, {'Tech'});
  });

  testWidgets('**the guard**: "not finished" lists the clips with a resume '
      'point, the last stopped first, and not one played to the end', (
    tester,
  ) async {
    await prepare(provider: false);
    await show(tester);
    expect(find.text('Worth a look'), findsOneWidget);
    final list = cardOf('Not finished');
    expect(list, findsOneWidget);
    Finder row(String title) =>
        find.descendant(of: list, matching: find.text(title));
    expect(row('Clip c'), findsOneWidget);
    expect(row('Clip d'), findsOneWidget);
    expect(row('Clip b'), findsNothing);
    expect(row('Clip a'), findsNothing);
    expect(
      tester.getTopLeft(row('Clip c')).dy,
      lessThan(tester.getTopLeft(row('Clip d')).dy),
    );
    expect(
      find.descendant(of: list, matching: find.textContaining('2:14')),
      findsOneWidget,
    );
  });

  group('the counts', () {
    test('a translation counts its clip once, and each language', () {
      final s = aiStatsOf(
        library,
        cards: {a, 'https://youtu.be/gone'},
        translations: (url) => switch (url) {
          a => ['ar', 'ar'],
          b => ['ar', 'es'],
          _ => const [],
        },
        tagged: (url) => url == c,
        screen: (_) => false,
      );
      expect(s.summarised, 1);
      expect(s.translated, 2);
      expect(s.languages.first, (language: 'ar', clips: 2));
      expect(s.tagged, 1);
    });

    test("a tag the user and the AI both gave counts its clip once", () {
      final top = topTagsOf(library, {
        a: ['Tech'],
        c: ['Music'],
      });
      expect(top.first, (name: 'Tech', count: 2, auto: false));
      expect(top.where((t) => t.auto).single.name, 'Music');
    });

    test('past four parts the smallest are summed into one', () {
      const busy = AiMonth({
        'summary': AiTally(input: 50),
        'translation': AiTally(input: 40),
        'tags': AiTally(input: 30),
        'hearing': AiTally(input: 20),
        'screen': AiTally(input: 10),
        'questions': AiTally(),
      }, {});
      final parts = usageOf(busy);
      expect(parts, hasLength(4));
      expect(parts.last, (task: null, tokens: 30));
    });
  });

  group('the page holds on every device and text scale', () {
    for (final (name, provider, off) in [
      ('with a provider', true, false),
      ('without a provider', false, false),
      ('with AI stopped', true, true),
    ]) {
      testWidgets(name, (tester) async {
        await prepare(provider: provider);
        for (final locale in const [Locale('en'), Locale('ar')]) {
          for (final brightness in Brightness.values) {
            await expectNoOverflow(
              tester,
              () => host(off: off, locale: locale, brightness: brightness),
            );
          }
        }
        // The last round drew the page whole, with its AI part as meant.
        expect(
          find.byType(provider && !off ? StatsAiCard : StatsAiNote),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  });
}
