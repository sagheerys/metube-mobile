import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/settings/manage/manage_data.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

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
/// speech models' work on the song and the docs clip.
final _kept = [
  _text(_talk, 'en', Transcript.captions),
  _text(_talk, 'ar', Transcript.translation, model: 'haiku', from: 'en'),
  _text(_song, 'en', Transcript.speech, model: 'small-model'),
  _text(_docs, 'en', Transcript.speech, model: 'medium-model'),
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
  late TranscriptStore texts;
  late ArtifactStore results;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_manage_');
    texts = TranscriptStore(Directory('${dir.path}${Platform.pathSeparator}t'));
    results = ArtifactStore(
      Directory('${dir.path}${Platform.pathSeparator}ai'),
    );
  });
  // Windows may still hold a file just written for a moment: the
  // temporary folder is asked again, then left.
  tearDown(() async {
    for (var i = 0; i < 5; i++) {
      try {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  });

  List<Override> common() => [
    installedVersionProvider.overrideWith((ref) async => '0.1.0'),
    channelsProvider.overrideWith((ref) async => const ChannelsState([])),
    playlistsProvider.overrideWith((ref) async => const []),
  ];

  ShellHarness onDisk() => ShellHarness(
    library: _library,
    transcriptsOnDisk: true,
    overrides: [
      ...common(),
      transcriptStoreProvider.overrideWithValue(texts),
      aiArtifactStoreProvider.overrideWithValue(results),
    ],
  );

  // Each file read is a few turns of the real event loop: a page of four
  // transcripts takes some dozens.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  void go(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/transcriptsManage');

  Future<MTLocalizations> open(WidgetTester tester, ShellHarness h) async {
    await tester.runAsync(() async {
      for (final t in _kept) {
        await texts.write(t);
      }
      await results.write(_card(_song, Transcript.speech));
      await results.write(_card(_talk, Transcript.captions));
    });
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    go(tester);
    await settle(tester);
    return MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  /// A line of the dialog's facts, drawn after its label.
  Finder fact(String value) => find.textContaining(value, findRichText: true);

  Future<List<TranscriptEntry>> left(WidgetTester tester) async =>
      (await tester.runAsync(() => texts.entries().toList()))!;

  testWidgets('**the guard**: one model\'s transcripts go with the summaries '
      'made from them, on every device, and nothing else', (tester) async {
    final h = onDisk();
    final l = await open(tester, h);
    expect(find.text(l.transcriptsManageSpeech), findsOneWidget);
    await tap(tester, find.text(hearingModelName('small-model')));
    expect(find.textContaining('Counting songs'), findsOneWidget);
    await tap(tester, find.text(l.transcriptsManageDeleteThese));
    expect(fact(l.transcriptsManageCards(1)), findsOneWidget);
    // This computer does not sync: no word of other devices.
    expect(fact(l.desktopTranscriptsManageWhereValue), findsNothing);
    final one = l.transcriptsManageCount(1);
    await tap(tester, find.text(l.transcriptsManageDeleteGo(one)));

    final kept = await left(tester);
    expect(kept.map((e) => e.canonicalUrl), isNot(contains(_song)));
    expect(kept, hasLength(3));
    final cards = (await tester.runAsync(() => results.readAll().toList()))!;
    expect(cards.single.id.canonicalUrl, _talk);
    final gone = TranscriptsGone(store: h.store, mutex: PrefsMutex());
    // A deletion mark for the transcript and for the summary made from
    // it, so no synced device hands either back.
    // A speech transcript is named from its source too, beside the
    // platform's text of the same language.
    expect((await tester.runAsync(gone.since))!.keys, {
      TranscriptStore.nameFor(_song, 'en', source: Transcript.speech),
      SyncResults.goneKey(_card(_song, Transcript.speech).id),
    });
    expect(find.text(l.transcriptsManageDeleted(one)), findsNothing);
    expect(
      find.text(
        l.transcriptsManageDeletedWith(one, l.transcriptsManageCardsShort(1)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('**the guard**: "delete every machine-made one" leaves the '
      "platform's transcripts, and says so first", (tester) async {
    final l = await open(tester, onDisk());
    await tap(tester, find.text(l.transcriptsManageDeleteDots));
    expect(fact(l.transcriptsManagePlatformStays(1)), findsOneWidget);
    final three = l.transcriptsManageCount(3);
    await tap(tester, find.text(l.transcriptsManageDeleteGo(three)));
    final kept = await left(tester);
    expect(kept.single.source, Transcript.captions);
  });

  testWidgets('deleting one transcript leaves the rest of its source, and a '
      'translation whose source text went is marked', (tester) async {
    final l = await open(tester, onDisk());
    await tap(tester, find.text(l.transcriptsManagePlatform));
    await tap(tester, find.byTooltip(l.transcriptsManageDeleteOne));
    expect(fact(l.transcriptsManageDerived(1)), findsOneWidget);
    expect(fact(l.transcriptsManagePlatformAfter), findsOneWidget);
    expect(find.text(l.transcriptsManageExportFirst), findsOneWidget);
    await tap(
      tester,
      find.text(l.transcriptsManageDeleteGo(l.transcriptsManageCount(1))),
    );
    expect((await left(tester)).length, 3);
    await tap(tester, find.text(l.transcriptsManageTranslation));
    expect(find.text(l.transcriptsManageOrphan), findsOneWidget);
  });

  group('fits every window, text size and language', () {
    final entries = [for (final t in _kept) TranscriptEntry.of(t, 4200)];
    ShellHarness fixed() => ShellHarness(
      library: _library,
      overrides: [
        ...common(),
        transcriptEntriesProvider.overrideWith((ref) async => entries),
      ],
    );

    testWidgets('the page, a model picked, and the delete dialog', (
      tester,
    ) async {
      Future<void> walk(WidgetTester tester) async {
        go(tester);
        await tester.pumpAndSettle();
        final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
        await tester.ensureVisible(find.text(hearingModelName('small-model')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(hearingModelName('small-model')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(l.transcriptsManageDeleteThese));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.transcriptsManageDeleteThese));
        await tester.pumpAndSettle();
        final error = tester.takeException();
        if (error != null) fail('overflow\n$error');
        await tester.tap(find.text(l.cancel));
        await tester.pumpAndSettle();
      }

      await expectNoOverflow(tester, () => fixed().app(), then: walk);
    });

    testWidgets('with no transcripts at all', (tester) async {
      await expectNoOverflow(
        tester,
        () => ShellHarness(
          library: _library,
          overrides: [
            ...common(),
            transcriptEntriesProvider.overrideWith((ref) async => const []),
          ],
        ).app(),
        then: (t) async => go(t),
      );
    });
  });
}
