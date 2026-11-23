import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/auto_tags_data.dart';
import 'package:metube_super/features/ai/auto_tags_screen.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/library/widgets/tag_filter_section.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/tags/auto_tags_section.dart';
import 'package:metube_super/features/tags/item_tags_sheet.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _key = 'sk-test0000aaaa1111bbbb2222';
const _a = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
const _b = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';

LibraryItem _clip(String url, String title, {List<String> tags = const []}) =>
    LibraryItem(
      canonicalUrl: url,
      title: title,
      uploader: 'Lab Hour',
      onServer: true,
      serverFilename: '$title.mp4',
      timestamp: DateTime(2026, 11, 20),
      tags: tags,
    );

/// Gives the clip asked about "Tech", counting what it was asked.
final class _Tagger implements AiTransport {
  final sent = <String>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    final body = request.body ?? '';
    sent.add(body);
    final Object answer = body.contains('choose the topic tags')
        ? {
            'tags': ['Tech'],
          }
        : {
            'clips': [
              {
                'n': 1,
                'tags': [
                  {'tag': 'Tech', 'confidence': 0.9},
                ],
                'new': null,
              },
            ],
          };
    return AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body: jsonEncode({
        'model': 'deepseek-flash',
        'choices': [
          {
            'message': {'content': jsonEncode(answer)},
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 300, 'completion_tokens': 40},
      }),
    );
  }
}

void main() {
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late _Tagger provider;

  setUp(() async {
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    provider = _Tagger();
    await AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
        models: const {AiTask.tags: 'deepseek-flash'},
      ),
      key: AiSecret(_key),
    );
  });

  /// The computer's tags, as sync brought them.
  Future<void> fromComputer() async {
    final store = AutoTagStore(store: prefs, mutex: PrefsMutex());
    await store.addWords([
      const AutoTagWord(id: 's:tech', name: 'Tech', starter: 'tech'),
      const AutoTagWord(id: 'w:home lab', name: 'Home lab'),
    ]);
    await store.put(_a, const [
      AutoTag(id: 's:tech', confidence: 0.9),
      AutoTag(id: 'w:home lab', confidence: 0.8),
    ], from: AutoTagBasis.title);
  }

  Widget host(Widget home, {Locale locale = const Locale('en')}) =>
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          secretStoreProvider.overrideWithValue(secrets),
          initialSettingsProvider.overrideWithValue(const SuperSettings()),
          aiTransportProvider.overrideWithValue((_) => provider),
          libraryItemsProvider.overrideWith(
            (ref) async => [
              _clip(_a, 'Home Lab Hour, episode 12', tags: ['Courses']),
              _clip(_b, 'Sourdough from scratch'),
            ],
          ),
          transcriptsRootProvider.overrideWith(
            (ref) async => Directory.systemTemp.createTempSync('mtf_tags'),
          ),
          loggerProvider.overrideWithValue(
            MTLogger(filePath: '${Directory.systemTemp.path}/mtf_tags.log'),
          ),
        ],
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: home,
        ),
      );

  Widget sheetHost(List<String> urls, {Locale locale = const Locale('en')}) =>
      host(
        Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showItemTagsSheet(context, ref, urls),
              child: const Text('open'),
            ),
          ),
        ),
        locale: locale,
      );

  Future<MTLocalizations> openSheet(
    WidgetTester tester,
    List<String> urls,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(384, 823);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(sheetHost(urls));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.text('open')));
  }

  group('fits every phone, tablet and text size', () {
    testWidgets('the automatic tags of a clip', (tester) async {
      await fromComputer();
      await prefs.setBool(AutoTagsHere.key, true);
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(
          tester,
          () => host(
            Scaffold(
              body: SingleChildScrollView(
                child: AutoTagsSection(url: _a, onKept: () {}),
              ),
            ),
            locale: locale,
          ),
        );
      }
    });

    testWidgets('the page', (tester) async {
      await fromComputer();
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(
          tester,
          () => host(const AutoTagsScreen(), locale: locale),
        );
      }
    });
  });

  testWidgets('**the guard**: the computer\'s tags show on the phone, with '
      '"keep it" making one the user\'s own', (tester) async {
    await fromComputer();
    final l = await openSheet(tester, [_a]);
    expect(find.text('# ${l.aiStarterTech}'), findsOneWidget);
    await tester.tap(find.text(l.autoTagsKeep).first);
    await tester.pumpAndSettle();
    final own = jsonDecode((await prefs.getString('tags_index'))!) as Map;
    expect(own[_a], contains(l.aiStarterTech));
    // Lets the library's reload, started by the change, finish.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('**the guard**: the cross takes one off for good', (
    tester,
  ) async {
    await fromComputer();
    final l = await openSheet(tester, [_a]);
    await tester.tap(find.byTooltip(l.autoTagsRemoveOne).first);
    await tester.pumpAndSettle();
    final store = AutoTagStore(store: prefs, mutex: PrefsMutex());
    await store.put(_a, const [
      AutoTag(id: 's:tech', confidence: 0.99),
      AutoTag(id: 'w:home lab', confidence: 0.8),
    ], from: AutoTagBasis.text);
    expect((await store.read()).of(_a).map((t) => t.id), ['w:home lab']);
  });

  testWidgets('**the guard**: "tag this clip" only once this phone tags, '
      'and it sends one clip', (tester) async {
    var l = await openSheet(tester, [_b]);
    expect(find.text(l.autoTagsTagThis), findsNothing);
    expect(find.text(l.autoTagsSection), findsNothing);
    // A fresh app, so the switch is read again.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await prefs.setBool(AutoTagsHere.key, true);
    l = await openSheet(tester, [_b]);
    await tester.tap(find.text(l.autoTagsTagThis));
    // The requests, the store and the reads are real work: given time.
    for (var i = 0; i < 40 && provider.sent.length < 2; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(provider.sent, hasLength(2), reason: 'the list, then the clip');
    expect('. Title: '.allMatches(provider.sent.last).length, 1);
    final view = await AutoTagStore(store: prefs, mutex: PrefsMutex()).read();
    expect(view.of(_b), isNotEmpty);
  });

  testWidgets('a selection of clips shows no automatic section', (
    tester,
  ) async {
    await fromComputer();
    final l = await openSheet(tester, [_a, _b]);
    expect(find.text(l.autoTagsSection), findsNothing);
  });

  testWidgets('**the guard**: the filter offers the AI\'s tags with their '
      'counts, and one by its name finds the clip', (tester) async {
    await fromComputer();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(
        const Scaffold(body: SingleChildScrollView(child: TagFilterSection())),
      ),
    );
    await tester.pumpAndSettle();
    final c = tester.element(find.byType(TagFilterSection));
    final l = MTLocalizations.of(c);
    expect(find.text(l.autoTagsSection), findsOneWidget);
    expect(find.textContaining('Home lab'), findsOneWidget);
    final ref = ProviderScope.containerOf(c);
    ref.listen(visibleLibraryProvider, (_, _) {});
    ref.read(libraryViewProvider.notifier).cycleTag('Home lab');
    await tester.pumpAndSettle();
    final shown = ref.read(visibleLibraryProvider).valueOrNull ?? const [];
    expect(shown.map((i) => i.canonicalUrl), [_a]);
  });
}
