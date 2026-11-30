import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/screen/screen_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/clip/clip_action_row.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/panel/summary_card.dart';
import 'package:metube_desktop/shell/panel/summary_offer.dart';
import 'package:metube_desktop/shell/panel/summary_rows.dart';
import 'package:metube_desktop/shell/right_panel.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';
import 'support/temp_dir.dart';

/// The summary of what a clip showed on its screen: alone for a clip with
/// no speech written down, or with what it said.
const _url = 'https://www.instagram.com/reel/tells000000/';

final _item = PlaylistItem(
  canonicalUrl: _url,
  title: 'Video by designer',
  serverFilename: 'Reels/tells.mp4',
  duration: const Duration(seconds: 17),
);

final _library = [
  LibraryItem(
    canonicalUrl: _url,
    title: 'Video by designer',
    onServer: true,
    serverFilename: 'Reels/tells.mp4',
    duration: const Duration(seconds: 17),
    timestamp: DateTime(2026, 11, 23),
  ),
];

/// An invented list of tells read off the screen, and one line said.
final _screen = ScreenText(
  canonicalUrl: _url,
  readAt: DateTime.utc(2026, 11, 23, 20),
  lines: const [
    ScreenLine(Duration(seconds: 1), 'design was vibe-coded'),
    ScreenLine(Duration(seconds: 4), '1. harsh gradients'),
    ScreenLine(Duration(seconds: 6), '2. lucide icons'),
  ],
);

final _said = Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: Transcript.speech,
  fetchedAt: DateTime(2026, 11, 23),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 3),
      text: 'Here is how I can tell a page was made in a hurry.',
    ),
  ],
);

Map<String, Object?> _answer() => {
  'summary': 'A list of tells that a page was made in a hurry.',
  'points': [
    {'at': '0:04', 'text': 'Harsh gradients and Lucide icons.'},
  ],
  'chapters': [],
  'type': 'other',
  'tags': ['design'],
  'mentions': [
    {'name': 'Lucide', 'kind': 'tool', 'at': '0:06', 'url': null},
  ],
};

AiHttpResponse _chat(Object content) => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'id': 'test',
    'object': 'chat.completion',
    'model': 'deepseek-flash',
    'choices': [
      {
        'index': 0,
        'message': {'role': 'assistant', 'content': jsonEncode(content)},
        'finish_reason': 'stop',
      },
    ],
    'usage': {'prompt_tokens': 600, 'completion_tokens': 200},
  }),
);

final class _Replies implements AiTransport {
  _Replies(this.replies);

  final List<AiHttpResponse> replies;
  final sent = <AiHttpRequest>[];

  /// What the last request carried as the user's part.
  String get lastUser {
    final body = jsonDecode(sent.last.body!) as Map<String, Object?>;
    return ((body['messages']! as List).last as Map)['content'] as String;
  }

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    return replies.removeAt(0);
  }
}

void main() {
  late Directory dir;
  late ArtifactStore cards;
  late ScreenTextStore screens;
  late MemorySecretStore secrets;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_screen_cards');
    final sep = Platform.pathSeparator;
    cards = ArtifactStore(Directory('${dir.path}${sep}r'));
    screens = ScreenTextStore(Directory('${dir.path}${sep}s'));
    secrets = MemorySecretStore();
  });
  tearDown(() => removeTempDir(dir));

  ShellHarness harness(_Replies transport, {Transcript? said}) => ShellHarness(
    library: _library,
    transcripts: {_url: ?said},
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      playlistsProvider.overrideWith((ref) async => const []),
      secretStoreProvider.overrideWithValue(secrets),
      aiTransportProvider.overrideWithValue((_) => transport),
      aiArtifactStoreProvider.overrideWithValue(cards),
      screenStoreProvider.overrideWithValue(screens),
    ],
  );

  Future<void> withProvider(ShellHarness h) =>
      AiProviderStore(
        store: h.store,
        secrets: secrets,
        mutex: PrefsMutex(),
        prefix: 'ember_',
      ).save(
        AiProviderSettings(
          templateId: 'deepseek',
          address: AiTemplates.deepSeek.address,
          addedAt: DateTime(2026, 11, 20),
          models: const {AiTask.summary: 'deepseek-flash'},
        ),
        key: AiSecret('sk-test0000aaaa1111bbbb2222'),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<MTLocalizations> openClip(WidgetTester tester, ShellHarness h) async {
    await tester.runAsync(() => screens.write(_screen));
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    h.player.showPlaying([_item], playing: false);
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go(EmberRoutes.item(_url));
    await settle(tester);
    return MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(EmberSidebar)));

  Finder inPanel(Finder f) =>
      find.descendant(of: find.byType(EmberRightPanel), matching: f);

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> openSummary(WidgetTester tester, MTLocalizations l) => tap(
    tester,
    find.descendant(
      of: find.byType(ClipActionRow),
      matching: byLabel(l.aiSummary),
    ),
  );

  testWidgets('**the guard**: a clip with only screen text still offers to '
      'write down its speech, and its screen text can be deleted', (
    tester,
  ) async {
    final h = harness(_Replies([]));
    final l = await openClip(tester, h);
    // The screen shows first, beside the way to what was said.
    expect(inPanel(find.text('1. harsh gradients')), findsOneWidget);
    expect(inPanel(find.text(l.desktopScreenSaid)), findsOneWidget);
    await tap(tester, inPanel(find.text(l.desktopScreenSaid)));
    expect(inPanel(find.text(l.desktopSpeechGo)), findsOneWidget);
    // No offer to read a screen already read.
    expect(inPanel(find.text(l.desktopScreenGo)), findsNothing);

    await tap(tester, inPanel(find.text(l.desktopScreenShown)));
    await tap(tester, inPanel(find.text(l.desktopScreenDelete)));
    expect(find.text(l.desktopScreenDeleteTitle), findsOneWidget);
    await tap(tester, find.text(l.delete).last);
    expect(await tester.runAsync(() => screens.read(_url)), isNull);
    expect(inPanel(find.text('1. harsh gradients')), findsNothing);
    expect(inPanel(find.text(l.desktopSpeechGo)), findsOneWidget);
  });

  testWidgets('**the guard**: a speech transcript can be deleted, and the '
      'clip offers to be transcribed again', (tester) async {
    final transcripts = TranscriptStore(
      Directory('${dir.path}${Platform.pathSeparator}t'),
    );
    final thanks = Transcript(
      canonicalUrl: _url,
      language: 'en',
      source: Transcript.speech,
      fetchedAt: DateTime(2026, 11, 24),
      segments: const [
        TranscriptSegment(
          start: Duration.zero,
          end: Duration(seconds: 8),
          text: 'Thank you.',
        ),
      ],
    );
    await tester.runAsync(() => transcripts.write(thanks));
    final h = ShellHarness(
      library: _library,
      transcriptsOnDisk: true,
      overrides: [
        installedVersionProvider.overrideWith((ref) async => '0.1.0'),
        channelsProvider.overrideWith((ref) async => const ChannelsState([])),
        playlistsProvider.overrideWith((ref) async => const []),
        screenStoreProvider.overrideWithValue(screens),
        transcriptStoreProvider.overrideWithValue(transcripts),
      ],
    );
    final l = await openClip(tester, h);
    expect(inPanel(find.text('Thank you.')), findsOneWidget);
    await tap(tester, inPanel(find.text(l.desktopSpeechTextDelete)));
    expect(find.text(l.desktopSpeechTextDeleteTitle), findsOneWidget);
    await tap(tester, find.text(l.delete).last);
    expect(await tester.runAsync(() => transcripts.readFor(_url)), isEmpty);
    expect(inPanel(find.text('Thank you.')), findsNothing);
    // The screen text is left alone, and the speech can be written again.
    expect(await tester.runAsync(() => screens.read(_url)), isNotNull);
    await tap(tester, inPanel(find.text(l.desktopScreenSaid)));
    expect(inPanel(find.text(l.desktopSpeechGo)), findsOneWidget);
  });

  testWidgets('**the guard**: a clip with only screen text is summarised '
      'from it, said before it is asked for and under the card', (
    tester,
  ) async {
    final transport = _Replies([_chat(_answer())]);
    final h = harness(transport);
    await withProvider(h);
    final l = await openClip(tester, h);
    await openSummary(tester, l);

    expect(inPanel(find.text(l.aiSummaryFromScreen)), findsOneWidget);
    expect(inPanel(find.text(l.aiSummaryTranscribeFirst)), findsOneWidget);
    expect(inPanel(find.text(l.aiSummaryNoText)), findsNothing);
    expect(transport.sent, isEmpty);

    await tap(tester, inPanel(find.text(l.aiSummarize)));
    expect(transport.sent, hasLength(1));
    expect(transport.lastUser, contains('$screenMark 1. harsh gradients'));
    expect(find.byType(SummaryCard), findsOneWidget);
    expect(inPanel(find.textContaining(l.aiSummaryFromScreen)), findsOneWidget);
    // The name only the screen showed says so.
    expect(inPanel(find.byType(ShownMark)), findsOneWidget);
  });

  testWidgets('with the setting off, a clip with only screen text has no '
      'text to summarise', (tester) async {
    final h = harness(_Replies([]));
    await withProvider(h);
    await h.store.setBool(SummaryScreenOn.key, false);
    final l = await openClip(tester, h);
    await openSummary(tester, l);
    expect(inPanel(find.text(l.aiSummaryNoText)), findsOneWidget);
    expect(inPanel(find.text(l.aiSummaryFromScreen)), findsNothing);
  });

  testWidgets('**the guard**: a card made from speech before the screen was '
      'read offers one of both, which says so under it', (tester) async {
    final transport = _Replies([_chat(_answer())]);
    final h = harness(transport, said: _said);
    await withProvider(h);
    await tester.runAsync(
      () => cards.write(
        Artifact(
          id: ArtifactId(ClipCard.kind, _url, 'en'),
          model: 'deepseek-flash',
          createdAt: DateTime.utc(2026, 11, 21),
          data: const ClipCard(
            summary: 'How to tell a page was made in a hurry.',
            basis: CardBasis(source: Transcript.speech, language: 'en'),
          ).toJson(),
          textPrint: cardTextPrint(transcript: _said),
        ),
      ),
    );
    final l = await openClip(tester, h);
    await openSummary(tester, l);
    expect(inPanel(find.text(l.aiSummaryScreenAfter)), findsOneWidget);
    // Not stale: its own text has not changed.
    expect(inPanel(find.text(l.aiSummaryStale)), findsNothing);

    await tap(tester, inPanel(find.text(l.aiSummaryScreenAfterAction)));
    expect(transport.lastUser, contains('$screenMark 1. harsh gradients'));
    expect(transport.lastUser, contains('made in a hurry'));
    expect(inPanel(find.text(l.aiSummaryScreenAfter)), findsNothing);
    expect(
      inPanel(
        find.textContaining(
          l.aiSummaryWithScreen(l.aiSummaryFromSpeech(mtLanguageName('en'))),
        ),
      ),
      findsOneWidget,
    );

    // Deleting the screen text makes the card of both stale.
    await tester.runAsync(() => screens.remove(_url));
    containerOf(tester).invalidate(screenTextForProvider(_url));
    await settle(tester);
    expect(inPanel(find.text(l.aiSummaryStale)), findsOneWidget);
  });

  /// The panel without files, a widget test's clock not waiting for them:
  /// the offer with no card, or [card] kept for the clip.
  Future<void> matrix(WidgetTester tester, {Artifact? card}) async {
    final settings = AiProviderSettings(
      templateId: 'deepseek',
      address: AiTemplates.deepSeek.address,
      addedAt: DateTime(2026, 11, 20),
      models: const {AiTask.summary: 'deepseek-flash'},
    );
    late ShellHarness h;
    await expectNoOverflow(
      tester,
      () => (h = ShellHarness(
        library: _library,
        overrides: [
          installedVersionProvider.overrideWith((ref) async => '0.1.0'),
          channelsProvider.overrideWith((ref) async => const ChannelsState([])),
          playlistsProvider.overrideWith((ref) async => const []),
          summaryShownProvider.overrideWith((ref, url) => true),
          clipCardProvider.overrideWith((ref, url) async => card),
          cardProviderProvider.overrideWithValue(
            CardProvider(settings, 'deepseek-flash'),
          ),
          cardEstimateProvider.overrideWith(
            (ref, key) async =>
                const CardEstimate(input: 600, output: 400, parts: 1),
          ),
          screenTextForProvider.overrideWith((ref, url) async => _screen),
          summaryScreenForProvider.overrideWith((ref, url) async => _screen),
        ],
      )).app(),
      then: (tester) async {
        h.player.showPlaying([_item], playing: false);
        GoRouter.of(tester.element(find.byType(EmberSidebar)))
            .go(EmberRoutes.item(_url));
        await tester.pumpAndSettle();
        containerOf(tester)
            .read(panelTabRequestProvider.notifier)
            .state = PanelTabRequest(
          PanelTab.summary,
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(card == null ? SummaryOffer : SummaryCard),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'the offer from the screen fits every window, text size '
    'and language',
    (tester) => matrix(tester),
  );

  testWidgets('a card from speech with the screen read after, and a long '
      'name only shown, fit every window', (tester) async {
    await matrix(
      tester,
      card: Artifact(
        id: ArtifactId(ClipCard.kind, _url, 'en'),
        model: 'deepseek-flash',
        createdAt: DateTime.utc(2026, 11, 21),
        data: const ClipCard(
          summary: 'How to tell a page was made in a hurry.',
          basis: CardBasis(source: Transcript.speech, language: 'en'),
          mentions: [
            CardMention(
              name: 'Space Grotesk, Inter and Geist type families',
              kind: MentionKind.other,
              evidence: MentionEvidence.screen,
              at: Duration(seconds: 10),
            ),
          ],
        ).toJson(),
      ),
    );
  });
}
