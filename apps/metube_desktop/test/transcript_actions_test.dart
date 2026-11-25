import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/clip/transcript_actions.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

const _url = 'https://www.youtube.com/watch?v=talk0000000';

final _platform = Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 20),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 2),
      text: 'old words',
    ),
  ],
);

/// The server's files: one subtitles file beside every clip.
class _Server implements MeTubeApiClient {
  final asked = <String>[];

  @override
  Future<String> fetchText(String serverFilename, {int maxBytes = 0}) async {
    asked.add(serverFilename);
    return 'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nthe elephants\n';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  late Directory dir;
  late TranscriptStore store;
  late MemoryKeyValueStore prefs;
  late _Server server;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_actions_');
    store = TranscriptStore(dir);
    prefs = MemoryKeyValueStore();
    server = _Server();
  });
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // A read the widget started may still hold a file; the folder is
      // the system's temporary one.
    }
  });

  Widget host(Widget child) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(prefs),
      transcriptStoreProvider.overrideWithValue(store),
      apiClientProvider.overrideWithValue(server),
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
    ],
    child: MTDesktopApp(
      child: MaterialApp(
        theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
        locale: const Locale('en'),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  MTLocalizations l10n(WidgetTester tester) =>
      MTLocalizations.of(tester.element(find.byType(Scaffold)));

  TranscriptsGone gone() => TranscriptsGone(store: prefs, mutex: PrefsMutex());

  testWidgets('**the guard**: the platform transcript a clip shows can be '
      'deleted there, for every synced device', (tester) async {
    await tester.runAsync(() => store.write(_platform));
    await tester.pumpWidget(host(TranscriptAction(transcript: _platform)));
    await settle(tester);
    final l = l10n(tester);
    await tester.tap(find.text(l.transcriptsManageDeleteOne));
    await settle(tester);
    final one = l.transcriptsManageCount(1);
    await tester.tap(find.text(l.transcriptsManageDeleteGo(one)));
    await settle(tester);
    expect(await tester.runAsync(() => store.readFor(_url)), isEmpty);
    expect((await tester.runAsync(gone().since))!.keys, [
      TranscriptStore.nameFor(_url, 'en'),
    ]);
  });

  testWidgets('**the guard**: a clip whose transcript was deleted says so, '
      'and "fetch it again" reads the server\'s file back', (tester) async {
    await tester.runAsync(
      () => gone().mark([
        for (final language in ['en', 'ar'])
          TranscriptStore.nameFor(_url, language),
      ]),
    );
    await tester.pumpWidget(host(const RefetchOffer(canonicalUrl: _url)));
    await settle(tester);
    final l = l10n(tester);
    expect(find.text(l.transcriptRefetchHint), findsOneWidget);
    await tester.tap(find.text(l.transcriptRefetch));
    await settle(tester);
    expect(server.asked, isNotEmpty);
    final kept = (await tester.runAsync(() => store.readFor(_url)))!;
    expect(kept.single.segments.single.text, 'the elephants');
    // The reader's language only (the test machine reads English): the
    // Arabic one deleted stays deleted.
    expect((await tester.runAsync(gone().since))!.keys, [
      TranscriptStore.nameFor(_url, 'ar'),
    ]);
    expect(find.text(l.transcriptRefetchHint), findsNothing);
    expect(find.text(l.transcriptRefetchDone), findsOneWidget);
  });

  testWidgets('a clip nothing was deleted from offers nothing', (tester) async {
    await tester.pumpWidget(host(const RefetchOffer(canonicalUrl: _url)));
    await settle(tester);
    expect(find.text(l10n(tester).transcriptRefetch), findsNothing);
  });
}
