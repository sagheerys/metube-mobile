import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/refetch.dart';
import 'package:metube_super/features/transcripts/sidecar_backfill.dart';
import 'package:metube_super/features/transcripts/transcript_foot.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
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

const _item = LibraryItem(
  canonicalUrl: _url,
  title: 'Home Lab Hour',
  onServer: true,
  serverFilename: 'Talks/hour.mp4',
);

/// The server's files: one subtitles file beside every clip.
class _Server implements MeTubeApi {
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
  late Directory root;
  late MemoryKeyValueStore prefs;
  late _Server server;

  setUp(() {
    root = Directory.systemTemp.createTempSync('super_foot_');
    prefs = MemoryKeyValueStore();
    server = _Server();
  });
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } on FileSystemException {
      // A read the widget started may still hold a file; the folder is
      // the system's temporary one.
    }
  });

  TranscriptStore store() => TranscriptStore(root);
  TranscriptsGone gone() => TranscriptsGone(store: prefs, mutex: PrefsMutex());

  Widget host(Widget Function(BuildContext page) build) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(prefs),
      transcriptsRootProvider.overrideWith((ref) async => root),
      sidecarApiProvider.overrideWithValue(server),
      initialSettingsProvider.overrideWithValue(const SuperSettings()),
    ],
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      locale: const Locale('en'),
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: Scaffold(body: Builder(builder: build)),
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

  testWidgets('**the guard**: the platform transcript in the sheet can be '
      'deleted there, for every synced device, and the sheet closes', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await prefs.setBool(TranscriptsEnabled.prefsKey, true);
      await store().write(_platform);
    });
    var closed = 0;
    await tester.pumpWidget(
      host((_) => TranscriptFoot(shown: _platform, onGone: () => closed++)),
    );
    await settle(tester);
    final l = l10n(tester);
    await tester.tap(find.text(l.transcriptsManageDeleteOne));
    await settle(tester);
    final one = l.transcriptsManageCount(1);
    await tester.tap(find.text(l.transcriptsManageDeleteGo(one)));
    await settle(tester);
    expect(await tester.runAsync(() => store().readFor(_url)), isEmpty);
    expect((await tester.runAsync(gone().since))!.keys, [
      TranscriptStore.nameFor(_url, 'en'),
    ]);
    expect(closed, 1);
  });

  testWidgets('**the guard**: the menu of a clip whose transcript was '
      'deleted offers "fetch it again", which reads the server\'s file '
      'back', (tester) async {
    await tester.runAsync(() async {
      await prefs.setBool(TranscriptsEnabled.prefsKey, true);
      await gone().mark([TranscriptStore.nameFor(_url, 'en')]);
    });
    await tester.pumpWidget(
      host(
        (page) => TextButton(
          onPressed: () => showModalBottomSheet<void>(
            context: page,
            builder: (_) => RefetchTile(item: _item, host: page),
          ),
          child: const Text('menu'),
        ),
      ),
    );
    await tester.tap(find.text('menu'));
    await settle(tester);
    final l = l10n(tester);
    await tester.tap(find.text(l.transcriptRefetch));
    await settle(tester);
    expect(server.asked, isNotEmpty);
    final kept = (await tester.runAsync(() => store().readFor(_url)))!;
    expect(kept.single.segments.single.text, 'the elephants');
    expect(await tester.runAsync(gone().since), isEmpty);
    expect(find.text(l.transcriptRefetchDone), findsOneWidget);
  });

  testWidgets('a clip nothing was deleted from offers nothing', (tester) async {
    await tester.pumpWidget(
      host((page) => RefetchTile(item: _item, host: page)),
    );
    await settle(tester);
    expect(find.text(l10n(tester).transcriptRefetch), findsNothing);
  });
}
