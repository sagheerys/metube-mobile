import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/source_sheet.dart';
import 'package:metube_super/features/transcripts/text_sources_state.dart';
import 'package:metube_super/features/transcripts/transcript_sheet.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

const _url = 'https://www.youtube.com/watch?v=talk0000000';

Transcript _t(String source, String text) => Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: source,
  fetchedAt: DateTime(2026, 11, 20),
  model: source == Transcript.speech ? 'medium' : null,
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
  late Directory root;
  late MemoryKeyValueStore prefs;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('super_sources_');
    prefs = MemoryKeyValueStore();
    await prefs.setBool(TranscriptsEnabled.prefsKey, true);
    final store = TranscriptStore(root);
    await store.write(_platform);
    await store.write(_heard);
  });
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } on FileSystemException {
      // A read still under way may hold a file; the folder is the
      // system's temporary one.
    }
  });

  List<Override> overrides() => [
    keyValueStoreProvider.overrideWithValue(prefs),
    transcriptsRootProvider.overrideWith((ref) async => root),
    initialSettingsProvider.overrideWithValue(const SuperSettings()),
  ];

  test('**the guard**: what the phone shows of a clip is the platform text '
      'by default, then the source chosen, synced', () async {
    final app = ProviderContainer(overrides: overrides());
    addTearDown(app.dispose);
    final index = await app.read(transcriptIndexProvider.future);
    expect(index.shownFor(_url).single.source, Transcript.captions);
    await chooseSourceIn(app, _heard);
    expect(index.shownFor(_url).single.source, Transcript.speech);
    expect(await TextSources(store: prefs, mutex: PrefsMutex()).chosen(), {
      TextSources.keyOf(_url, 'en'): Transcript.speech,
    });
  });

  testWidgets('**the guard**: the source button beside the text lists both '
      'sources, and picking the other shows its words', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: const Locale('en'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: TranscriptSheet(
              title: 'Home Lab Hour',
              query: '',
              transcripts: [_platform],
              onMoment: (_) {},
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
    expect(find.text('from the platform'), findsOneWidget);
    await tester.tap(find.byType(SourceButton));
    await settle();
    expect(find.text(l.textSourceTitle('English')), findsOneWidget);
    expect(find.text(l.textSourceModel(mtLtrRun('Medium'))), findsOneWidget);
    await tester.tap(find.text(l.transcriptsManageSpeech).last);
    await settle();
    expect(find.text('heard by a model'), findsOneWidget);
    expect(find.text('from the platform'), findsNothing);
  });
}
