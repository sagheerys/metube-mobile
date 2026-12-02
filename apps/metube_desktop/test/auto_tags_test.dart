import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/auto_tag_runner.dart';
import 'package:metube_desktop/data/ai/auto_tags_data.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/clip/tags_dialog.dart';
import 'package:metube_desktop/features/settings/provider/auto_tags_pane.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

const _key = 'sk-test0000aaaa1111bbbb2222';

/// The page's own switch, not the one that stops all AI beside the list.
final _tagsSwitch = find.descendant(
  of: find.byType(AutoTagsPane),
  matching: find.byType(MTSwitch),
);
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

/// A provider that names a list in round one and gives every clip "Tech"
/// in round two, counting what it was asked.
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
            'tags': ['Tech', 'Home lab'],
          }
        : {
            'clips': [
              for (var n = 1; n <= '. Title: '.allMatches(body).length; n++)
                {
                  'n': n,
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
        'id': 'x',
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

/// A store that counts the questions about one clip, each of which reads
/// the whole folder.
final class _CountingStore extends TranscriptStore {
  _CountingStore(super.root);

  var oneClip = 0;

  @override
  Future<List<Transcript>> readFor(String canonicalUrl) {
    oneClip++;
    return super.readFor(canonicalUrl);
  }
}

void main() {
  late MemorySecretStore secrets;
  late _Tagger provider;
  setUp(() {
    secrets = MemorySecretStore();
    provider = _Tagger();
  });

  Future<ShellHarness> harness({
    List<LibraryItem>? library,
    bool on = false,
    List<Override> more = const [],
  }) async {
    final h = ShellHarness(
      library:
          library ??
          [
            _clip(_a, 'Home Lab Hour, episode 12', tags: ['Courses']),
            _clip(_b, 'Sourdough from scratch'),
          ],
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        playlistsProvider.overrideWith((ref) async => const []),
        secretStoreProvider.overrideWithValue(secrets),
        aiTransportProvider.overrideWithValue((_) => provider),
        ...more,
      ],
    );
    await AiProviderStore(
      store: h.store,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
        models: const {AiTask.tags: 'deepseek-flash'},
      ),
      key: AiSecret(_key),
    );
    if (on) {
      await h.store.setBool(AutoTagsOn.key, true);
      final store = AutoTagStore(store: h.store, mutex: PrefsMutex());
      await store.addWords([
        const AutoTagWord(id: 's:tech', name: 'Tech', starter: 'tech'),
        const AutoTagWord(id: 'w:home lab', name: 'Home lab'),
      ]);
      await store.put(_a, const [
        AutoTag(id: 's:tech', confidence: 0.9),
        AutoTag(id: 'w:home lab', confidence: 0.8),
      ], from: AutoTagBasis.title);
    }
    return h;
  }

  Future<void> goTags(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go(EmberSettingsPane.autoTags.route);
  }

  Future<MTLocalizations> open(WidgetTester tester, ShellHarness h) async {
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await goTags(tester);
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
  }

  group('fits every window, text size and language', () {
    testWidgets('the page, off and on', (tester) async {
      for (final on in [false, true]) {
        final h = await harness(on: on);
        await expectNoOverflow(tester, h.app, then: goTags);
      }
    });

    testWidgets('the tags dialog with the automatic ones', (tester) async {
      final h = await harness(on: true);
      await expectNoOverflow(
        tester,
        h.app,
        then: (tester) async {
          final c = tester.element(find.byType(EmberSidebar));
          showTagsDialog(c, _a);
          await tester.pumpAndSettle();
        },
      );
    });
  });

  testWidgets('**the guard**: turned on, nothing is sent before the user '
      'says which; then the library is tagged from the list', (tester) async {
    final h = await harness();
    final l = await open(tester, h);
    await tester.tap(_tagsSwitch);
    await tester.pumpAndSettle();
    expect(find.text(l.autoTagsActTitle), findsOneWidget);
    expect(provider.sent, isEmpty);
    await tester.tap(find.text(l.autoTagsTagLibrary));
    await tester.pumpAndSettle();
    expect(provider.sent, hasLength(2), reason: 'the list, then one batch');
    expect(provider.sent.first, contains('choose the topic tags'));
    expect(find.textContaining(l.autoTagsTagged(2)), findsOneWidget);
    expect(find.text(l.aiStarterTech), findsOneWidget);
  });

  testWidgets('**the guard**: the way back to the provider page points '
      'back in Arabic too (right)', (tester) async {
    ShellHarness.useArabic(tester);
    final l = await open(tester, await harness());
    final back = tester.widget<MTLinkButton>(
      find.widgetWithText(MTLinkButton, l.aiProviderTitle),
    );
    expect(back.matchTextDirection, isTrue);
  });

  testWidgets('**the guard**: cancelled, nothing is sent', (tester) async {
    final h = await harness();
    final l = await open(tester, h);
    await tester.tap(_tagsSwitch);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    expect(provider.sent, isEmpty);
    expect(await h.store.getBool(AutoTagsOn.key), isNot(isTrue));
  });

  group('turned off', () {
    for (final delete in [false, true]) {
      testWidgets(
        delete
            ? '**the guard**: "delete them" erases the AI\'s tags and not '
                  'the user\'s'
            : '"hide them" keeps them for next time',
        (tester) async {
          final h = await harness(on: true);
          final l = await open(tester, h);
          await h.store.setString(
            'tags_index',
            jsonEncode({
              _a: ['Courses'],
            }),
          );
          final before = await h.store.getString('tags_index');
          expect(before, contains('Courses'));
          await tester.tap(_tagsSwitch);
          await tester.pumpAndSettle();
          if (delete) await tester.tap(find.text(l.autoTagsDelete));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l.autoTagsOffGo));
          await tester.pumpAndSettle();
          final kept = await AutoTagStore(
            store: h.store,
            mutex: PrefsMutex(),
          ).read();
          expect(kept.isEmpty, delete);
          expect(await h.store.getString('tags_index'), before);
          expect(await h.store.getBool(AutoTagsOn.key), isFalse);
        },
      );
    }
  });

  group('on one clip', () {
    Future<MTLocalizations> dialog(WidgetTester tester, ShellHarness h) async {
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      final c = tester.element(find.byType(EmberSidebar));
      showTagsDialog(c, _a);
      await tester.pumpAndSettle();
      return MTLocalizations.of(c);
    }

    testWidgets('**the guard**: "keep it" makes it the user\'s own tag', (
      tester,
    ) async {
      final h = await harness(on: true);
      final l = await dialog(tester, h);
      await tester.tap(find.text(l.autoTagsKeep).first);
      await tester.pumpAndSettle();
      final own = jsonDecode((await h.store.getString('tags_index'))!) as Map;
      expect(own[_a], contains(l.aiStarterTech));
      final view = await AutoTagStore(
        store: h.store,
        mutex: PrefsMutex(),
      ).read();
      expect(view.of(_a).map((t) => t.id), ['w:home lab']);
    });

    testWidgets('**the guard**: the cross takes it off for good', (
      tester,
    ) async {
      final h = await harness(on: true);
      final l = await dialog(tester, h);
      await tester.tap(find.byTooltip(l.autoTagsRemoveOne).first);
      await tester.pumpAndSettle();
      final store = AutoTagStore(store: h.store, mutex: PrefsMutex());
      await store.put(_a, const [
        AutoTag(id: 's:tech', confidence: 0.99),
      ], from: AutoTagBasis.text);
      expect((await store.read()).of(_a), isEmpty);
    });

    testWidgets('a selection of clips shows no automatic section', (
      tester,
    ) async {
      final h = await harness(on: true);
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      final c = tester.element(find.byType(EmberSidebar));
      showTagsDialogFor(c, [_a, _b]);
      await tester.pumpAndSettle();
      expect(find.text(MTLocalizations.of(c).autoTagsSection), findsNothing);
    });
  });

  group('a library of sixty', () {
    final library = [
      for (var i = 0; i < 60; i++)
        _clip('https://youtu.be/clip$i', 'Clip number $i'),
    ];
    late Set<String> read;
    late _CountingStore texts;
    Future<ProviderContainer> start(WidgetTester tester) async {
      read = {};
      texts = _CountingStore(Directory.systemTemp.createTempSync('mtf_t'));
      await tester.runAsync(
        () => texts.write(
          Transcript(
            canonicalUrl: library.first.canonicalUrl,
            language: 'en',
            source: Transcript.captions,
            fetchedAt: DateTime(2026, 11, 20),
            segments: const [
              TranscriptSegment(
                start: Duration.zero,
                end: Duration(seconds: 3),
                text: 'Backups you can restore',
              ),
            ],
          ),
        ),
      );
      final h = await harness(
        library: library,
        more: [
          transcriptStoreProvider.overrideWithValue(texts),
          clipCardProvider.overrideWith((ref, url) async {
            read.add(url);
            return null;
          }),
        ],
      );
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(EmberSidebar)),
      );
    }

    testWidgets('**the guard**: "try on five" reads from disk the five it '
        'sends, not the whole library', (tester) async {
      final ref = await start(tester);
      // Real files are read: given real time.
      final five = await tester.runAsync(
        () => ref.read(autoTagWorkProvider.notifier).tryFive(),
      );
      expect(five!.clips, hasLength(5));
      expect(read, hasLength(5));
      expect(provider.sent, hasLength(2), reason: 'the list, then the five');
      expect(five.rest.clips, 55);
    });

    testWidgets('**the guard**: the library is read and sent a part at a '
        'time, the bar moving with each', (tester) async {
      final ref = await start(tester);
      final seen = <int>[];
      ref.listen(autoTagWorkProvider, (_, w) => seen.add(w.done));
      await tester.runAsync(
        () => ref.read(autoTagWorkProvider.notifier).tagLibrary(),
      );
      expect(provider.sent, hasLength(4), reason: 'the list, then 25+25+10');
      expect(seen.toSet(), containsAll([25, 50, 60]));
      expect(ref.read(autoTagWorkProvider).last?.tagged, 60);
      expect(read, hasLength(60));
      expect(
        texts.oneClip,
        0,
        reason: 'the text folder read once, not once per clip',
      );
      expect(provider.sent[1], contains('Backups you can restore'));
    });
  });

  testWidgets('**the guard**: "tag again" sends the place\'s clips, even '
      'those tagged before, and replaces what the AI gave them', (
    tester,
  ) async {
    final h = await harness(on: true);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final ref = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    );
    final clips = [
      _clip(_a, 'Home Lab Hour, episode 12', tags: ['Courses']),
      _clip(_b, 'Sourdough from scratch'),
    ];
    provider.sent.clear();
    await tester.runAsync(
      () => ref
          .read(autoTagWorkProvider.notifier)
          .retag(clips, scope: 'folder:Courses'),
    );
    await tester.pumpAndSettle();
    final work = ref.read(autoTagWorkProvider);
    expect(work.scope, 'folder:Courses');
    expect((work.done, work.total, work.running), (2, 2, false));
    expect(provider.sent, hasLength(1), reason: 'one request for both');
    expect('. Title: '.allMatches(provider.sent.single).length, 2);
    final view = await ref.read(autoTagStoreProvider).read();
    expect(view.of(_a).map((t) => t.id), [
      's:tech',
    ], reason: 'what the AI gave before is replaced, not added to');
    ref.read(autoTagWorkProvider.notifier).dismissRetag();
    expect(ref.read(autoTagWorkProvider).scope, isNull);
  });

  testWidgets('**the guard**: "tag again" counts the clips tagged before in '
      'its dialog; the library\'s first run does not', (tester) async {
    final h = await harness(on: true);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final ref = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    );
    final worker = ref.read(autoTagWorkProvider.notifier);
    final clips = [
      _clip(_a, 'Home Lab Hour, episode 12'),
      _clip(_b, 'Sourdough from scratch'),
    ];
    final again = await tester.runAsync(() => worker.estimateFor(clips));
    expect(again!.estimate.clips, 2, reason: 'the one tagged before too');
    final first = await tester.runAsync(worker.estimate);
    expect(first!.estimate.clips, 1, reason: 'only the one not yet tagged');
  });

  testWidgets('**the guard**: new clips past the day\'s cap wait for a yes', (
    tester,
  ) async {
    // An empty library, so nothing at start-up takes the day's place.
    final h = await harness(on: true, library: const []);
    await h.store.setBool(AutoTagWorker.libraryDoneKey, true);
    await h.store.setInt('ember_ai_auto_per_day', 1);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final c = tester.element(find.byType(EmberSidebar));
    final ref = ProviderScope.containerOf(c);
    await ref.read(autoTagWorkProvider.notifier).tagNew([
      _clip('https://youtu.be/new1', 'New one'),
      _clip('https://youtu.be/new2', 'New two'),
    ]);
    await tester.pumpAndSettle();
    expect(ref.read(autoTagWorkProvider).waiting, 1);
    expect('. Title: '.allMatches(provider.sent.last).length, 1);
  });
}
