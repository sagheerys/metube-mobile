import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/speech/speech_catalog.dart';
import 'package:metube_desktop/data/text_sources_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/clip/text_source_menu.dart';
import 'package:metube_desktop/features/speech/speech_words.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

const _url = 'https://www.youtube.com/watch?v=talk0000000';

Transcript _t(String source, String text, {String language = 'en'}) =>
    Transcript(
      canonicalUrl: _url,
      language: language,
      source: source,
      fetchedAt: DateTime(2026, 11, 20),
      model: source == Transcript.speech ? SpeechModel.accurate.id : null,
      segments: [
        TranscriptSegment(
          start: Duration.zero,
          end: const Duration(seconds: 2),
          text: text,
        ),
      ],
    );

final _platform = _t(Transcript.captions, 'from the platform');
final _heard = _t(Transcript.speech, 'heard by a model');

void main() {
  late Directory dir;
  late TranscriptStore store;
  late MemoryKeyValueStore prefs;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_sources_');
    store = TranscriptStore(dir);
    prefs = MemoryKeyValueStore();
  });
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // A read still under way may hold a file; the folder is the
      // system's temporary one.
    }
  });

  List<Override> overrides() => [
    keyValueStoreProvider.overrideWithValue(prefs),
    transcriptStoreProvider.overrideWithValue(store),
    apiClientProvider.overrideWithValue(null),
    libraryItemsProvider.overrideWith(
      (ref) async => [
        LibraryItem(
          canonicalUrl: _url,
          title: 'Home Lab Hour',
          onServer: true,
          serverFilename: 'Talks/hour.mp4',
        ),
      ],
    ),
  ];

  const key = (canonicalUrl: _url, serverFilename: null);

  group('the text shown', () {
    late ProviderContainer app;
    setUp(() async {
      await store.write(_platform);
      await store.write(_heard);
      app = ProviderContainer(overrides: overrides());
    });
    tearDown(() => app.dispose());

    test('**the guard**: the platform text by default, though a model '
        'wrote one in the same language', () async {
      final shown = await app.read(transcriptForProvider(key).future);
      expect(shown?.source, Transcript.captions);
    });

    test(
      '**the guard**: the source chosen for the clip, kept for the sync',
      () async {
        await chooseSourceIn(app, _heard);
        final shown = await app.read(transcriptForProvider(key).future);
        expect(shown?.segments.single.text, 'heard by a model');
        expect(await TextSources(store: prefs, mutex: PrefsMutex()).chosen(), {
          TextSources.keyOf(_url, 'en'): Transcript.speech,
        });
      },
    );

    test('"prefer AI text" shows what a model wrote', () async {
      await TextSources(store: prefs, mutex: PrefsMutex()).setPreferAi(true);
      final shown = await app.read(transcriptForProvider(key).future);
      expect(shown?.source, Transcript.speech);
    });

    test('**the guard**: the reading room offers one language once, not '
        'once for each source', () async {
      await store.write(_t(Transcript.captions, 'منصة', language: 'ar'));
      final languages = await app.read(
        transcriptLanguagesProvider(_url).future,
      );
      expect(languages.map((t) => t.language), unorderedEquals(['en', 'ar']));
      expect((await app.read(clipSourcesProvider(_url).future)).length, 3);
    });
  });

  testWidgets('**the guard**: the menu lists both sources of the language, '
      'ticks the one shown, and picking the other shows it', (tester) async {
    await tester.runAsync(() async {
      await store.write(_platform);
      await store.write(_heard);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MTDesktopApp(
          child: MaterialApp(
            theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
            locale: const Locale('en'),
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(child: TextSourceButton(shown: _platform)),
            ),
          ),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();
    }

    await settle();
    final l = MTLocalizations.of(tester.element(find.byType(Scaffold)));
    final label = mtMetaLine([
      mtSpokenLanguageName('en'),
      l.transcriptsManagePlatform,
    ]);
    expect(find.text(label), findsOneWidget);
    await tester.tap(find.byType(TextSourceButton));
    await settle();
    expect(find.text(l.transcriptsManageSpeech), findsOneWidget);
    expect(find.text(l.textSourceRefetch), findsOneWidget);
    // One of this computer's speech models, by its name in the app, not
    // its file's id.
    expect(
      find.text(speechModelName(l, SpeechModel.accurate)),
      findsOneWidget,
    );
    await tester.tap(find.text(l.transcriptsManageSpeech));
    await settle();
    final chosen = await tester.runAsync(
      () => TextSources(store: prefs, mutex: PrefsMutex()).chosen(),
    );
    expect(chosen, {TextSources.keyOf(_url, 'en'): Transcript.speech});
  });
}
