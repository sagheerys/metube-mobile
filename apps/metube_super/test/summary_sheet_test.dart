import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/card_data.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/summary_card.dart';
import 'package:metube_super/features/ai/summary_rows.dart';
import 'package:metube_super/features/ai/summary_screen.dart';
import 'package:metube_super/features/ai/summary_tab.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/library/widgets/item_actions_sheet.dart';
import 'package:metube_super/features/library/widgets/library_chips.dart';
import 'package:metube_super/features/screen/screen_data.dart'
    show summaryScreenForProvider;
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/transcript_sheet.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show MTPanelTab, mtFormatDuration;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _url = 'https://www.youtube.com/watch?v=backups0000';
const _other = 'https://www.youtube.com/watch?v=songs000000';

const _item = LibraryItem(
  canonicalUrl: _url,
  title: 'Home Lab Hour, episode 12',
  uploader: 'Lab Hour',
  onServer: true,
  serverFilename: 'Talks/episode12.mp4',
  duration: Duration(minutes: 2),
);

const _library = [
  _item,
  LibraryItem(
    canonicalUrl: _other,
    title: 'Counting songs',
    onServer: true,
    serverFilename: 'Kids/songs.mp4',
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
        // A pause before the next line keeps each line a paragraph of its
        // own, with its own moment.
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

Artifact _card({bool edited = false, String summary = 'Backups, briefly.'}) =>
    Artifact(
      id: ArtifactId(ClipCard.kind, _url, 'en'),
      model: 'deepseek-flash',
      createdAt: DateTime(2026, 11, 20),
      edited: edited,
      data: ClipCard(
        summary: summary,
        basis: const CardBasis(source: Transcript.captions, language: 'en'),
      ).toJson(),
    );

void main() {
  late Directory dir;
  late ArtifactStore store;
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('super_cards');
    store = ArtifactStore(Directory('${dir.path}${Platform.pathSeparator}r'));
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  ProviderContainer container(
    _Replies transport, {
    List<Override> more = const [],
  }) {
    final c = ProviderContainer(
      overrides: [
        ...more,
        keyValueStoreProvider.overrideWithValue(prefs),
        secretStoreProvider.overrideWithValue(secrets),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        transcriptIndexProvider.overrideWith(
          (ref) async => TranscriptIndex()..add(_text),
        ),
        libraryItemsProvider.overrideWith((ref) async => _library),
        aiTransportProvider.overrideWithValue((_) => transport),
        aiArtifactStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> withProvider() =>
      AiProviderStore(store: prefs, secrets: secrets, mutex: PrefsMutex()).save(
        AiProviderSettings(
          templateId: 'deepseek',
          address: AiTemplates.deepSeek.address,
          addedAt: DateTime(2026, 11, 20),
          models: const {AiTask.summary: 'deepseek-flash'},
        ),
        key: AiSecret('sk-test0000aaaa1111bbbb2222'),
      );

  Widget host(
    ProviderContainer c,
    Widget child, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
  }) => UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, brightness),
      locale: locale,
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  Widget menu(ProviderContainer c) => host(
    c,
    Consumer(
      builder: (context, ref, _) => TextButton(
        onPressed: () => showItemActionsSheet(context, ref, _item),
        child: const Text('menu'),
      ),
    ),
  );

  /// The sheet the video player opens, on its summary, its moments
  /// played by [onMoment].
  Widget sheet(void Function(Duration) onMoment) => TranscriptSheet(
    title: _item.title,
    query: '',
    transcripts: [_text],
    onMoment: onMoment,
    summary: summaryTab(summaryClipOfItem(_item), onMoment),
    summaryFirst: true,
  );

  /// Lets the store's files be read and written: they are real files,
  /// which a widget test's clock does not wait for by itself.
  Future<void> settle(WidgetTester tester) async {
    // Frames rather than "settled": the busy state turns until the file is
    // written, which pumpAndSettle would wait on for ever.
    // On a machine busy with other suites the files take longer than the
    // first frames, so it goes on while the spinner turns, up to a bound.
    for (var i = 0; i < 230; i++) {
      if (i >= 30 && find.byType(MTSpinner).evaluate().isEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  /// Until [transport] has sent [n] requests, within a bound: under load
  /// a request may leave after the spinner [settle] waits on has gone.
  Future<void> sentAll(WidgetTester tester, _Replies transport, int n) async {
    for (var i = 0; i < 200 && transport.sent.length < n; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  MTLocalizations l10n(WidgetTester tester) =>
      MTLocalizations.of(tester.element(find.byType(Scaffold).first));

  testWidgets('without a provider or a card: no summary row, no tab', (
    tester,
  ) async {
    final c = container(_Replies([]));
    await tester.pumpWidget(menu(c));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text('menu'));
    expect(find.text(l.transcript), findsOneWidget);
    expect(find.text(l.aiSummary), findsNothing);
    await tap(tester, find.text(l.transcript));
    expect(find.byType(TranscriptSheet), findsOneWidget);
    expect(find.text(l.aiSummary), findsNothing);
  });

  testWidgets('**the summary**: the cost first, then the card in order; a '
      'point plays from its moment, and a made-up address is never shown', (
    tester,
  ) async {
    final transport = _Replies([_chat(_answer())]);
    final c = container(transport);
    await withProvider();
    final played = <Duration>[];
    await tester.pumpWidget(host(c, sheet(played.add)));
    await settle(tester);
    final l = l10n(tester);

    // Two tabs, the summary chosen, and the cost before anything is sent.
    expect(find.widgetWithText(MTPanelTab, l.transcript), findsOneWidget);
    expect(find.text(l.aiSummaryNoneYet), findsOneWidget);
    final costs = {
      l.aiSummaryCostUnder,
      for (var n = 1; n < 20; n++) l.aiSummaryCost(n),
    };
    expect(
      find.byWidgetPredicate((w) => w is Text && costs.contains(w.data)),
      findsOneWidget,
    );
    expect(transport.sent, isEmpty, reason: 'nothing is sent before asked');

    await tap(tester, find.text(l.aiSummarize));
    expect(transport.sent, hasLength(1));
    expect(find.byType(SummaryCard), findsOneWidget);
    expect(find.textContaining('three, two, one rule'), findsOneWidget);
    expect(
      find.textContaining(l.aiSummaryFromCaptions(mtLanguageName('en'))),
      findsOneWidget,
    );

    // One copy button: the address written in the text.
    expect(find.byTooltip(l.aiSummaryCopyAddress), findsOneWidget);
    expect(find.textContaining('Backblaze B2'), findsOneWidget);
    expect(find.textContaining('backblaze.com'), findsNothing);

    final stamps = tester.widgetList<StampButton>(find.byType(StampButton));
    final last = stamps.map((s) => s.at).reduce((a, b) => a > b ? a : b);
    // Said as a button to a screen reader, with the moment it plays from.
    final said = l.aiSummaryJump(mtFormatDuration(stamps.first.at));
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == said,
      ),
      findsWidgets,
    );
    await tap(
      tester,
      find.byWidgetPredicate((w) => w is StampButton && w.at == last).first,
    );
    expect(played, [last]);

    // Saved, and the library knows the clip has one now.
    final saved = await tester.runAsync(
      () => store.read(ArtifactId(ClipCard.kind, _url, 'en')),
    );
    expect(saved?.model, 'deepseek-flash');
    expect(c.read(cardUrlsProvider).valueOrNull, {_url});

    // The transcript is a tap away in the same sheet.
    await tap(tester, find.widgetWithText(MTPanelTab, l.transcript));
    expect(find.textContaining('one point of failure'), findsOneWidget);
  });

  testWidgets('the menu opens the summary of a clip with one, without '
      'playing it', (tester) async {
    final c = container(_Replies([]));
    await tester.runAsync(() => store.write(_card()));
    await tester.pumpWidget(menu(c));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text('menu'));
    // Marked as having one, though no provider is set up on this phone.
    expect(find.text(l.aiSummaryHas), findsOneWidget);
    await tap(tester, find.text(l.aiSummary));
    expect(find.byType(TranscriptSheet), findsOneWidget);
    expect(find.text('Backups, briefly.'), findsOneWidget);
  });

  testWidgets('regenerating a card edited by hand asks first', (tester) async {
    final transport = _Replies([]);
    final c = container(transport);
    await withProvider();
    await tester.runAsync(
      () => store.write(_card(edited: true, summary: 'My own words.')),
    );
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    final l = l10n(tester);
    expect(find.text(l.aiSummaryEditedMark), findsOneWidget);
    await tap(tester, find.text(l.aiSummaryRegenerate));
    expect(find.text(l.aiSummaryReplaceTitle), findsOneWidget);
    await tap(tester, find.text(l.cancel));
    expect(transport.sent, isEmpty);
    expect(find.text('My own words.'), findsOneWidget);
  });

  testWidgets('**the guard**: deleting a summary says it goes from the synced '
      'devices too, and never speaks of a computer on the phone', (
    tester,
  ) async {
    final c = container(_Replies([]));
    await withProvider();
    await tester.runAsync(() => store.write(_card()));
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text(l.delete).last);
    expect(find.text(l.aiSummaryDeleteTitle), findsOneWidget);
    expect(find.textContaining('synced'), findsOneWidget);
    expect(find.textContaining('computer'), findsNothing);
    await tap(tester, find.text(l.cancel));
  });

  testWidgets("a failure says why in the user's words, with a retry", (
    tester,
  ) async {
    final c = container(
      _Replies([
        const AiHttpResponse(
          status: 401,
          contentType: 'application/json',
          body: '{"error": {"message": "bad key", "type": "invalid_api_key"}}',
        ),
      ]),
    );
    await withProvider();
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text(l.aiSummarize));
    expect(find.text(l.aiSummaryFailed), findsOneWidget);
    expect(find.text(l.aiFailKeyRejected), findsOneWidget);
    expect(find.text(l.retry), findsOneWidget);
  });

  testWidgets('**the guard**: a model that refused offers another model', (
    tester,
  ) async {
    final c = container(
      _Replies([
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
      ]),
    );
    await withProvider();
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text(l.aiSummarize));
    expect(find.text(l.aiFailRefused), findsOneWidget);
    expect(find.text(l.aiChooseOtherModel), findsOneWidget);
  });

  testWidgets('the library filters by "has a summary", shown once one has', (
    tester,
  ) async {
    final c = container(_Replies([]));
    c.listen(visibleLibraryProvider, (_, _) {});
    await tester.runAsync(() => c.read(libraryItemsProvider.future));
    await tester.pumpWidget(host(c, const LibraryFilterChips()));
    await settle(tester);
    final l = l10n(tester);
    expect(find.text(l.aiSummaryHas), findsNothing);

    await tester.runAsync(() => store.write(_card()));
    c.invalidate(cardUrlsProvider);
    await settle(tester);
    await tap(tester, find.text(l.aiSummaryHas));
    final shown = c.read(visibleLibraryProvider).valueOrNull;
    expect(shown?.map((i) => i.canonicalUrl), [_url]);
    await tap(tester, find.text(l.aiSummaryHas));
    expect(c.read(visibleLibraryProvider).valueOrNull, hasLength(2));
  });

  testWidgets('**the guard**: the moments of what a clip mentions line up '
      'at the end of the row, whatever the length of the name', (tester) async {
    MentionRow row(String name) => MentionRow(
      onMoment: (_) {},
      mention: CardMention(
        name: name,
        kind: MentionKind.tool,
        evidence: MentionEvidence.spoken,
        at: const Duration(seconds: 30),
      ),
    );
    await tester.pumpWidget(
      host(
        container(_Replies([])),
        SizedBox(
          width: 400,
          child: Column(children: [row('ab'), row('abcdefgh')]),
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

  testWidgets('**the guard**: in Arabic the date beside the model is in the '
      'digits of the moments, not a second numeral system', (tester) async {
    final card = _card();
    final c = container(
      _Replies([]),
      more: [
        clipCardProvider.overrideWith((ref, url) async => card),
        cardUrlsProvider.overrideWith((ref) async => {_url}),
      ],
    );
    await tester.pumpWidget(host(c, sheet((_) {}), locale: const Locale('ar')));
    await tester.pumpAndSettle();
    final source = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.contains('deepseek-flash'));
    expect(source, contains('20'));
    expect(source, isNot(contains(RegExp('[٠-٩]'))));
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the card holds on every device (${locale.languageCode})', (
      tester,
    ) async {
      // From memory rather than the store's files: the matrix settles each
      // frame, and a file read is never finished on a test's clock.
      final card = Artifact(
        id: ArtifactId(ClipCard.kind, _url, locale.languageCode),
        model: 'deepseek-flash',
        createdAt: DateTime(2026, 11, 20),
        data: ClipCard.fromJson(_longCard)!.toJson(),
      );
      final c = container(
        _Replies([]),
        more: [
          clipCardProvider.overrideWith((ref, url) async => card),
          cardUrlsProvider.overrideWith((ref) async => {_url}),
        ],
      );
      await expectNoOverflow(
        tester,
        () => host(c, sheet((_) {}), locale: locale),
      );
      expect(find.byType(SummaryCard), findsOneWidget);
    });
  }

  /// Scrolls the card until [f], at its foot, is built.
  Future<void> reach(WidgetTester tester, Finder f) =>
      tester.scrollUntilVisible(
        f,
        200,
        scrollable: find
            .descendant(
              of: find.byType(SummaryCard),
              matching: find.byType(Scrollable),
            )
            .first,
      );

  /// The system and user parts of the [i]th request sent.
  (String, String) asked(_Replies transport, int i) {
    final body = jsonDecode(transport.sent[i].body!) as Map<String, Object?>;
    final messages = (body['messages']! as List).cast<Map>();
    return (
      messages.first['content'] as String,
      messages.last['content'] as String,
    );
  }

  testWidgets('**the guard**: a clip whose screen this phone read is '
      'summarised from what was shown too', (tester) async {
    final transport = _Replies([_chat(_answer())]);
    final c = container(
      transport,
      more: [
        summaryScreenForProvider.overrideWith(
          (ref, url) async => ScreenText(
            canonicalUrl: url,
            readAt: DateTime(2026, 12, 1),
            lines: const [
              ScreenLine(
                Duration(seconds: 6),
                'restic snapshots --repo b2:lab',
              ),
            ],
          ),
        ),
      ],
    );
    await withProvider();
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    await tap(tester, find.text(l10n(tester).aiSummarize));
    expect(asked(transport, 0).$2, contains('restic snapshots --repo b2:lab'));
  });

  testWidgets('**the guard**: a summary is asked at the chosen length with '
      'the user\'s instructions, says its length, and shows the '
      'instructions it was sent with', (tester) async {
    final transport = _Replies([_chat(_answer())]);
    final c = container(transport);
    await withProvider();
    await prefs.setString(SummaryWishes.lengthKey, 'long');
    await prefs.setString(SummaryWishes.extraKey, 'Focus on the tools.');
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text(l.aiSummarize));

    final (system, user) = asked(transport, 0);
    expect(system, contains('at most 7 sentences'));
    expect(user, contains("The user's own instructions: Focus on the tools."));
    await reach(tester, find.text(l.aiSummaryShowInstructions));
    expect(
      find.text(l.aiSummaryLengthAt(l.aiSummaryLengthLong)),
      findsOneWidget,
    );
    await tap(tester, find.text(l.aiSummaryShowInstructions));
    expect(find.text(l.aiSummaryInstructionsTitle), findsOneWidget);
    final shown = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(shown.data, startsWith(system));
    expect(shown.data, endsWith('Focus on the tools.'));
  });

  testWidgets('another length from the card makes this summary again at '
      'it, and keeps it for the next', (tester) async {
    final transport = _Replies([_chat(_answer()), _chat(_answer())]);
    final c = container(transport);
    await withProvider();
    await tester.pumpWidget(host(c, sheet((_) {})));
    await settle(tester);
    final l = l10n(tester);
    await tap(tester, find.text(l.aiSummarize));
    expect(asked(transport, 0).$1, contains('at most 4 sentences'));
    await reach(
      tester,
      find.text(l.aiSummaryLengthAt(l.aiSummaryLengthMedium)),
    );

    await tap(tester, find.text(l.aiSummaryLengthAt(l.aiSummaryLengthMedium)));
    expect(find.text(l.aiSummaryLengthNote), findsOneWidget);
    await tap(tester, find.text(l.aiSummaryLengthShort));
    await sentAll(tester, transport, 2);
    expect(transport.sent, hasLength(2));
    expect(asked(transport, 1).$1, contains('at most 2 sentences'));
    expect(await prefs.getString(SummaryWishes.lengthKey), 'short');
  });

  testWidgets('the summary page keeps the instructions typed there, and '
      'holds on every device', (tester) async {
    final c = container(_Replies([]));
    await withProvider();
    await tester.pumpWidget(host(c, const SummaryScreen()));
    await settle(tester);
    final l = l10n(tester);
    expect(find.text(l.aiSummaryLengthMedium), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Name every command.');
    await tester.enterText(find.byType(TextField).last, 'RAG, Claude Code');
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);
    expect(
      await prefs.getString(SummaryWishes.extraKey),
      'Name every command.',
    );
    // The names to keep as written, on their own line of the page.
    expect(await prefs.getString(SummaryWishes.termsKey), 'RAG, Claude Code');
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await expectNoOverflow(
        tester,
        () => host(c, const SummaryScreen(), locale: locale),
      );
    }
  });

  group('the settings rows are buttons for a thumb', () {
    testWidgets('**the guard**: a row shows its press over the card, not '
        'hidden beneath its colour', (tester) async {
      final c = container(_Replies([]));
      await withProvider();
      await tester.pumpWidget(host(c, const SummaryScreen()));
      await settle(tester);
      final l = l10n(tester);
      final row = find.ancestor(
        of: find.text(l.aiSummaryLength),
        matching: find.byType(InkWell),
      );
      expect(row, findsOneWidget);
      // The first surface above the row is the card's own: one beneath
      // the card's colour (the page's) would draw the press out of sight.
      final surface = tester.widget<Material>(
        find.ancestor(of: row, matching: find.byType(Material)).first,
      );
      expect(surface.type, MaterialType.transparency);
    });

    testWidgets('a tap anywhere on the row acts, not only on a word', (
      tester,
    ) async {
      final c = container(_Replies([]));
      await withProvider();
      await tester.pumpWidget(host(c, const SummaryScreen()));
      await settle(tester);
      final l = l10n(tester);
      // The hint under the name, far from any word that says "change".
      await tap(tester, find.text(l.aiSummaryLengthMediumHint));
      expect(find.text(l.aiSummaryLengthTitle), findsOneWidget);
    });

    testWidgets('**the guard**: the model sheet opens at the tap, reading '
        'the list inside it, and offers it once it comes', (tester) async {
      final list = Completer<List<AiModel>>();
      final c = container(
        _Replies([]),
        more: [aiModelsProvider.overrideWith((ref) => list.future)],
      );
      await withProvider();
      await tester.pumpWidget(host(c, const SummaryScreen()));
      await settle(tester);
      final l = l10n(tester);
      await tester.tap(find.text(l.translateFactModel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(l.aiModelPickerTitle), findsOneWidget);
      expect(find.text(l.aiModelsReading), findsOneWidget);
      list.complete(const [
        AiModel('deepseek-flash'),
        AiModel('deepseek-reasoner'),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(l.aiModelsReading), findsNothing);
      await tester.tap(find.text('deepseek-reasoner'));
      await settle(tester);
      expect(
        c
            .read(aiProviderStateProvider)
            .valueOrNull
            ?.settings
            ?.models[AiTask.summary],
        'deepseek-reasoner',
      );
    });
  });
}

/// The densest card a model could give: a long paragraph, eight points and
/// long names, each with its moment.
final Map<String, Object?> _longCard = {
  'summary': List.filled(12, 'A long sentence about backups.').join(' '),
  'basis': {'source': Transcript.captions, 'language': 'en'},
  'points': [
    for (var i = 0; i < 8; i++)
      {
        'at': i * 600,
        'text': 'A point that runs over more than one line on a phone $i',
      },
  ],
  'mentions': [
    for (var i = 0; i < 6; i++)
      {
        'name': 'A rather long product name number $i',
        'kind': 'service',
        'evidence': 'spoken',
        'at': i * 300,
        if (i.isEven) 'url': 'https://example.org/$i',
      },
  ],
};
