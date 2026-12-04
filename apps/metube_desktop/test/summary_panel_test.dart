import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/clip/clip_action_row.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/panel/summary_card.dart';
import 'package:metube_desktop/shell/panel/summary_rows.dart';
import 'package:metube_desktop/shell/right_panel.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'support/shell_harness.dart';
import 'support/temp_dir.dart';

const _url = 'https://www.youtube.com/watch?v=backups0000';
const _other = 'https://www.youtube.com/watch?v=songs000000';

final _item = PlaylistItem(
  canonicalUrl: _url,
  title: 'Home Lab Hour, episode 12',
  uploader: 'Lab Hour',
  serverFilename: 'Talks/episode12.mp4',
  duration: const Duration(minutes: 2),
);

final _library = [
  LibraryItem(
    canonicalUrl: _url,
    title: 'Home Lab Hour, episode 12',
    onServer: true,
    serverFilename: 'Talks/episode12.mp4',
    duration: const Duration(minutes: 2),
    timestamp: DateTime(2026, 11, 1),
  ),
  LibraryItem(
    canonicalUrl: _other,
    title: 'Counting songs',
    onServer: true,
    serverFilename: 'Kids/songs.mp4',
    timestamp: DateTime(2026, 11, 2),
  ),
];

/// An invented episode: the address `restic.net` is written in it, no
/// other.
final _text = Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 20),
  segments: [
    for (final (s, line) in [
      (0, 'One disk means one point of failure.'),
      (30, 'The rule is three copies, on two media, one outside the house.'),
      (60, 'We copy every night with restic, from restic.net.'),
      (90, 'A backup never restored is not a backup.'),
    ])
      TranscriptSegment(
        start: Duration(seconds: s),
        // A pause before the next line, so each line is a paragraph of its
        // own and keeps its moment.
        end: Duration(seconds: s + 20),
        text: line,
      ),
  ],
);

/// The card the provider answers: one address written in the text, and
/// one it made up.
Map<String, Object?> _answer() => {
  'summary':
      'An episode on home lab backups: the three, two, one rule and a '
      'nightly copy that was restored to prove it works.',
  'points': [
    {'at': '0:30', 'text': 'Three copies, two media, one outside the house.'},
    {'at': '1:00', 'text': 'A nightly copy with restic.'},
  ],
  'chapters': [],
  'type': 'tutorial',
  'tags': ['backups'],
  'mentions': [
    {'name': 'restic', 'kind': 'tool', 'at': '1:00', 'url': 'restic.net'},
    {
      'name': 'Backblaze B2',
      'kind': 'service',
      'at': '1:30',
      'url': 'https://www.backblaze.com/b2',
    },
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
    'usage': {'prompt_tokens': 900, 'completion_tokens': 300},
  }),
);

/// Hands back its replies in order and keeps what was sent.
final class _Replies implements AiTransport {
  _Replies(this.replies);

  final List<AiHttpResponse> replies;
  final sent = <AiHttpRequest>[];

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
  late ArtifactStore store;
  late MemorySecretStore secrets;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_cards');
    store = ArtifactStore(Directory('${dir.path}${Platform.pathSeparator}r'));
    secrets = MemorySecretStore();
  });
  tearDown(() => removeTempDir(dir));

  ShellHarness harness(_Replies transport) => ShellHarness(
    library: _library,
    transcripts: {_url: _text},
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      playlistsProvider.overrideWith((ref) async => const []),
      secretStoreProvider.overrideWithValue(secrets),
      aiTransportProvider.overrideWithValue((_) => transport),
      aiArtifactStoreProvider.overrideWithValue(store),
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

  /// Lets the store's files be read and written: they are real files, which
  /// a widget test's clock does not wait for by itself.
  Future<void> settle(WidgetTester tester) async {
    // Frames rather than "settled": the busy state turns until the file is
    // written, which pumpAndSettle would wait on for ever.
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<MTLocalizations> openClip(WidgetTester tester, ShellHarness h) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    h.player.showPlaying([_item], playing: false);
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go(EmberRoutes.item(_url));
    await settle(tester);
    return MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
  }

  Finder inPanel(Finder f) =>
      find.descendant(of: find.byType(EmberRightPanel), matching: f);

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  testWidgets('without a provider there is no summary tab and no icon', (
    tester,
  ) async {
    final h = harness(_Replies([]));
    final l = await openClip(tester, h);
    expect(inPanel(find.text(l.aiSummary)), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ClipActionRow),
        matching: byLabel(l.aiSummary),
      ),
      findsNothing,
    );
  });

  testWidgets('**the summary**: the cost first, then the card in order; a '
      'point plays from its moment, and a made-up address is never shown', (
    tester,
  ) async {
    final transport = _Replies([_chat(_answer())]);
    final h = harness(transport);
    await withProvider(h);
    final l = await openClip(tester, h);

    // The icon in the clip's row opens the panel on the summary.
    await tap(
      tester,
      find.descendant(
        of: find.byType(ClipActionRow),
        matching: byLabel(l.aiSummary),
      ),
    );
    expect(inPanel(find.text(l.aiSummaryNoneYet)), findsOneWidget);
    // The cost in thousands, before anything is sent.
    final costs = {
      l.aiSummaryCostUnder,
      for (var n = 1; n < 20; n++) l.aiSummaryCost(n),
    };
    expect(
      inPanel(
        find.byWidgetPredicate((w) => w is Text && costs.contains(w.data)),
      ),
      findsOneWidget,
    );
    expect(transport.sent, isEmpty, reason: 'nothing is sent before asked');

    await tap(tester, inPanel(find.text(l.aiSummarize)));
    expect(transport.sent, hasLength(1));
    expect(find.byType(SummaryCard), findsOneWidget);
    expect(
      inPanel(find.textContaining('three, two, one rule')),
      findsOneWidget,
    );
    expect(inPanel(find.text(l.aiSummaryPoints)), findsOneWidget);
    expect(inPanel(find.text(l.aiSummaryMentions)), findsOneWidget);
    expect(
      inPanel(
        find.textContaining(l.aiSummaryFromCaptions(mtLanguageName('en'))),
      ),
      findsOneWidget,
    );

    // One copy button: the address written in the text. The one the
    // model made up is dropped, its name kept.
    expect(inPanel(byLabel(l.aiSummaryCopyAddress)), findsOneWidget);
    expect(inPanel(find.textContaining('Backblaze B2')), findsOneWidget);
    expect(find.textContaining('backblaze.com'), findsNothing);

    // A point's moment plays from there: the start of the paragraph the
    // stamp falls in, which is what the card keeps.
    final stamps = tester.widgetList<StampButton>(
      inPanel(find.byType(StampButton)),
    );
    final last = stamps.map((s) => s.at).reduce((a, b) => a > b ? a : b);
    expect(last, greaterThan(Duration.zero));
    await tap(
      tester,
      inPanel(byLabel(l.aiSummaryJump(mtFormatDuration(last)))).first,
    );
    expect(h.player.sought, last);

    // Saved: the card is a file, read again with no request.
    final saved = await tester.runAsync(
      () => store.read(ArtifactId(ClipCard.kind, _url, 'en')),
    );
    expect(saved?.model, 'deepseek-flash');
    expect(transport.sent, hasLength(1));
  });

  testWidgets('regenerating a card edited by hand asks first', (tester) async {
    final transport = _Replies([]);
    final h = harness(transport);
    await withProvider(h);
    await tester.runAsync(
      () => store.write(
        Artifact(
          id: ArtifactId(ClipCard.kind, _url, 'en'),
          model: 'deepseek-flash',
          createdAt: DateTime(2026, 11, 20),
          edited: true,
          data: const ClipCard(
            summary: 'My own words about this episode.',
            basis: CardBasis(source: Transcript.captions, language: 'en'),
          ).toJson(),
        ),
      ),
    );
    final l = await openClip(tester, h);
    await tap(
      tester,
      find.descendant(
        of: find.byType(ClipActionRow),
        matching: byLabel(l.aiSummary),
      ),
    );
    expect(inPanel(find.text(l.aiSummaryEditedMark)), findsOneWidget);
    await tap(tester, inPanel(find.text(l.aiSummaryRegenerate)));
    expect(find.text(l.aiSummaryReplaceTitle), findsOneWidget);
    await tap(tester, find.text(l.cancel));
    expect(transport.sent, isEmpty);
    expect(inPanel(find.text('My own words about this episode.')), findsOne);
  });

  testWidgets('a failure says why in the user\'s words, with a retry', (
    tester,
  ) async {
    final transport = _Replies([
      const AiHttpResponse(
        status: 401,
        contentType: 'application/json',
        body: '{"error": {"message": "bad key", "type": "invalid_api_key"}}',
      ),
    ]);
    final h = harness(transport);
    await withProvider(h);
    final l = await openClip(tester, h);
    await tap(
      tester,
      find.descendant(
        of: find.byType(ClipActionRow),
        matching: byLabel(l.aiSummary),
      ),
    );
    await tap(tester, inPanel(find.text(l.aiSummarize)));
    expect(inPanel(find.text(l.aiSummaryFailed)), findsOneWidget);
    expect(inPanel(find.text(l.aiFailKeyRejected)), findsOneWidget);
    expect(inPanel(find.text(l.retry)), findsOneWidget);
  });

  testWidgets('**the guard**: a model that refused offers another model', (
    tester,
  ) async {
    final transport = _Replies([
      AiHttpResponse(
        status: 200,
        contentType: 'application/json',
        body: jsonEncode({
          'id': 'chat-9',
          'object': 'chat.completion',
          'model': 'deepseek-flash',
          'choices': [
            {
              'index': 0,
              'message': {'role': 'assistant', 'content': ''},
              'finish_reason': 'content_filter',
            },
          ],
          'usage': {'prompt_tokens': 10, 'completion_tokens': 0},
        }),
      ),
    ]);
    final h = harness(transport);
    await withProvider(h);
    final l = await openClip(tester, h);
    await tap(
      tester,
      find.descendant(
        of: find.byType(ClipActionRow),
        matching: byLabel(l.aiSummary),
      ),
    );
    await tap(tester, inPanel(find.text(l.aiSummarize)));
    expect(inPanel(find.text(l.aiFailRefused)), findsOneWidget);
    expect(inPanel(find.text(l.aiChooseOtherModel)), findsOneWidget);
  });

  testWidgets('the library marks a clip with a summary, and filters by it', (
    tester,
  ) async {
    final h = harness(_Replies([]));
    await tester.runAsync(
      () => store.write(
        Artifact(
          id: ArtifactId(ClipCard.kind, _url, 'en'),
          model: 'deepseek-flash',
          createdAt: DateTime(2026, 11, 20),
          data: const ClipCard(
            summary: 'An episode on backups.',
            basis: CardBasis(source: Transcript.captions, language: 'en'),
          ).toJson(),
        ),
      ),
    );
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(h.app());
    await settle(tester);
    final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
    expect(find.byType(MTSummaryMark), findsOneWidget);
    expect(find.text('Counting songs'), findsOneWidget);
    await tap(tester, find.text(l.aiSummaryHas));
    expect(find.text('Counting songs'), findsNothing);
    expect(find.text('Home Lab Hour, episode 12'), findsOneWidget);
    // "All" lets it go with the other filters.
    await tap(tester, find.text(l.filterAll));
    expect(find.text('Counting songs'), findsOneWidget);
  });

  testWidgets('**the guard**: the moments of what a clip mentions line up '
      'at the end of the row, whatever the length of the name', (tester) async {
    // A moment placed right after a short name would leave the column of
    // moments ragged.
    final player = FakePlayer();
    MentionRow row(String name) => MentionRow(
      player: player,
      mention: CardMention(
        name: name,
        kind: MentionKind.tool,
        evidence: MentionEvidence.spoken,
        at: const Duration(seconds: 30),
      ),
    );
    await tester.pumpWidget(
      MTDesktopApp(
        child: MaterialApp(
          theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SizedBox(
              width: 600,
              child: Column(children: [row('ab'), row('abcdefghij')]),
            ),
          ),
        ),
      ),
    );
    final ends = [
      for (final e in find.byType(StampButton).evaluate())
        tester.getTopRight(find.byWidget(e.widget)).dx,
    ];
    expect(ends, hasLength(2));
    expect(ends.first, ends.last);
  });

  /// The system and user parts of the [i]th request sent.
  (String, String) asked(_Replies transport, int i) {
    final body = jsonDecode(transport.sent[i].body!) as Map<String, Object?>;
    final messages = (body['messages']! as List).cast<Map>();
    return (
      messages.first['content'] as String,
      messages.last['content'] as String,
    );
  }

  Future<void> summarize(WidgetTester tester, MTLocalizations l) async {
    await tap(
      tester,
      find.descendant(
        of: find.byType(ClipActionRow),
        matching: byLabel(l.aiSummary),
      ),
    );
    await tap(tester, inPanel(find.text(l.aiSummarize)));
  }

  testWidgets('**the guard**: a summary is asked at the chosen length with '
      'the user\'s instructions, says its length, and shows the '
      'instructions it was sent with', (tester) async {
    final transport = _Replies([_chat(_answer())]);
    final h = harness(transport);
    await withProvider(h);
    await h.store.setString(SummaryWishes.lengthKey, 'long');
    await h.store.setString(SummaryWishes.extraKey, 'Focus on the tools.');
    final l = await openClip(tester, h);
    await summarize(tester, l);

    final (system, user) = asked(transport, 0);
    expect(system, contains('at most 7 sentences'));
    expect(user, contains("The user's own instructions: Focus on the tools."));
    expect(
      inPanel(find.text(l.aiSummaryLengthAt(l.aiSummaryLengthLong))),
      findsOneWidget,
    );

    await tap(tester, inPanel(find.text(l.aiSummaryShowInstructions)));
    expect(find.text(l.aiSummaryInstructionsTitle), findsOneWidget);
    final shown = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(shown.data, startsWith(system));
    expect(shown.data, endsWith('Focus on the tools.'));
    await tap(tester, find.text(l.done));
  });

  testWidgets('another length from the panel makes this summary again at '
      'it, and keeps it for the next', (tester) async {
    final transport = _Replies([_chat(_answer()), _chat(_answer())]);
    final h = harness(transport);
    await withProvider(h);
    final l = await openClip(tester, h);
    await summarize(tester, l);
    expect(asked(transport, 0).$1, contains('at most 4 sentences'));

    await tap(
      tester,
      inPanel(find.text(l.aiSummaryLengthAt(l.aiSummaryLengthMedium))),
    );
    expect(find.text(l.aiSummaryLengthNote), findsOneWidget);
    await tap(tester, find.text(l.aiSummaryLengthShort));
    expect(transport.sent, hasLength(2));
    expect(asked(transport, 1).$1, contains('at most 2 sentences'));
    expect(await h.store.getString(SummaryWishes.lengthKey), 'short');
    expect(
      inPanel(find.text(l.aiSummaryLengthAt(l.aiSummaryLengthShort))),
      findsOneWidget,
    );
  });

  testWidgets('the summary page keeps the instructions typed there', (
    tester,
  ) async {
    final h = harness(_Replies([]));
    await withProvider(h);
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go(EmberSettingsPane.summary.route);
    await settle(tester);
    final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
    expect(find.text(l.aiSummaryLengthMedium), findsOneWidget);
    // The instructions, the first of the page's two fields.
    await tester.enterText(find.byType(TextField).first, 'Name every command.');
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);
    expect(
      await h.store.getString(SummaryWishes.extraKey),
      'Name every command.',
    );
  });
}
