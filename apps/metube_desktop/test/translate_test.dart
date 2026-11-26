import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/ai_ends.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/ai/translate_data.dart';
import 'package:metube_desktop/data/ai/translate_jobs.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/subtitles_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/clip/translate_menu.dart';
import 'package:metube_desktop/features/speech/speech_empty.dart';
import 'package:metube_desktop/shell/context_menu.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show PlaylistItem;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

const _key = 'sk-test0000aaaa1111bbbb2222';
const _a = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';

/// Translates the lines it is sent as "AR" before each, counting requests.
final class _Echo implements AiTransport {
  final sent = <String>[];

  /// Requests refused before it answers, as a balance run out.
  var refusals = 0;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    final body = request.body ?? '';
    sent.add(body);
    if (refusals > 0) {
      refusals--;
      return const AiHttpResponse(
        status: 402,
        contentType: 'application/json',
        body: '{"error":{"message":"insufficient balance"}}',
      );
    }
    final user =
        (((jsonDecode(body) as Map)['messages'] as List).last as Map)['content']
            as String;
    final lines = [
      for (final m in RegExp(
        r'^(\d+)\. (.*)$',
        multiLine: true,
      ).allMatches(user.substring(user.indexOf('<lines>'))))
        {'n': int.parse(m.group(1)!), 't': 'AR ${m.group(2)}'},
    ];
    return AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body: jsonEncode({
        'model': 'deepseek-flash',
        'choices': [
          {
            'message': {
              'content': jsonEncode({'lines': lines}),
            },
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 300, 'completion_tokens': 200},
      }),
    );
  }
}

final _english = Transcript(
  canonicalUrl: _a,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 20),
  segments: [
    for (var i = 0; i < 4; i++)
      TranscriptSegment(
        start: Duration(seconds: i * 4),
        end: Duration(seconds: i * 4 + 3),
        text: 'Line $i of the talk',
      ),
  ],
);

/// A translation of [_a] under way, moved on by the test.
class _Running extends TranslateJobs {
  @override
  Map<String, TranslateJob> build() {
    super.build();
    return const {_a: TranslateJob(to: 'ar', done: 1, total: 10)};
  }

  void reach(int done) =>
      state = {_a: TranslateJob(to: 'ar', done: done, total: 10)};
}

/// An element under the sidebar that is also a ref: inside the app's
/// navigator, so a dialog opens from it.
final _refAt = find.descendant(
  of: find.byType(EmberSidebar),
  matching: find.byElementPredicate((e) => e is WidgetRef),
);

void main() {
  late MemorySecretStore secrets;
  late _Echo provider;
  late TranscriptStore store;

  setUp(() {
    secrets = MemorySecretStore();
    provider = _Echo();
    store = TranscriptStore(Directory.systemTemp.createTempSync('mtf_tr'));
  });

  Future<ShellHarness> harness({
    bool model = true,
    bool running = false,
    String server = 'lab.mp4',
  }) async {
    final h = ShellHarness(
      library: [
        LibraryItem(
          canonicalUrl: _a,
          title: 'Home Lab Hour, episode 12',
          uploader: 'Lab Hour',
          onServer: true,
          serverFilename: server,
          timestamp: DateTime(2026, 11, 20),
        ),
      ],
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        playlistsProvider.overrideWith((ref) async => const []),
        secretStoreProvider.overrideWithValue(secrets),
        aiTransportProvider.overrideWithValue((_) => provider),
        transcriptStoreProvider.overrideWithValue(store),
        if (running) translateJobsProvider.overrideWith(_Running.new),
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
        models: {if (model) AiTask.translation: 'deepseek-flash'},
      ),
      key: AiSecret(_key),
    );
    // Offered first whatever the test's interface language.
    await h.store.setString(TranslateWishes.firstKey, 'ar');
    return h;
  }

  /// The menu's settings loaded, frames pumped while they load.
  Future<void> loaded(WidgetTester tester, WidgetRef ref) async {
    var done = false;
    unawaited(translateReady(ref).then((_) => done = true));
    for (var i = 0; i < 40 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    expect(done, isTrue, reason: 'the settings loaded');
  }

  /// The app open, the English transcript kept; its element is a ref.
  Future<(WidgetRef, MTLocalizations, List<Transcript>)> open(
    WidgetTester tester,
    ShellHarness h,
  ) async {
    await tester.runAsync(() => store.write(_english));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final element = tester.element(_refAt.first);
    final kept = (await tester.runAsync(() => store.readFor(_a)))!;
    await loaded(tester, element as WidgetRef);
    return (element as WidgetRef, MTLocalizations.of(element), kept);
  }

  /// Real files are written: given real time, a little at a time.
  Future<void> settle(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pump();
  }

  const item = PlaylistItem(canonicalUrl: _a, title: 'Home Lab Hour');

  testWidgets('**the guard**: "translate into Arabic" is offered for a clip '
      'with no Arabic, nothing is sent before "Translate", and then the '
      'translation is kept, marked a machine one and put on screen', (
    tester,
  ) async {
    final h = await harness();
    final (ref, l, kept) = await open(tester, h);
    final labels = [
      for (final e in translateEntries(ref, l, _a, kept)) e.label,
    ];
    expect(labels, contains(l.translateTo('العربية')));
    expect(labels, contains(l.translateToOther));

    final element = tester.element(_refAt.first);
    final asked = onTranslateChoice(element, ref, item, kept, 'tgo:ar');
    await tester.pumpAndSettle();
    expect(find.text(l.translateTitle('العربية')), findsOneWidget);
    // The cost is counted first: "Translate" waits for it.
    final go = find.widgetWithText(FilledButton, l.translateGo);
    await settle(
      tester,
      () =>
          go.evaluate().isNotEmpty &&
          tester.widget<FilledButton>(go).onPressed != null,
    );
    expect(provider.sent, isEmpty, reason: 'an estimate sends nothing');
    await tester.tap(find.text(l.translateGo));
    await settle(tester, () => provider.sent.isNotEmpty);
    await settle(
      tester,
      () => (ref.read(translateJobsProvider)[_a]?.busy ?? false) == false,
    );
    final job = ref.read(translateJobsProvider)[_a];
    expect(job, isNull, reason: '${job?.failure} ${job?.done}/${job?.total}');
    await asked;

    final now = (await tester.runAsync(() => store.readFor(_a)))!;
    final arabic = now.singleWhere((t) => t.language == 'ar');
    expect(arabic.source, Transcript.translation);
    expect(arabic.from, 'en');
    expect(arabic.segments[2].text, 'AR Line 2 of the talk');
    expect(
      speechSourceLine(tester.element(_refAt.first), arabic),
      startsWith(l.translateSourceLine('English', 'deepseek-flash', '')),
    );
    expect(ref.read(emberSubtitlesProvider).language.value, 'ar');
    expect(ref.read(emberSubtitlesProvider).shown.value, isTrue);
    // Its end is told, for the notification when the window is away.
    expect(ref.read(aiEndsProvider)?.work, AiWork.translate);
    expect(ref.read(aiEndsProvider)?.failure, isNull);
    final after = [for (final e in translateEntries(ref, l, _a, now)) e.label];
    expect(after, isNot(contains(l.translateTo('العربية'))));
  });

  testWidgets('**the guard**: a translation that failed keeps the same '
      'work to ask again, and asked, it is made and kept', (tester) async {
    final h = await harness();
    provider.refusals = 100;
    final (ref, l, kept) = await open(tester, h);
    final element = tester.element(_refAt.first);
    unawaited(onTranslateChoice(element, ref, item, kept, 'tgo:ar'));
    await tester.pumpAndSettle();
    final go = find.widgetWithText(FilledButton, l.translateGo);
    await settle(
      tester,
      () =>
          go.evaluate().isNotEmpty &&
          tester.widget<FilledButton>(go).onPressed != null,
    );
    await tester.tap(go);
    await settle(tester, () => ref.read(aiEndsProvider) != null);
    final failed = ref.read(aiEndsProvider)!;
    expect(failed.failure, isNotNull);
    final again = ref.read(aiDoneProvider.notifier).againFor(failed);
    expect(again, isNotNull);

    provider.refusals = 0;
    again!();
    await settle(tester, () => ref.read(aiEndsProvider)?.failure == null);
    expect(ref.read(aiEndsProvider)?.work, AiWork.translate);
    final now = (await tester.runAsync(() => store.readFor(_a)))!;
    expect(now.where((t) => t.language == 'ar'), hasLength(1));
  });

  testWidgets('**the guard**: a private clip and a provider on the internet: '
      'the reason shows before the click, and "Translate" is off', (
    tester,
  ) async {
    final h = await harness(server: 'Kids/lab.mp4');
    await AiProviderStore(
      store: h.store,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    ).setPrivate(const PrivateList(folders: {'Kids'}));
    final (ref, l, kept) = await open(tester, h);
    final element = tester.element(_refAt.first);
    final asked = onTranslateChoice(element, ref, item, kept, 'tgo:ar');
    await tester.pumpAndSettle();
    await settle(
      tester,
      () => find.text(l.aiFailPrivateClip).evaluate().isNotEmpty,
    );
    expect(find.text(l.aiFailPrivateClip), findsOneWidget);
    final go = find.widgetWithText(FilledButton, l.translateGo);
    await settle(tester, () => false);
    expect(tester.widget<FilledButton>(go).onPressed, isNull);
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    await asked;
    expect(provider.sent, isEmpty);
  });

  testWidgets('**the guard**: cancelled at the cost, nothing is sent and '
      'nothing kept', (tester) async {
    final h = await harness();
    final (ref, l, kept) = await open(tester, h);
    final element = tester.element(_refAt.first);
    final asked = onTranslateChoice(element, ref, item, kept, 'tgo:ar');
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    await asked;
    expect(provider.sent, isEmpty);
    final now = (await tester.runAsync(() => store.readFor(_a)))!;
    expect(now.map((t) => t.language), ['en']);
  });

  testWidgets('**the guard**: turned off, or with no model, nothing to '
      'translate shows', (tester) async {
    final h = await harness(model: false);
    final (ref, l, kept) = await open(tester, h);
    expect(translateEntries(ref, l, _a, kept), isEmpty);
    await ref
        .read(aiProviderStateProvider.notifier)
        .change(
          (s) => s.copyWith(
            models: {...s.models, AiTask.translation: 'deepseek-flash'},
          ),
        );
    await loaded(tester, ref);
    expect(translateEntries(ref, l, _a, kept), isNotEmpty);
    await ref.read(translateOnProvider.notifier).set(false);
    await tester.pumpAndSettle();
    expect(translateEntries(ref, l, _a, kept), isEmpty);
  });

  testWidgets('**the guard**: the percent counts on while the menu stays '
      'open, not only when it is opened again', (tester) async {
    final h = await harness(running: true);
    final (ref, l, kept) = await open(tester, h);
    // The menu stays open while the count moves.
    // ignore: discarded_futures
    showEmberMenu(
      tester.element(_refAt.first),
      const Offset(200, 200),
      translateEntries(ref, l, _a, kept),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(l.translateRunning(mtName('العربية'), '10')),
      findsOneWidget,
    );
    (ref.read(translateJobsProvider.notifier) as _Running).reach(4);
    await tester.pump();
    expect(
      find.text(l.translateRunning(mtName('العربية'), '40')),
      findsOneWidget,
    );
    expect(
      find.text(l.translateRunning(mtName('العربية'), '10')),
      findsNothing,
    );
  });

  test('never into a language the clip has, nor from a translation', () {
    final arabic = Transcript(
      canonicalUrl: _a,
      language: 'ar',
      source: Transcript.translation,
      fetchedAt: DateTime(2026, 11, 21),
      segments: _english.segments,
      from: 'en',
    );
    expect(translationTargets([_english, arabic]), isNot(contains('ar')));
    expect(translationTargets([_english, arabic]), isNot(contains('en')));
    expect(translationSource([arabic, _english]), _english);
    expect(translationSource([arabic]), isNull);
  });

  test('every language offered has its own name', () {
    for (final code in translationLanguages) {
      expect(mtSpokenLanguageNames.containsKey(code), isTrue, reason: code);
    }
  });

  group('fits every window, text size and language', () {
    testWidgets('the cost and the language list', (tester) async {
      final h = await harness();
      await tester.runAsync(() => store.write(_english));
      await expectNoOverflow(
        tester,
        h.app,
        then: (tester) async {
          final element = tester.element(_refAt.first);
          final ref = element as WidgetRef;
          final kept = [_english];
          // The dialog stays open for the matrix to measure.
          // ignore: discarded_futures
          onTranslateChoice(element, ref, item, kept, 'tother');
          await tester.pumpAndSettle();
        },
      );
    });
  });
}
