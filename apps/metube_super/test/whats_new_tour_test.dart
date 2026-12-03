import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/settings/settings_sections.dart';
import 'package:metube_super/features/update/update_section.dart';
import 'package:metube_super/features/update/update_state.dart';
import 'package:metube_super/features/update/whats_new_cards.dart';
import 'package:metube_super/features/update/whats_new_prompt.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'device_matrix.dart';

/// "What's new" as a tour of pictures, for a version that has cards; the
/// text sheet for every other version is tested in whats_new_test.
const _notes = '''
## Added

- **Summaries, questions and translation, if you want them.**
''';

/// A provider page that answers at once, set up or not.
class _Provider extends AiProviderController {
  _Provider({required this.ready});

  final bool ready;

  @override
  Future<AiProviderState> build() async => ready
      ? AiProviderState(
          settings: AiProviderSettings(
            templateId: 'deepseek',
            address: AiTemplates.deepSeek.address,
            addedAt: DateTime(2026, 11, 20),
          ),
          keySaved: true,
        )
      : const AiProviderState();
}

void main() {
  final en = lookupMTLocalizations(const Locale('en'));
  late MemoryKeyValueStore store;

  setUp(() {
    store = MemoryKeyValueStore();
    PackageInfo.setMockInitialValues(
      appName: 'MeTube',
      packageName: 'com.yasir.test',
      version: '2.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  Future<ProviderContainer> updated({
    String version = '2.8.0',
    bool ready = false,
    String seen = '2.7.1',
  }) async {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(store),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        installedVersionProvider.overrideWith((ref) async => (version, true)),
        aiProviderStateProvider.overrideWith(() => _Provider(ready: ready)),
        updateCheckerProvider.overrideWithValue(
          UpdateChecker(
            assetMarker: 'super',
            fetch: (uri) async => throw Exception('offline'),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    final prefs = c.read(updatePrefsProvider);
    await prefs.setLastSeenVersion(seen);
    await prefs.saveNotes(version, _notes);
    return c;
  }

  WhatsNewOutcome? outcome;

  Widget host(ProviderContainer c, {Locale locale = const Locale('en')}) {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Consumer(
            builder: (context, ref, _) => Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    TextButton(
                      onPressed: () async =>
                          outcome = await maybeShowWhatsNew(context, ref),
                      child: const Text('launch'),
                    ),
                    const UpdateSection(),
                  ],
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: SettingsPane.provider.route,
          builder: (_, _) => const Scaffold(body: Text('provider page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    return UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        routerConfig: router,
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
      ),
    );
  }

  Future<void> launch(WidgetTester tester) async {
    outcome = null;
    await tester.tap(find.text('launch'));
    await tester.pumpAndSettle();
  }

  Future<void> toLastCard(WidgetTester tester) async {
    while (find.text(en.next).evaluate().isNotEmpty) {
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('**the guard**: 2.8.0 opens the tour, its six cards in order, '
      'and not the text sheet', (tester) async {
    await tester.pumpWidget(host(await updated()));
    await launch(tester);
    expect(outcome, WhatsNewOutcome.shown);
    expect(find.byType(MTTourPager), findsOneWidget);
    expect(find.byType(MTWhatsNewSheet), findsNothing);
    final titles = <String>[];
    while (true) {
      titles.add(
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(MTTourText),
                matching: find.byType(Text),
              ),
            )
            .first
            .data!,
      );
      if (find.text(en.next).evaluate().isEmpty) break;
      await tester.tap(find.text(en.next));
      await tester.pumpAndSettle();
    }
    expect(titles, [
      en.tourAiTitle,
      en.tourSummaryTitle,
      en.tourAskTitle,
      en.tourTranslateTitle,
      en.tourScreenTitle,
      en.tourKeyTitle,
    ]);
  });

  testWidgets('**the guard**: a version without cards keeps the text sheet', (
    tester,
  ) async {
    await tester.pumpWidget(host(await updated(version: '2.7.2')));
    await launch(tester);
    expect(find.byType(MTWhatsNewSheet), findsOneWidget);
    expect(find.byType(MTTourPager), findsNothing);
  });

  testWidgets('**the guard**: the pictures are the reader\'s language, and '
      '"New" is on the features alone', (tester) async {
    for (final (locale, lang) in [
      (const Locale('ar'), 'ar'),
      (const Locale('en'), 'en'),
    ]) {
      late List<MTTourCard> cards;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              cards = superTourFor(context, '2.8.0')!;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(cards.map((c) => c.image), [
        for (final id in ['ai', 'summary', 'ask', 'translate', 'screen', 'key'])
          'assets/whats_new/2.8.0/${id}_$lang.webp',
      ]);
      expect(cards.map((c) => c.isNew), [false, true, true, true, true, false]);
      // Every picture named here is shipped.
      for (final card in cards) {
        expect(File(card.image).existsSync(), isTrue, reason: card.image);
      }
    }
  });

  testWidgets('**the guard**: Skip closes the tour, and the version is '
      'marked seen once', (tester) async {
    final c = await updated();
    await tester.pumpWidget(host(c));
    await launch(tester);
    await tester.tap(find.text(en.tourSkip));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(await c.read(updatePrefsProvider).lastSeenVersion(), '2.8.0');

    await launch(tester);
    expect(outcome, WhatsNewOutcome.nothing);
    expect(find.byType(MTTourPager), findsNothing);
  });

  testWidgets('**the guard**: "All changes" closes the tour and opens the '
      'notes as text', (tester) async {
    await tester.pumpWidget(host(await updated()));
    await launch(tester);
    await toLastCard(tester);
    await tester.tap(find.text(en.tourAllChanges));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(find.byType(MTWhatsNewSheet), findsOneWidget);
    expect(find.textContaining('Summaries, questions'), findsOneWidget);
  });

  testWidgets('**the guard**: with no provider, the last card adds a key on '
      'the provider page', (tester) async {
    await tester.pumpWidget(host(await updated()));
    await launch(tester);
    await toLastCard(tester);
    expect(find.text(en.tourTryNow), findsNothing);
    await tester.tap(find.text(en.aiProviderAddKey));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(find.text('provider page'), findsOneWidget);
  });

  testWidgets('**the guard**: with a provider set up, the last card says try '
      'it now and stays where it was', (tester) async {
    await tester.pumpWidget(host(await updated(ready: true)));
    await launch(tester);
    await toLastCard(tester);
    expect(find.text(en.aiProviderAddKey), findsNothing);
    await tester.tap(find.text(en.tourTryNow));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsNothing);
    expect(find.text('provider page'), findsNothing);
    expect(find.text('launch'), findsOneWidget);
  });

  testWidgets('**the guard**: About opens the tour again for a version with '
      'cards', (tester) async {
    await tester.pumpWidget(host(await updated(seen: '2.8.0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.whatsNewThisVersion));
    await tester.pumpAndSettle();
    expect(find.byType(MTTourPager), findsOneWidget);
    expect(find.text(en.tourAiTitle), findsOneWidget);
  });

  testWidgets('**device matrix**: the tour fits every phone and tablet, by '
      'day and by night, in both languages', (tester) async {
    late List<MTTourCard> six;
    // The first card shows Skip and Next; a tour of one card shows the
    // last card's buttons on its first page.
    for (final only in [false, true]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final brightness in Brightness.values) {
          await expectNoOverflow(
            tester,
            () => KeyedSubtree(
              key: UniqueKey(),
              child: MaterialApp(
                theme: mtTheme(MTVariant.superApp, brightness),
                locale: locale,
                localizationsDelegates: MTLocalizations.localizationsDelegates,
                supportedLocales: MTLocalizations.supportedLocales,
                home: Builder(
                  builder: (context) {
                    six = superTourFor(context, '2.8.0')!;
                    return Scaffold(
                      body: _OpensTour(cards: () => only ? [six.last] : six),
                    );
                  },
                ),
              ),
            ),
          );
          expect(find.byType(MTTourPager), findsOneWidget);
        }
      }
    }
  });
}

/// Opens the tour's sheet as the app does, once it is on screen.
class _OpensTour extends StatefulWidget {
  const _OpensTour({required this.cards});

  final List<MTTourCard> Function() cards;

  @override
  State<_OpensTour> createState() => _OpensTourState();
}

class _OpensTourState extends State<_OpensTour> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showMTTourSheet(
        context,
        version: '2.8.0',
        cards: widget.cards(),
        primaryLabel: context.mtl.aiProviderAddKey,
      );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
