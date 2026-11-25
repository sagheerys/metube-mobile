import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/hear_card.dart';
import 'package:metube_super/features/ai/hear_data.dart';
import 'package:metube_super/features/ai/hear_entry.dart';
import 'package:metube_super/features/ai/hear_jobs.dart';
import 'package:metube_super/features/ai/hear_phone_row.dart';
import 'package:metube_super/features/ai/hear_sheet.dart';
import 'package:metube_super/features/ai/hear_sheet_phone.dart';
import 'package:metube_super/features/ai/phone_speech.dart';
import 'package:metube_super/features/ai/phone_speech_files.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/translate_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/subtitles.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _url = 'https://www.youtube.com/watch?v=phone000000';
const _second = 'https://www.youtube.com/watch?v=phone000001';
const _deepSeekKey = 'sk-test0000aaaa1111bbbb2222';

/// whisper.cpp's JSON for an invented talk: two lines, in milliseconds.
final _talk = jsonEncode({
  'result': {'language': 'en'},
  'transcription': [
    {
      'offsets': {'from': 0, 'to': 3200},
      'text': ' Forms need a key.',
    },
    {
      'offsets': {'from': 3200, 'to': 7400},
      'text': ' Validate before you save.',
    },
  ],
});

/// The phone's engine, without the native library: records what it was
/// given and answers [json], or nobody speaking.
final class _Engine implements PhoneSpeechEngine {
  _Engine({this.json, this.canRun = true});

  final String? json;
  final bool canRun;
  final inputs = <String>[];
  final pcms = <String>[];
  var cancelled = 0;

  /// While set and not complete, a hearing holds the engine, as a long
  /// clip would.
  Completer<void>? hold;

  @override
  Future<bool> supported() async => canRun;

  @override
  Future<({String json, Duration length})> hear(
    String input, {
    required String pcm,
    required String model,
    required String voice,
    String language = 'en',
    void Function(PhoneSpeechStage stage, double share)? onProgress,
  }) async {
    inputs.add(input);
    pcms.add(pcm);
    await hold?.future;
    onProgress?.call(PhoneSpeechStage.read, 1);
    onProgress?.call(PhoneSpeechStage.hear, 1);
    if (json == null) throw const PhoneNoSound();
    return (json: json!, length: const Duration(seconds: 8));
  }

  @override
  Future<void> cancel() async => cancelled++;
}

/// Every provider at once: DeepSeek translates by putting "AR" before each
/// line; anything sent to Gemini is only counted, and should not be.
final class _Wire implements AiTransport {
  final translated = <String>[];
  final toGoogle = <AiHttpRequest>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    if (request.uri.host == Hearing.endpoint.host) {
      toGoogle.add(request);
      return AiHttpResponse(status: 500, contentType: 'text/plain', body: '');
    }
    final body = request.body ?? '';
    translated.add(body);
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

/// Writes each pinned file at its size without the bytes (the files are
/// checked by size once in place), or fails as a dropped connection.
final class _Downloader extends PinnedDownloader {
  _Downloader({this.fail = false});

  final bool fail;
  final fetched = <String>[];

  @override
  Future<File> download(
    PinnedFile file,
    String savePath, {
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancel,
  }) async {
    if (fail) {
      throw const PinnedDownloadException(
        PinnedDownloadFailure.network,
        'dropped',
      );
    }
    fetched.add(file.url);
    final f = File(savePath)..parent.createSync(recursive: true);
    f.openSync(mode: FileMode.write)
      ..truncateSync(file.size)
      ..closeSync();
    onProgress?.call(file.size, file.size);
    return f;
  }
}

void main() {
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late Directory root;
  late File clip;
  late _Wire wire;
  late _Engine engine;
  late _Downloader downloader;

  /// The clip's name on the server; a folder before it puts it there.
  var serverName = 'forms.mp4';

  setUp(() async {
    serverName = 'forms.mp4';
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    root = Directory.systemTemp.createTempSync('mtf_phone');
    clip = File('${root.path}/forms.mp4')..writeAsBytesSync(List.filled(64, 7));
    wire = _Wire();
    engine = _Engine(json: _talk);
    downloader = _Downloader();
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

  Directory speech() => Directory('${root.path}/speech');

  /// The model in place, as after turning hearing on the phone on.
  void modelOn() => PhoneSpeechFiles(speech())
    ..model.parent.createSync(recursive: true)
    ..model
        .openSync(mode: FileMode.write)
        .truncateSync(phoneSpeechModel.file.size)
    ..voice
        .openSync(mode: FileMode.write)
        .truncateSync(speechVoiceModel.file.size);

  Future<void> deepSeek() =>
      AiProviderStore(store: prefs, secrets: secrets, mutex: PrefsMutex()).save(
        AiProviderSettings(
          templateId: 'deepseek',
          address: AiTemplates.deepSeek.address,
          addedAt: DateTime(2026, 11, 24),
          models: {AiTask.translation: 'deepseek-flash'},
        ),
        key: AiSecret(_deepSeekKey),
      );

  Future<void> geminiKey() => secrets.write(
    SecretKeys.aiHearKey,
    encodeStoredKey(Hearing.endpoint.host, AiSecret('AQ.Test0000aaaa1111')),
  );

  LibraryItem item([String url = _url]) => LibraryItem(
    canonicalUrl: url,
    title: 'Flutter Forms Tutorial',
    onServer: true,
    serverFilename: serverName,
    localPath: clip.path,
    sizeBytes: 64,
    duration: const Duration(minutes: 5),
    timestamp: DateTime(2026, 11, 24),
  );

  Widget host(
    Widget home, {
    Locale locale = const Locale('en'),
    bool off = false,
  }) => ProviderScope(
    overrides: [
      initialAiOffProvider.overrideWithValue(off),
      keyValueStoreProvider.overrideWithValue(prefs),
      secretStoreProvider.overrideWithValue(secrets),
      initialSettingsProvider.overrideWithValue(const SuperSettings()),
      aiTransportProvider.overrideWithValue((_) => wire),
      phoneSpeechEngineProvider.overrideWithValue(engine),
      phoneSpeechDownloaderProvider.overrideWithValue(downloader),
      phoneSpeechFolderProvider.overrideWith((ref) async => speech()),
      hearFolderProvider.overrideWith(
        (ref) async => Directory('${root.path}/hear'),
      ),
      libraryItemsProvider.overrideWith((ref) async => [item()]),
      transcriptsRootProvider.overrideWith(
        (ref) async => Directory('${root.path}/transcripts'),
      ),
      loggerProvider.overrideWithValue(
        MTLogger(filePath: '${root.path}/phone.log'),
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

  Widget screen() => Scaffold(
    body: Consumer(
      builder: (context, ref, _) => Center(
        child: TextButton(
          onPressed: () => openHearing(context, item()),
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

  /// Whether [work] has ended, asked as the test drives it with [settle].
  bool Function() done(Future<Object?> work) {
    var ended = false;
    unawaited(work.whenComplete(() => ended = true));
    return () => ended;
  }

  Future<MTLocalizations> open(WidgetTester tester, {bool off = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(screen(), off: off));
    await settle(tester, () => find.text('open').evaluate().isNotEmpty);
    await tester.tap(find.text('open'));
    await settle(tester, () => find.byType(HearSheet).evaluate().isNotEmpty);
    await settle(tester);
    return MTLocalizations.of(tester.element(find.byType(HearSheet)));
  }

  Future<List<Transcript>> kept() async =>
      TranscriptStore(Directory('${root.path}/transcripts')).readFor(_url);

  testWidgets('**the guard**: with the model on the phone and no Gemini key, '
      'the phone hears the clip, nothing goes to Google, and DeepSeek '
      'translates the written lines onto the subtitles', (tester) async {
    modelOn();
    await deepSeek();
    final l = await open(tester);
    expect(find.text(l.hearKeyStep1), findsNothing);
    expect(find.textContaining(l.hearPhoneSends), findsOneWidget);
    expect(find.textContaining('DeepSeek'), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);
    await tester.tap(find.text(l.hearGo));
    await settle(tester, () => find.text(l.hearDone).evaluate().isNotEmpty);
    expect(engine.inputs, [clip.path]);
    expect(wire.toGoogle, isEmpty);
    expect(wire.translated, hasLength(1));
    final texts = (await tester.runAsync(kept))!;
    final said = texts.singleWhere((t) => t.source == Transcript.speech);
    expect(said.model, phoneSpeechModel.id);
    expect(said.approxTiming, isFalse, reason: 'the engine measured them');
    expect(said.segments.first.text, 'Forms need a key.');
    expect(said.segments.last.start, const Duration(milliseconds: 3200));
    final translated = texts.singleWhere(
      (t) => t.source == Transcript.translation,
    );
    expect(translated.language, 'ar');
    expect(translated.segments.first.text, startsWith('AR '));
    final subtitles = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    ).read(subtitlePrefsProvider);
    expect(subtitles.language.value, 'ar');
    expect(subtitles.shown.value, isTrue);
  });

  testWidgets('**the guard**: with no provider to translate, the sheet says '
      'so and only what was said is kept', (tester) async {
    modelOn();
    final l = await open(tester);
    expect(find.textContaining(l.hearPhoneNoTranslator), findsOneWidget);
    await tester.tap(find.text(l.hearGo));
    await settle(tester, () => find.text(l.hearDoneSaid).evaluate().isNotEmpty);
    final texts = (await tester.runAsync(kept))!;
    expect(texts.single.source, Transcript.speech);
    expect(wire.translated, isEmpty);
  });

  testWidgets('**the guard**: with both the phone and a Gemini key, "who '
      'hears" offers both, and Gemini chosen is kept for next time', (
    tester,
  ) async {
    modelOn();
    await geminiKey();
    final l = await open(tester);
    expect(find.byType(HearWhoTile), findsOneWidget);
    expect(find.text(l.hearByPhone), findsOneWidget);
    await tester.tap(find.byType(HearWhoTile));
    await settle(tester);
    await tester.tap(find.text(l.hearByGeminiHint));
    await settle(tester);
    expect(find.textContaining('Google Gemini'), findsOneWidget);
    expect(await prefs.getBool(HearByPhone.key), isFalse);
  });

  testWidgets('**the guard**: a clip nobody speaks in says so, and keeps no '
      'text', (tester) async {
    modelOn();
    engine = _Engine();
    final l = await open(tester);
    await tester.tap(find.text(l.hearGo));
    await settle(
      tester,
      () => find.text(l.hearSilentTitle).evaluate().isNotEmpty,
    );
    expect(find.text(l.hearSilentTitle), findsOneWidget);
    expect((await tester.runAsync(kept))!, isEmpty);
  });

  test('**the guard**: turning on fetches the pinned model and the voice '
      'detector; off deletes them; a dropped download says so', () async {
    final c = ProviderContainer(
      overrides: [
        phoneSpeechDownloaderProvider.overrideWithValue(downloader),
        phoneSpeechFolderProvider.overrideWith((ref) async => speech()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${root.path}/phone.log'),
        ),
      ],
    );
    addTearDown(c.dispose);
    expect(await c.read(phoneSpeechProvider.future), isA<PhoneSpeechOff>());
    await c.read(phoneSpeechProvider.notifier).turnOn();
    expect(c.read(phoneSpeechProvider).value, isA<PhoneSpeechReady>());
    expect(downloader.fetched, [
      speechVoiceModel.file.url,
      phoneSpeechModel.file.url,
    ]);
    expect(phoneSpeechModel.file.url, contains('/resolve/5359861c'));
    await c.read(phoneSpeechProvider.notifier).turnOff();
    expect(speech().existsSync(), isFalse);
    expect(c.read(phoneSpeechProvider).value, isA<PhoneSpeechOff>());

    final failing = ProviderContainer(
      overrides: [
        phoneSpeechDownloaderProvider.overrideWithValue(
          _Downloader(fail: true),
        ),
        phoneSpeechFolderProvider.overrideWith((ref) async => speech()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${root.path}/phone.log'),
        ),
      ],
    );
    addTearDown(failing.dispose);
    await failing.read(phoneSpeechProvider.future);
    await failing.read(phoneSpeechProvider.notifier).turnOn();
    final state = failing.read(phoneSpeechProvider).value;
    expect(state, isA<PhoneSpeechOff>());
    expect((state! as PhoneSpeechOff).failed, PinnedDownloadFailure.network);
  });

  testWidgets('**the guard**: stopping a hearing on the phone stops its '
      'engine; stopping a Gemini one leaves the engine alone', (tester) async {
    await tester.pumpWidget(host(const SizedBox()));
    final c = ProviderScope.containerOf(tester.element(find.byType(SizedBox)));
    final jobs = c.read(hearJobsProvider.notifier);
    jobs.cancel(_url);
    expect(engine.cancelled, 0);
    modelOn();
    await tester.runAsync(() => c.read(phoneSpeechProvider.future));
    engine.hold = Completer<void>();
    final run = done(jobs.start(item(), 'ar', phone: true));
    await settle(tester, () => engine.inputs.isNotEmpty);
    jobs.cancel(_url);
    engine.hold!.complete();
    await settle(tester, run);
    expect(engine.cancelled, 1);
  });

  group('one clip heard at a time', () {
    Future<(ProviderContainer, HearJobs)> ready(WidgetTester tester) async {
      modelOn();
      await tester.pumpWidget(host(const SizedBox()));
      final c = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox)),
      );
      await tester.runAsync(() => c.read(phoneSpeechProvider.future));
      engine.hold = Completer<void>();
      return (c, c.read(hearJobsProvider.notifier));
    }

    testWidgets('**the guard**: a second clip waits its turn while the phone '
        'hears one, then is heard, never refused as busy', (tester) async {
      final (c, jobs) = await ready(tester);
      final first = done(jobs.start(item(), 'en', phone: true));
      await settle(tester, () => engine.inputs.isNotEmpty);
      final second = done(jobs.start(item(_second), 'en', phone: true));
      await settle(tester, () => c.read(hearJobsProvider)[_second] != null);
      expect(c.read(hearJobsProvider)[_second]!.waiting, isTrue);
      expect(engine.inputs, hasLength(1));
      engine.hold!.complete();
      await settle(tester, () => first() && second());
      expect(engine.inputs, hasLength(2));
      expect(c.read(hearJobsProvider)[_second]?.failure, isNull);
    });

    testWidgets('**the guard**: stopping a waiting clip takes it off the '
        'line at once and leaves the one being heard', (tester) async {
      final (c, jobs) = await ready(tester);
      final first = done(jobs.start(item(), 'en', phone: true));
      await settle(tester, () => engine.inputs.isNotEmpty);
      final second = done(jobs.start(item(_second), 'en', phone: true));
      await settle(tester, () => c.read(hearJobsProvider)[_second] != null);
      jobs.cancel(_second);
      expect(c.read(hearJobsProvider)[_second], isNull);
      expect(engine.cancelled, 0);
      engine.hold!.complete();
      await settle(tester, () => first() && second());
      expect(engine.inputs, hasLength(1), reason: 'never heard');
    });

    testWidgets('**the guard**: stopping all AI leaves a hearing on the phone '
        'running, as nothing of it is sent', (tester) async {
      final (c, jobs) = await ready(tester);
      final run = done(jobs.start(item(), 'en', phone: true));
      await settle(tester, () => engine.inputs.isNotEmpty);
      jobs.holdAll(AiBlockedBy.aiOff);
      expect(engine.cancelled, 0);
      expect(c.read(hearJobsProvider)[_url]!.busy, isTrue);
      engine.hold!.complete();
      await settle(tester, run);
      expect((await tester.runAsync(kept))!, hasLength(1));
    });

    testWidgets('**the guard**: each clip is heard in a folder of its own, '
        'gone once it is done', (tester) async {
      final (_, jobs) = await ready(tester);
      engine.hold!.complete();
      final first = done(jobs.start(item(), 'en', phone: true));
      final second = done(jobs.start(item(_second), 'en', phone: true));
      await settle(tester, () => first() && second());
      final folders = [for (final p in engine.pcms) File(p).parent.path];
      expect(folders.toSet(), hasLength(2));
      for (final f in folders) {
        expect(Directory(f).existsSync(), isFalse, reason: f);
      }
    });
  });

  testWidgets('**the guard**: a private clip says before the tap that only '
      'what is said is written down, and no line goes to translation', (
    tester,
  ) async {
    modelOn();
    await deepSeek();
    serverName = 'Kids/forms.mp4';
    await AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
    ).setPrivate(const PrivateList(folders: {'Kids'}));
    final l = await open(tester);
    expect(find.textContaining(l.hearPrivateSaidOnly), findsOneWidget);
    await tester.tap(find.text(l.hearSaidOnlyGo));
    await settle(tester, () => engine.inputs.isNotEmpty);
    await settle(tester);
    expect(wire.translated, isEmpty);
    final texts = (await tester.runAsync(kept))!;
    expect(texts.map((t) => t.source), [Transcript.speech]);
  });

  testWidgets('**the guard**: a private clip\'s sound is never offered to '
      'Gemini: the reason shows and the button is off', (tester) async {
    await geminiKey();
    serverName = 'Kids/forms.mp4';
    await AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
    ).setPrivate(const PrivateList(folders: {'Kids'}));
    final l = await open(tester);
    expect(find.textContaining(l.aiFailPrivateClip), findsOneWidget);
    final go = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(l.hearGo),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(go.onPressed, isNull);
    expect(wire.toGoogle, isEmpty);
  });

  testWidgets('**the guard**: with all AI stopped the phone still hears, '
      'and says nothing goes for translation', (tester) async {
    modelOn();
    await deepSeek();
    final l = await open(tester, off: true);
    expect(find.textContaining(l.hearAiOffSaidOnly), findsOneWidget);
    await tester.tap(find.text(l.hearSaidOnlyGo));
    await settle(tester, () => engine.inputs.isNotEmpty);
    await settle(tester);
    expect(wire.translated, isEmpty);
  });

  testWidgets('the row shows only on a phone that runs the engine, and says '
      'the size before anything is fetched', (tester) async {
    engine = _Engine(canRun: false);
    await tester.pumpWidget(host(const Scaffold(body: HearCard())));
    await settle(tester);
    expect(find.byType(HearPhoneRow), findsOneWidget);
    final l = MTLocalizations.of(tester.element(find.byType(HearCard)));
    expect(find.text(l.hearPhone), findsNothing);
    expect(find.textContaining(l.hearPrivacyPhone), findsNothing);

    engine = _Engine();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(const Scaffold(body: HearCard())));
    await settle(tester);
    expect(find.text(l.hearPhone), findsOneWidget);
    expect(find.textContaining(l.hearPrivacyPhone), findsOneWidget);
    expect(
      find.text(l.hearPhoneHint(mtFormatSize(phoneSpeechBytes))),
      findsOneWidget,
    );
    expect(downloader.fetched, isEmpty);
  });

  testWidgets('the phone\'s sheet and the settings row fit every size and '
      'type scale, in both languages', (tester) async {
    modelOn();
    await deepSeek();
    await geminiKey();
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await expectNoOverflow(
        tester,
        () => host(
          Scaffold(
            body: Consumer(
              builder: (context, ref, _) => SingleChildScrollView(
                child: Column(
                  children: [
                    HearSheet(item: item()),
                    const HearCard(),
                  ],
                ),
              ),
            ),
          ),
          locale: locale,
        ),
      );
    }
  });
}
