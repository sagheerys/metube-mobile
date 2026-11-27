import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/transcripts/manage/manage_data.dart';
import 'package:metube_super/features/transcripts/manage/manage_screen.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _talk = 'https://www.youtube.com/watch?v=talk0000000';
const _song = 'https://www.youtube.com/watch?v=song0000000';
const _docs = 'https://www.youtube.com/watch?v=docs0000000';

final _library = [
  for (final (url, title) in [
    (_talk, 'Home Lab Hour, episode 12'),
    (_song, 'Counting songs'),
    (_docs, 'Docker mistakes'),
  ])
    LibraryItem(
      canonicalUrl: url,
      title: title,
      onServer: true,
      serverFilename: '$title.mp4',
      timestamp: DateTime(2026, 11, 1),
    ),
];

Transcript _text(
  String url,
  String language,
  String source, {
  String? model,
  String? from,
}) => Transcript(
  canonicalUrl: url,
  language: language,
  source: source,
  model: model,
  from: from,
  fetchedAt: DateTime(2026, 11, 20),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 2),
      text: 'hi',
    ),
  ],
);

/// The platform's English for the talk and its Arabic translation; two
/// hearing models' work on the song and the docs clip.
final _kept = [
  _text(_talk, 'en', Transcript.captions),
  _text(_talk, 'ar', Transcript.translation, model: 'haiku', from: 'en'),
  _text(_song, 'en', Transcript.speech, model: 'whisper-small'),
  _text(_docs, 'en', Transcript.speech, model: 'whisper-medium'),
];

Artifact _card(String url, String source) => Artifact(
  id: ArtifactId(ClipCard.kind, url, 'ar'),
  model: 'm',
  createdAt: DateTime(2026, 11, 21),
  data: ClipCard(
    summary: 'about it',
    basis: CardBasis(source: source, language: 'en'),
  ).toJson(),
);

void main() {
  late Directory dir;
  late Directory root;
  late TranscriptStore texts;
  late ArtifactStore results;
  late MemoryKeyValueStore prefs;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('super_manage_');
    root = Directory('${dir.path}${Platform.pathSeparator}t');
    texts = TranscriptStore(root);
    results = ArtifactStore(
      Directory('${dir.path}${Platform.pathSeparator}ai'),
    );
    prefs = MemoryKeyValueStore();
  });
  // A read the page started may still hold a file as the test ends; the
  // folder is the system's temporary one, emptied in time.
  tearDown(() {
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Left for the system to clear.
    }
  });

  Widget host({
    Locale locale = const Locale('en'),
    List<TranscriptEntry>? fixed,
  }) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(prefs),
      transcriptsRootProvider.overrideWith((ref) async => root),
      aiArtifactStoreProvider.overrideWithValue(results),
      libraryItemsProvider.overrideWith((ref) async => _library),
      if (fixed != null)
        transcriptEntriesProvider.overrideWith((ref) async => fixed),
    ],
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      locale: locale,
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: const TranscriptsManageScreen(),
    ),
  );

  // Each file read is a few turns of the real event loop.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  Future<MTLocalizations> open(WidgetTester tester) async {
    await tester.runAsync(() async {
      await prefs.setBool(TranscriptsEnabled.prefsKey, true);
      for (final t in _kept) {
        await texts.write(t);
      }
      await results.write(_card(_song, Transcript.speech));
      await results.write(_card(_talk, Transcript.captions));
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());
    await settle(tester);
    return MTLocalizations.of(tester.element(find.byType(Scaffold)));
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  Finder fact(String value) => find.textContaining(value, findRichText: true);

  Future<List<TranscriptEntry>> left(WidgetTester tester) async =>
      (await tester.runAsync(() => texts.entries().toList()))!;

  testWidgets('**the guard**: a source picked opens its models; one '
      "model's transcripts go with the summaries made from them, and "
      'nothing else', (tester) async {
    final l = await open(tester);
    expect(find.text('small'), findsNothing);
    await tap(tester, find.text(l.transcriptsManageSpeech));
    await tap(tester, find.text(hearingModelName('whisper-small')));
    expect(find.textContaining('Counting songs'), findsOneWidget);
    await tap(tester, find.text(l.transcriptsManageDeleteThese));
    expect(fact(l.transcriptsManageCards(1)), findsOneWidget);
    // This phone does not sync: no word of other devices.
    expect(fact(l.transcriptsManageWhereValue), findsNothing);
    final one = l.transcriptsManageCount(1);
    await tap(tester, find.text(l.transcriptsManageDeleteGo(one)));

    final kept = await left(tester);
    expect(kept, hasLength(3));
    expect(kept.map((e) => e.canonicalUrl), isNot(contains(_song)));
    final cards = (await tester.runAsync(() => results.readAll().toList()))!;
    expect(cards.single.id.canonicalUrl, _talk);
    final gone = TranscriptsGone(store: prefs, mutex: PrefsMutex());
    // The transcript, and the summary made from it, so no device hands
    // either back.
    // A speech transcript is named from its source too, beside the
    // platform's text of the same language.
    expect((await tester.runAsync(gone.since))!.keys, {
      TranscriptStore.nameFor(_song, 'en', source: Transcript.speech),
      SyncResults.goneKey(_card(_song, Transcript.speech).id),
    });
  });

  testWidgets('**the guard**: "delete every machine-made one" leaves the '
      "platform's transcripts, and says so first", (tester) async {
    final l = await open(tester);
    await tap(tester, find.text(l.transcriptsManageDeleteDots));
    expect(fact(l.transcriptsManagePlatformStays(1)), findsOneWidget);
    final three = l.transcriptsManageCount(3);
    await tap(tester, find.text(l.transcriptsManageDeleteGo(three)));
    expect((await left(tester)).single.source, Transcript.captions);
  });

  testWidgets('one platform transcript deleted marks the translation made '
      'from it', (tester) async {
    final l = await open(tester);
    await tap(tester, find.text(l.transcriptsManagePlatform));
    await tap(tester, find.byTooltip(l.transcriptsManageDeleteOne));
    expect(fact(l.transcriptsManageDerived(1)), findsOneWidget);
    expect(find.text(l.transcriptsManageExportFirst), findsOneWidget);
    await tap(
      tester,
      find.text(l.transcriptsManageDeleteGo(l.transcriptsManageCount(1))),
    );
    expect(await left(tester), hasLength(3));
    await tap(tester, find.text(l.transcriptsManageTranslation));
    expect(find.text(l.transcriptsManageOrphan), findsOneWidget);
  });

  testWidgets("**the guard**: in Arabic a transcript's date reads in "
      'Western digits, as the rest of the app writes them', (tester) async {
    final entries = [for (final t in _kept) TranscriptEntry.of(t, 4200)];
    await tester.pumpWidget(host(locale: const Locale('ar'), fixed: entries));
    await tester.pumpAndSettle();
    final l = MTLocalizations.of(tester.element(find.byType(Scaffold)));
    await tester.tap(find.text(l.transcriptsManagePlatform));
    await tester.pumpAndSettle();
    expect(find.textContaining('20 '), findsWidgets);
    expect(find.textContaining('٢٠'), findsNothing);
  });

  group('fits every phone, tablet and text size', () {
    final entries = [for (final t in _kept) TranscriptEntry.of(t, 4200)];

    testWidgets('the page, and with nothing kept', (tester) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await expectNoOverflow(
          tester,
          () => host(locale: locale, fixed: entries),
        );
        await expectNoOverflow(
          tester,
          () => host(locale: locale, fixed: const []),
        );
      }
    });

    testWidgets('a model picked, with the button at the foot, and the '
        'delete dialog, at the largest text on the smallest phone', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(host(locale: locale, fixed: entries));
        await tester.pumpAndSettle();
        final l = MTLocalizations.of(tester.element(find.byType(Scaffold)));
        await tester.ensureVisible(find.text(l.transcriptsManageSpeech));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.transcriptsManageSpeech));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.text(hearingModelName('whisper-small')),
        );
        await tester.tap(find.text(hearingModelName('whisper-small')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.transcriptsManageDeleteThese));
        // The dialog counts the summaries on disk before it shows.
        await settle(tester);
        final error = tester.takeException();
        if (error != null) fail('overflow\n$error');
        await tester.tap(find.text(l.cancel));
        await tester.pumpAndSettle();
      }
    });
  });
}
