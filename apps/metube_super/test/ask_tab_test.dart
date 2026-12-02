import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/ask_answer_view.dart';
import 'package:metube_super/features/ai/ask_data.dart';
import 'package:metube_super/features/ai/ask_library_line.dart';
import 'package:metube_super/features/ai/ask_library_screen.dart';
import 'package:metube_super/features/ai/ask_pane.dart';
import 'package:metube_super/features/ai/ask_state.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/questions_screen.dart';
import 'package:metube_super/features/ai/summary_tab.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/library/library_screen.dart';
import 'package:metube_super/features/screen/screen_data.dart'
    show screenStoreProvider;
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/transcript_openers.dart';
import 'package:metube_super/features/transcripts/transcript_sheet.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show MTPanelTab, MTVideoPanel;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _url = 'https://www.youtube.com/watch?v=backups0000';

const _item = LibraryItem(
  canonicalUrl: _url,
  title: 'Home Lab Hour, episode 12',
  uploader: 'Lab Hour',
  onServer: true,
  serverFilename: 'Talks/episode12.mp4',
  duration: Duration(minutes: 3),
);

/// An invented episode, long enough to be read as two excerpts: the
/// second starts at two minutes.
final _text = Transcript(
  canonicalUrl: _url,
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 11, 29),
  segments: [
    for (final (s, line) in [
      (0, 'One disk means one point of failure.'),
      (30, 'The rule is three copies, on two media.'),
      (60, 'One of them outside the house.'),
      (90, 'We copy every night.'),
      (120, 'Once a month I restore a random folder and compare it.'),
      (150, 'A backup never restored is not a backup.'),
    ])
      TranscriptSegment(
        start: Duration(seconds: s),
        end: Duration(seconds: s + 20),
        text: line,
      ),
  ],
);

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

AiHttpResponse _answer() => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'id': 'chat-1',
    'object': 'chat.completion',
    'model': 'deepseek-flash',
    'choices': [
      {
        'index': 0,
        'message': {
          'role': 'assistant',
          'content': jsonEncode({
            'action': 'answer',
            'query': null,
            'clip': null,
            'from_sec': null,
            'to_sec': null,
            'answer': [
              {
                'text': 'He restores a random folder once a month.',
                'evidence': [2],
              },
              {'text': 'Most test once a year.', 'evidence': <int>[]},
            ],
          }),
        },
        'finish_reason': 'stop',
      },
    ],
    'usage': {'prompt_tokens': 1500, 'completion_tokens': 120},
  }),
);

/// One step of the model's, as DeepSeek sends it: every field there,
/// the unused ones null.
AiHttpResponse _step(Map<String, Object?> step) => AiHttpResponse(
  status: 200,
  contentType: 'application/json',
  body: jsonEncode({
    'id': 'chat-2',
    'object': 'chat.completion',
    'model': 'deepseek-flash',
    'choices': [
      {
        'index': 0,
        'message': {
          'role': 'assistant',
          'content': jsonEncode({
            'action': null,
            'query': null,
            'clip': null,
            'from_sec': null,
            'to_sec': null,
            'answer': null,
            ...step,
          }),
        },
        'finish_reason': 'stop',
      },
    ],
    'usage': {'prompt_tokens': 1200, 'completion_tokens': 60},
  }),
);

void main() {
  late Directory dir;
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('super_ask');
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
        libraryItemsProvider.overrideWith((ref) async => const [_item]),
        aiTransportProvider.overrideWithValue((_) => transport),
        aiArtifactStoreProvider.overrideWithValue(
          ArtifactStore(Directory('${dir.path}${Platform.pathSeparator}r')),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// A provider set up before questions existed: a summary model, none
  /// for questions. Questions use it until one is chosen.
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

  Widget host(ProviderContainer c, Widget child) => UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  Widget sheet(void Function(Duration) onMoment) => TranscriptSheet(
    title: _item.title,
    query: '',
    transcripts: [_text],
    onMoment: onMoment,
    summary: summaryTab(summaryClipOfItem(_item), onMoment),
    ask: askTab(_url, _item.title, onMoment),
  );

  /// Lets the provider's settings and the engine's awaits finish: a
  /// widget test's clock does not wait for them by itself.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('**the guard**: "Ask" is the third tab, and its answer plays '
      'the clip from the second it cites, with a provider set up before '
      'questions existed', (tester) async {
    await withProvider();
    final transport = _Replies([_answer()]);
    final played = <Duration>[];
    await tester.pumpWidget(host(container(transport), sheet(played.add)));
    await settle(tester);
    final tabs = tester.widgetList<MTPanelTab>(find.byType(MTPanelTab));
    expect(tabs.map((t) => t.label), ['Transcript', 'Summary', 'Ask']);

    await tester.tap(find.text('Ask'));
    await settle(tester);
    expect(find.textContaining('up to 6 steps'), findsOneWidget);
    expect(transport.sent, isEmpty);

    await tester.enterText(find.byType(TextField), 'How often does he test?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(transport.sent, hasLength(1));
    expect(
      find.textContaining('He restores a random folder once a month.'),
      findsOneWidget,
    );
    expect(
      find.text("from the model's knowledge, not your library"),
      findsOneWidget,
    );
    // The chip sits inside its sentence's run of text.
    final run = tester.widget<RichText>(
      find
          .ancestor(of: find.text('2:00'), matching: find.byType(RichText))
          .last,
    );
    expect(
      run.text.toPlainText(),
      contains('He restores a random folder once a month.'),
    );
    await tester.tap(find.text('2:00'));
    expect(played, [const Duration(minutes: 2)]);
  });

  testWidgets('**the guard**: a question about a clip whose screen this '
      'phone read is asked with what was shown too', (tester) async {
    await withProvider();
    final screens = ScreenTextStore(
      Directory('${dir.path}${Platform.pathSeparator}screen'),
    );
    await tester.runAsync(
      () => screens.write(
        ScreenText(
          canonicalUrl: _url,
          readAt: DateTime(2026, 12, 1),
          lines: const [
            ScreenLine(Duration(seconds: 6), 'restic snapshots --repo b2:lab'),
          ],
        ),
      ),
    );
    final transport = _Replies([_answer()]);
    await tester.pumpWidget(
      host(
        container(
          transport,
          more: [screenStoreProvider.overrideWithValue(screens)],
        ),
        sheet((_) {}),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Ask'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Which command lists them?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(transport.sent, hasLength(1));
    expect(transport.sent.single.body, contains('restic snapshots'));
  });

  testWidgets('**the guard**: the sheet the library opens has the "Ask" '
      'tab', (tester) async {
    await withProvider();
    final c = container(_Replies([]));
    // The index is read as the sheet opens, so it is loaded first.
    await tester.runAsync(() => c.read(transcriptIndexProvider.future));
    await tester.pumpWidget(
      host(
        c,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showTranscriptSheet(context, _item, ''),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MTPanelTab, 'Ask'), findsOneWidget);
  });

  testWidgets('with questions turned off, the sheet has no "Ask" tab', (
    tester,
  ) async {
    await withProvider();
    await prefs.setBool('ai_ask_on', false);
    await tester.pumpWidget(host(container(_Replies([])), sheet((_) {})));
    await settle(tester);
    expect(find.byType(MTPanelTab), findsNWidgets(2));
    expect(find.text('Ask'), findsNothing);
  });

  testWidgets('without a provider, the sheet is the transcript alone', (
    tester,
  ) async {
    await tester.pumpWidget(host(container(_Replies([])), sheet((_) {})));
    await settle(tester);
    expect(find.byType(MTPanelTab), findsNothing);
    expect(find.byType(AskPane), findsNothing);
  });

  testWidgets('**the guard**: a limit chosen on the questions page is kept '
      'on this phone', (tester) async {
    await withProvider();
    await tester.pumpWidget(
      host(container(_Replies([])), const QuestionsScreen()),
    );
    await settle(tester);
    expect(find.text('6 steps'), findsOneWidget);
    await tester.tap(find.text('6 steps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 steps').last);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => prefs.getInt('ai_ask_steps')), 10);
    expect(find.text('10 steps'), findsOneWidget);
  });

  testWidgets('**the guard**: the questions page speaks of the phone, not '
      'of the computer: no reading room, no Ctrl+K', (tester) async {
    await withProvider();
    await tester.pumpWidget(
      host(container(_Replies([])), const QuestionsScreen()),
    );
    await settle(tester);
    final l = MTLocalizations.of(tester.element(find.byType(QuestionsScreen)));
    expect(find.text(l.askSwitchHintPhone), findsOneWidget);
    expect(find.textContaining(l.askNoteLocalPhone), findsWidgets);
    expect(find.textContaining('Ctrl+K'), findsNothing);
    expect(find.textContaining('computer'), findsNothing);
  });

  testWidgets('**the guard**: the library search ends with "Ask your '
      'library", and its page says what is sent before asking, then lists '
      "the answer's sources", (tester) async {
    await withProvider();
    final transport = _Replies([_answer()]);
    final c = container(transport);
    c.read(libraryViewProvider.notifier).setQuery('restore');
    await tester.pumpWidget(
      host(c, const CustomScrollView(slivers: [AskLibrarySliver()])),
    );
    await settle(tester);
    expect(find.text('Ask your library about this'), findsOneWidget);

    await tester.tap(find.text('Ask your library about this'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(AskLibraryScreen), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('To'), findsOneWidget);
    expect(transport.sent, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Ask'));
    await settle(tester);
    expect(transport.sent, hasLength(1));
    expect(
      find.textContaining('He restores a random folder once a month.'),
      findsOneWidget,
    );
    expect(find.byType(AskSources), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Ask'), findsNothing);
  });

  testWidgets('**the guard**: a search on the library screen ends with the '
      'line', (tester) async {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(
          const SuperSettings(activeUrl: 'http://nas.local:8081'),
        ),
        historyProvider.overrideWith(
          (ref) async => HistoryResponse(
            done: [
              HistoryItem(
                id: '1',
                canonicalUrl: _url,
                title: _item.title,
                filename: 'episode12.mp4',
                status: ItemStatus.completed,
                timestamp: DateTime(2026, 11, 29),
              ),
            ],
          ),
        ),
        askOfferedProvider.overrideWithValue(true),
      ],
    );
    addTearDown(c.dispose);
    c.read(libraryViewProvider.notifier).setQuery('backups');
    await tester.pumpWidget(host(c, const LibraryScreen()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AskLibrarySliver), findsOneWidget);
    expect(find.text('Ask your library about this'), findsOneWidget);
  });

  testWidgets('**the guard**: the question page opens over the whole app, '
      'not inside the library frame under its "Add link" button', (
    tester,
  ) async {
    await withProvider();
    final c = container(_Replies([]));
    c.read(libraryViewProvider.notifier).setQuery('restore');
    // The library's frame: its own navigator, with a floating button.
    await tester.pumpWidget(
      host(
        c,
        Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {},
            label: const Text('Add link'),
          ),
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) =>
                  const CustomScrollView(slivers: [AskLibrarySliver()]),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Add link'), findsOneWidget);
    await tester.tap(find.text('Ask your library about this'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(AskLibraryScreen), findsOneWidget);
    expect(find.text('Add link'), findsNothing);
  });

  testWidgets('**the guard**: a library question stopped at its limit '
      'searches on from what it found', (tester) async {
    await withProvider();
    await prefs.setInt('ai_ask_steps', 3);
    final transport = _Replies([
      _step({'action': 'search', 'query': 'restore'}),
      _step({'action': 'search', 'query': 'month'}),
      _step({
        'action': 'answer',
        'answer': [
          {'text': 'Not found yet.', 'evidence': <int>[]},
        ],
      }),
      _answer(),
    ]);
    final c = container(transport);
    await tester.pumpWidget(
      host(c, const AskLibraryScreen(question: 'How often to restore?')),
    );
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Ask'));
    await settle(tester);
    expect(find.textContaining('Not found yet.'), findsOneWidget);
    await tester.tap(find.textContaining('Search on'));
    await settle(tester);
    expect(transport.sent, hasLength(4));
    expect(
      find.textContaining('He restores a random folder once a month.'),
      findsOneWidget,
    );
    expect(find.textContaining('Not found yet.'), findsNothing);
  });

  for (final offered in [true, false]) {
    testWidgets('**the guard**: beside the audio player on a tablet, "Ask" '
        'is a tab ${offered ? 'once offered' : 'only when offered'}', (
      tester,
    ) async {
      final c = container(
        _Replies([]),
        more: [askOfferedProvider.overrideWithValue(offered)],
      );
      MTVideoPanel? panel;
      await tester.pumpWidget(
        host(
          c,
          Builder(
            builder: (context) {
              panel = askPanel(c, context, toPlaylistItem(_item), (_) {});
              return const SizedBox();
            },
          ),
        ),
      );
      expect(panel?.label, offered ? 'Ask' : null);
    });
  }

  testWidgets('with no words searched, there is no line to ask', (
    tester,
  ) async {
    await withProvider();
    final c = container(_Replies([]));
    await tester.pumpWidget(
      host(c, const CustomScrollView(slivers: [AskLibrarySliver()])),
    );
    await settle(tester);
    expect(find.text('Ask your library about this'), findsNothing);
  });

  testWidgets('**the guard**: a private clip with a provider on the '
      'internet says so in place of the field', (tester) async {
    await withProvider();
    final c = container(
      _Replies([]),
      more: [askClipKeptProvider(_url).overrideWithValue(true)],
    );
    await tester.pumpWidget(
      host(c, AskPane(clip: _url, title: _item.title, onCite: (_) {})),
    );
    await settle(tester);
    expect(find.byType(AskKeptNotice), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('the library question page, answered, fits every phone and '
      'text size', (tester) async {
    await withProvider();
    final transport = _Replies([_answer()]);
    final c = container(transport);
    final keep = c.listen(askConversationProvider(null), (_, _) {});
    addTearDown(keep.close);
    await c.read(askConversationProvider(null).notifier).ask('restore');
    await expectNoOverflow(
      tester,
      () => host(c, const AskLibraryScreen(question: 'How often to restore?')),
    );
  });

  testWidgets('the "Ask" tab, answered, fits every phone and text size', (
    tester,
  ) async {
    await withProvider();
    final transport = _Replies([for (var i = 0; i < 200; i++) _answer()]);
    final c = container(transport);
    // One answer, asked once and kept by the conversation while the
    // matrix rebuilds the pane around it.
    final keep = c.listen(askConversationProvider(_url), (_, _) {});
    addTearDown(keep.close);
    await tester.pumpWidget(
      host(c, AskPane(clip: _url, title: _item.title, onCite: (_) {})),
    );
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'How often does he test?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.byType(AskCiteChip), findsOneWidget);
    await expectNoOverflow(
      tester,
      () => host(c, AskPane(clip: _url, title: _item.title, onCite: (_) {})),
    );
  });

  testWidgets('the questions page fits every phone and text size', (
    tester,
  ) async {
    await withProvider();
    final c = container(_Replies([]));
    await expectNoOverflow(tester, () => host(c, const QuestionsScreen()));
  });
}
