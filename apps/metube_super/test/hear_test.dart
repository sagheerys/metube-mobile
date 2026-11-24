import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/hear_card.dart';
import 'package:metube_super/features/ai/hear_entry.dart';
import 'package:metube_super/features/ai/hear_jobs.dart';
import 'package:metube_super/features/ai/hear_sheet.dart';
import 'package:metube_super/features/ai/hear_source.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/translate_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/library/widgets/item_text_tiles.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/subtitles.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _url = 'https://www.instagram.com/reel/sleep000000/';
const _gemini = 'AIzaTest0000aaaa1111bbbb2222';

/// Gemini as its reference shows it: the key's models, and one answer.
final class _Gemini implements AiTransport {
  _Gemini(this.answer);

  /// The interaction's reply, or an error reply.
  AiHttpResponse answer;
  final sent = <AiHttpRequest>[];

  Iterable<AiHttpRequest> get heard =>
      sent.where((r) => r.uri.path.endsWith('/interactions'));

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    if (request.uri.path.endsWith('/models')) {
      return AiHttpResponse(
        status: 200,
        contentType: 'application/json',
        body: jsonEncode({
          'models': [
            {'name': 'models/gemini-3.8-flash'},
          ],
        }),
      );
    }
    return answer;
  }
}

AiHttpResponse _said(Object answer) => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'model': 'gemini-3.8-flash',
    'status': 'completed',
    'steps': [
      {
        'type': 'model_output',
        'content': [
          {'type': 'text', 'text': jsonEncode(answer)},
        ],
      },
    ],
    'usage': {'total_input_tokens': 2000, 'total_output_tokens': 300},
  }),
);

/// An invented reel: a coach gives two tips for sleep.
const _tips = {
  'language': 'en',
  'speech': true,
  'lines': [
    {
      'start': '00:00',
      'text': 'Two things I stopped doing.',
      'translation': 'شيئان توقفت عنهما.',
    },
    {
      'start': '00:05',
      'text': 'No phone in bed.',
      'translation': 'لا جوال في السرير.',
    },
  ],
};

void main() {
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late Directory root;
  late File clip;
  late _Gemini gemini;

  setUp(() async {
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    root = Directory.systemTemp.createTempSync('mtf_hear');
    clip = File('${root.path}/sleep.mp4')..writeAsBytesSync(List.filled(64, 7));
    gemini = _Gemini(_said(_tips));
    await prefs.setBool(TranscriptsEnabled.prefsKey, true);
    await prefs.setString(TranslateWishes.firstKey, 'ar');
  });
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } on FileSystemException {
      // The log file may still be held open by the test's logger.
    }
  });

  LibraryItem item({bool local = true}) => LibraryItem(
    canonicalUrl: _url,
    title: 'Video by sleepcoach.daily',
    onServer: true,
    serverFilename: 'Reels/sleep.mp4',
    localPath: local ? clip.path : null,
    sizeBytes: 64,
    duration: const Duration(seconds: 9),
    timestamp: DateTime(2026, 11, 24),
  );

  Future<void> saveKey() => secrets.write(
    SecretKeys.aiHearKey,
    encodeStoredKey(Hearing.endpoint.host, AiSecret(_gemini)),
  );

  Widget host(Widget home, {Locale locale = const Locale('en')}) =>
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          secretStoreProvider.overrideWithValue(secrets),
          initialSettingsProvider.overrideWithValue(const SuperSettings()),
          aiTransportProvider.overrideWithValue((_) => gemini),
          libraryItemsProvider.overrideWith((ref) async => [item()]),
          transcriptsRootProvider.overrideWith(
            (ref) async => Directory('${root.path}/transcripts'),
          ),
          loggerProvider.overrideWithValue(
            MTLogger(filePath: '${root.path}/hear.log'),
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

  /// A screen with one button that opens the hearing, as the rail does.
  Widget screen() => Scaffold(
    body: Consumer(
      builder: (context, ref, _) => Center(
        child: TextButton(
          onPressed: () => openHearing(context, ref, item()),
          child: const Text('open'),
        ),
      ),
    ),
  );

  Future<void> settle(WidgetTester tester, [bool Function()? done]) async {
    for (var i = 0; i < 120 && !(done?.call() ?? false); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<MTLocalizations> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(screen()));
    await settle(tester, () => find.text('open').evaluate().isNotEmpty);
    await tester.tap(find.text('open'));
    await settle(tester, () => find.byType(HearSheet).evaluate().isNotEmpty);
    await settle(tester);
    return MTLocalizations.of(tester.element(find.byType(HearSheet)));
  }

  Future<List<Transcript>> kept() async =>
      TranscriptStore(Directory('${root.path}/transcripts')).readFor(_url);

  testWidgets('**the guard**: with no key the sheet says how to get one, '
      'the key is tested before it is kept, then the clip is heard, both '
      'texts kept and the translation put on the subtitles', (tester) async {
    final l = await open(tester);
    expect(find.text(l.hearKeyStep1), findsOneWidget);
    expect(find.text(l.hearGo), findsNothing);
    await tester.enterText(find.byType(TextField), _gemini);
    await tester.pump();
    await tester.tap(find.text(l.hearKeySave));
    await settle(tester, () => find.text(l.hearGo).evaluate().isNotEmpty);
    expect(gemini.sent.single.uri.path, endsWith('/models'));
    expect(
      await tester.runAsync(() => secrets.read(SecretKeys.aiHearKey)),
      isNotNull,
    );
    // Nothing of the clip has left before "Listen and translate".
    expect(gemini.heard, isEmpty);
    expect(find.textContaining('Google Gemini'), findsOneWidget);

    await tester.tap(find.text(l.hearGo));
    await settle(tester, () => find.text(l.hearDone).evaluate().isNotEmpty);
    expect(gemini.heard, hasLength(1));
    final texts = (await tester.runAsync(kept))!;
    expect(texts.map((t) => t.source).toSet(), {
      Transcript.speech,
      Transcript.translation,
    });
    expect(texts.every((t) => t.approxTiming), isTrue);
    final subtitles = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    ).read(subtitlePrefsProvider);
    expect(subtitles.language.value, 'ar');
    expect(subtitles.shown.value, isTrue);
    expect(find.text(l.hearDone), findsOneWidget);
  });

  testWidgets('**the guard**: the free key\'s daily limit says so, and '
      'offers another key', (tester) async {
    await saveKey();
    gemini.answer = AiHttpResponse(
      status: 429,
      contentType: 'application/json',
      body: jsonEncode({
        'error': {'code': 'quota_exceeded', 'message': 'Daily quota.'},
      }),
    );
    final l = await open(tester);
    await tester.tap(find.text(l.hearGo));
    await settle(
      tester,
      () => find.text(l.hearDailyTitle).evaluate().isNotEmpty,
    );
    expect(find.text(l.hearDailyTitle), findsOneWidget);
    expect(find.text(l.hearChangeKey), findsOneWidget);
    expect(await tester.runAsync(kept), isEmpty);
  });

  testWidgets('**the guard**: Gemini busy says so and offers to try again, '
      'not a bare failure with only a close button', (tester) async {
    await saveKey();
    gemini.answer = AiHttpResponse(
      status: 503,
      contentType: 'application/json',
      body: jsonEncode({
        'error': {
          'code': 'service_unavailable',
          'message': 'gemini-3.8-flash is currently experiencing high demand.',
        },
      }),
    );
    final l = await open(tester);
    await tester.tap(find.text(l.hearGo));
    await settle(
      tester,
      () => find.text(l.hearBusyTitle).evaluate().isNotEmpty,
    );
    expect(find.text(l.hearBusyTitle), findsOneWidget);
    expect(find.text(l.tryAgain), findsOneWidget);
    expect(await tester.runAsync(kept), isEmpty);
  });

  testWidgets('**the guard**: a clip nobody speaks in says so, and keeps '
      'nothing', (tester) async {
    await saveKey();
    gemini.answer = _said({'language': 'en', 'speech': false, 'lines': []});
    final l = await open(tester);
    await tester.tap(find.text(l.hearGo));
    await settle(
      tester,
      () => find.text(l.hearSilentTitle).evaluate().isNotEmpty,
    );
    expect(find.text(l.hearSilentTitle), findsOneWidget);
    expect(await tester.runAsync(kept), isEmpty);
  });

  test('**the guard**: AI stopped and "local only" send nothing', () async {
    await saveKey();
    for (final setUp in [
      () => prefs.setBool(AiProviderStore.offKey(''), true),
      () => AiProviderStore(store: prefs, secrets: secrets, mutex: PrefsMutex())
          .save(
            AiProviderSettings(
              templateId: 'deepseek',
              address: AiTemplates.deepSeek.address,
              addedAt: DateTime(2026, 11, 20),
              localOnly: true,
            ),
          ),
    ]) {
      await setUp();
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          secretStoreProvider.overrideWithValue(secrets),
          aiTransportProvider.overrideWithValue((_) => gemini),
          initialAiOffProvider.overrideWithValue(false),
        ],
      );
      addTearDown(c.dispose);
      await c.read(aiProviderStateProvider.future);
      final shown = await c.read(hearJobsProvider.notifier).start(item(), 'ar');
      expect(shown, isNull);
      expect(c.read(hearJobsProvider)[_url]?.failure?.blockedBy, isNotNull);
      await prefs.remove(AiProviderStore.offKey(''));
    }
    expect(gemini.heard, isEmpty);
  });

  testWidgets('**the guard**: the clip menu offers "Translate this clip" on '
      'a clip with no text, and only while transcripts are on', (tester) async {
    Widget menu() => Scaffold(
      body: Builder(
        builder: (context) => ItemTextTiles(item: item(), host: context),
      ),
    );
    await tester.pumpWidget(host(menu()));
    await settle(tester);
    final l = MTLocalizations.of(tester.element(find.byType(ItemTextTiles)));
    expect(find.text(l.hearMenu), findsOneWidget);
    await prefs.setBool(TranscriptsEnabled.prefsKey, false);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(menu()));
    await settle(tester);
    expect(find.text(l.hearMenu), findsNothing);
  });

  testWidgets('what a phone heard says by whom and that its times are '
      'approximate, and is deleted with its translation', (tester) async {
    final said = Transcript(
      canonicalUrl: _url,
      language: 'en',
      source: Transcript.speech,
      fetchedAt: DateTime(2026, 11, 24),
      segments: const [
        TranscriptSegment(
          start: Duration.zero,
          end: Duration(seconds: 4),
          text: 'Two things I stopped doing.',
        ),
      ],
      model: 'gemini-3.8-flash',
      approxTiming: true,
    );
    final store = TranscriptStore(Directory('${root.path}/transcripts'));
    await tester.runAsync(() => store.write(said));
    var gone = false;
    await tester.pumpWidget(
      host(
        Scaffold(
          body: HeardSource(shown: said, onGone: () => gone = true),
        ),
      ),
    );
    await settle(tester);
    final l = MTLocalizations.of(tester.element(find.byType(HeardSource)));
    expect(
      find.text(l.hearSourceSaid(mtLtrRun('Gemini 3.8 Flash'), 'Nov 24')),
      findsOneWidget,
    );
    expect(find.text(l.transcriptApproxTiming), findsOneWidget);
    await tester.tap(find.text(l.hearDelete));
    await settle(tester);
    await tester.tap(find.text(l.delete).last);
    await settle(tester, () => gone);
    expect(gone, isTrue);
    expect(await tester.runAsync(() => store.readFor(_url)), isEmpty);
  });

  group('fits every phone, tablet and text size', () {
    testWidgets('the sheet before the key, with it, and the settings card', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(
          tester,
          () => host(
            Scaffold(body: HearSheet(item: item(local: false))),
            locale: locale,
          ),
        );
        await expectNoOverflow(
          tester,
          () => host(
            const Scaffold(body: SingleChildScrollView(child: HearCard())),
            locale: locale,
          ),
        );
      }
      await saveKey();
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(
          tester,
          () => host(
            Scaffold(body: HearSheet(item: item(local: false))),
            locale: locale,
          ),
        );
      }
    });
  });
}
