import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/ai_ends.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/translate_bar.dart';
import 'package:metube_super/features/ai/translate_data.dart';
import 'package:metube_super/features/ai/translate_jobs.dart';
import 'package:metube_super/features/ai/translate_screen.dart';
import 'package:metube_super/features/ai/translate_sheet.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/subtitle_languages.dart';
import 'package:metube_super/features/transcripts/subtitles.dart';
import 'package:metube_super/features/transcripts/transcript_sheet.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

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

/// A translation a quarter done, as the row under the languages shows it.
final class _QuarterDone extends TranslateJobs {
  @override
  Map<String, TranslateJob> build() => {
    _a: const TranslateJob(to: 'ar', done: 1, total: 4),
  };
}

void main() {
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late _Echo provider;
  late Directory root;

  /// The clip's name on the server; a folder before it puts it there.
  var server = 'lab.mp4';

  Future<void> setUpProvider({bool model = true}) async {
    await AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
        models: {if (model) AiTask.translation: 'deepseek-flash'},
      ),
      key: AiSecret(_key),
    );
    await prefs.setBool(TranscriptsEnabled.prefsKey, true);
    await prefs.setString(TranslateWishes.firstKey, 'ar');
  }

  setUp(() async {
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    provider = _Echo();
    root = Directory.systemTemp.createTempSync('mtf_tr');
    server = 'lab.mp4';
  });

  Widget host(Widget home, {Locale locale = const Locale('en')}) =>
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          secretStoreProvider.overrideWithValue(secrets),
          initialSettingsProvider.overrideWithValue(const SuperSettings()),
          aiTransportProvider.overrideWithValue((_) => provider),
          libraryItemsProvider.overrideWith(
            (ref) async => [
              LibraryItem(
                canonicalUrl: _a,
                title: 'Home Lab Hour, episode 12',
                uploader: 'Lab Hour',
                onServer: true,
                serverFilename: server,
                timestamp: DateTime(2026, 11, 20),
              ),
            ],
          ),
          transcriptsRootProvider.overrideWith((ref) async => root),
          loggerProvider.overrideWithValue(
            MTLogger(filePath: '${Directory.systemTemp.path}/mtf_tr.log'),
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

  /// The transcript sheet of the clip, as a panel, with translation.
  Widget sheet() => Scaffold(
    body: TranscriptSheet(
      title: 'Home Lab Hour',
      query: '',
      transcripts: [_english],
      onMoment: (_) {},
      onClose: () {},
      translate: translatePartsFor(_a, 'Home Lab Hour'),
    ),
  );

  /// Real files are read and written: given real time, a little at once.
  Future<void> settle(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
  }

  Future<MTLocalizations> open(WidgetTester tester, Widget home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.runAsync(() => TranscriptStore(root).write(_english));
    await tester.pumpWidget(host(home));
    final l = MTLocalizations.of(tester.element(find.byWidget(home)));
    await settle(tester, () => find.text(l.translateAdd).evaluate().isNotEmpty);
    return l;
  }

  testWidgets('**the guard**: "Translate" beside a clip of one language, '
      'nothing sent before "Translate", then the translation kept, marked '
      'and shown among the languages', (tester) async {
    await setUpProvider();
    final l = await open(tester, sheet());
    expect(find.text(l.translateAdd), findsOneWidget);
    await tester.tap(find.text(l.translateAdd));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final go = find.widgetWithText(FilledButton, l.translateGo);
    await settle(
      tester,
      () =>
          go.evaluate().isNotEmpty &&
          tester.widget<FilledButton>(go).onPressed != null,
    );
    expect(find.text('العربية'), findsWidgets);
    expect(provider.sent, isEmpty, reason: 'the cost alone sends nothing');
    await tester.tap(go);
    await settle(tester, () => provider.sent.isNotEmpty);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TranscriptSheet)),
    );
    await settle(
      tester,
      () => container.read(translateJobsProvider)[_a] == null,
    );
    await settle(
      tester,
      () => find.textContaining(l.translateMachine).evaluate().isNotEmpty,
    );
    expect(find.textContaining(l.translateMachine), findsOneWidget);
    final kept = (await tester.runAsync(
      () => TranscriptStore(root).readFor(_a),
    ))!;
    final arabic = kept.singleWhere((t) => t.language == 'ar');
    expect(arabic.source, Transcript.translation);
    expect(arabic.segments[1].text, 'AR Line 1 of the talk');
    expect(container.read(subtitlePrefsProvider).language.value, 'ar');
    // Its end is told, for the notification when the user is away.
    final ended = container.read(aiEndsProvider);
    expect(ended?.work, AiWork.translate);
    expect(ended?.failure, isNull);
    expect(ended?.language, 'ar');
  });

  testWidgets('**the guard**: a translation that failed keeps the same '
      'work to ask again, and asked, it is made and kept', (tester) async {
    await setUpProvider();
    provider.refusals = 100;
    final l = await open(tester, sheet());
    await tester.tap(find.text(l.translateAdd));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final go = find.widgetWithText(FilledButton, l.translateGo);
    await settle(
      tester,
      () =>
          go.evaluate().isNotEmpty &&
          tester.widget<FilledButton>(go).onPressed != null,
    );
    await tester.tap(go);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TranscriptSheet)),
    );
    await settle(tester, () => container.read(aiEndsProvider) != null);
    final failed = container.read(aiEndsProvider)!;
    expect(failed.failure, isNotNull);
    final again = container.read(aiDoneProvider.notifier).againFor(failed);
    expect(again, isNotNull);

    provider.refusals = 0;
    again!();
    await settle(tester, () => container.read(aiEndsProvider)?.failure == null);
    expect(container.read(aiEndsProvider)?.work, AiWork.translate);
    final kept = (await tester.runAsync(
      () => TranscriptStore(root).readFor(_a),
    ))!;
    expect(kept.where((t) => t.language == 'ar'), hasLength(1));
  });

  testWidgets('**the guard**: a private clip and a provider on the internet: '
      'the reason shows before the tap, and "Translate" is off', (
    tester,
  ) async {
    await setUpProvider();
    server = 'Kids/lab.mp4';
    await AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
    ).setPrivate(const PrivateList(folders: {'Kids'}));
    final l = await open(tester, sheet());
    await tester.tap(find.text(l.translateAdd));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await settle(
      tester,
      () => find.text(l.aiFailPrivateClip).evaluate().isNotEmpty,
    );
    expect(find.text(l.aiFailPrivateClip), findsOneWidget);
    final go = find.widgetWithText(FilledButton, l.translateGo);
    await settle(tester, () => false);
    expect(tester.widget<FilledButton>(go).onPressed, isNull);
    expect(provider.sent, isEmpty);
  });

  testWidgets('**the guard**: closed at the cost, nothing is sent', (
    tester,
  ) async {
    await setUpProvider();
    final l = await open(tester, sheet());
    await tester.tap(find.text(l.translateAdd));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(const Offset(200, 40));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester, () => false);
    expect(provider.sent, isEmpty);
  });

  testWidgets('**the guard**: with no model, or turned off, no "Translate"', (
    tester,
  ) async {
    await setUpProvider(model: false);
    await tester.runAsync(() => TranscriptStore(root).write(_english));
    await tester.pumpWidget(host(sheet()));
    await settle(tester, () => false);
    final l = MTLocalizations.of(tester.element(find.byType(TranscriptSheet)));
    expect(find.text(l.translateAdd), findsNothing);
    await prefs.setBool(TranslateOn.key, false);
    await setUpProvider();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(sheet()));
    await settle(tester, () => false);
    expect(find.text(l.translateAdd), findsNothing);
  });

  testWidgets('**the guard**: the subtitles sheet lists the languages, a '
      'machine translation saying so, and offers another', (tester) async {
    await setUpProvider();
    await tester.runAsync(() async {
      final store = TranscriptStore(root);
      await store.write(_english);
      await store.write(
        Transcript(
          canonicalUrl: _a,
          language: 'ar',
          source: Transcript.translation,
          fetchedAt: DateTime(2026, 11, 21),
          segments: _english.segments,
          from: 'en',
        ),
      );
    });
    const languages = SubtitleLanguages(canonicalUrl: _a, title: 'Lab');
    await tester.pumpWidget(
      host(const Scaffold(body: SingleChildScrollView(child: languages))),
    );
    final l = MTLocalizations.of(tester.element(find.byType(Scaffold)));
    await settle(
      tester,
      () => find.text(l.translateToOther).evaluate().isNotEmpty,
    );
    expect(find.text('English'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text(l.translateMachineTrack), findsOneWidget);
    expect(find.text(l.translateToOther), findsOneWidget);
  });

  testWidgets('**the guard**: the translation under way is a quiet box, '
      'with no coloured edge', (tester) async {
    await setUpProvider();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          translateJobsProvider.overrideWith(_QuarterDone.new),
        ],
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: TranslateNote(
              canonicalUrl: _a,
              title: 'Lab',
              transcripts: [_english],
              onAdded: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final l = MTLocalizations.of(tester.element(find.byType(TranslateNote)));
    expect(find.text(l.translateBusy(mtName('العربية'), '25')), findsOneWidget);
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(TranslateNote),
        matching: find.byType(DecoratedBox),
      ),
    );
    for (final box in boxes) {
      final d = box.decoration;
      if (d is BoxDecoration) expect(d.border, isNull);
    }
  });

  group('fits every phone, tablet and text size', () {
    testWidgets('the transcript sheet with "Translate", and the ask', (
      tester,
    ) async {
      await setUpProvider();
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(tester, () => host(sheet(), locale: locale));
        await expectNoOverflow(
          tester,
          () => host(
            Scaffold(
              body: TranslateAskSheet(
                url: _a,
                targets: translationTargets([_english]),
                first: 'ar',
                start: 'fr',
              ),
            ),
            locale: locale,
          ),
        );
      }
    });

    testWidgets('the translation page', (tester) async {
      await setUpProvider();
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(
          tester,
          () => host(const TranslateScreen(), locale: locale),
        );
      }
    });
  });
}
