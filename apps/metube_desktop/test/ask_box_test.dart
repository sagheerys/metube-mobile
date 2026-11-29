import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/ask_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/reading/ask_answer_view.dart';
import 'package:metube_desktop/features/reading/ask_box.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';

const _clip = 'https://www.youtube.com/watch?v=backup12';

/// The clip's lines, read on the device as Ember's own source would.
final class _Clip implements AskSource {
  @override
  Future<List<AskExcerpt>> search(String query, {int limit = 6}) async => [];

  @override
  Future<List<AskExcerpt>> read(String clip, int fromSec, int toSec) async => [
    const AskExcerpt(
      clip: _clip,
      title: 'Home Lab Hour',
      atSec: 42,
      text: 'Three copies, at least: one of them outside the house.',
    ),
    const AskExcerpt(
      clip: _clip,
      title: 'Home Lab Hour',
      atSec: 860,
      text: 'Once a month I restore a random folder and compare it.',
    ),
  ];

  @override
  AiClipRef refOf(String clip) => AiClipRef(canonicalUrl: clip);
}

/// Hands back the replies it was given, in order.
final class _Script implements AiTransport {
  _Script(this.replies);

  final List<AiHttpResponse> replies;
  var sent = 0;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent++;
    return replies.removeAt(0);
  }
}

AiHttpResponse _step(Map<String, Object?> step) => AiHttpResponse(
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
    'usage': {'prompt_tokens': 2000, 'completion_tokens': 180},
  }),
);

AiHttpResponse _failure(int status) => AiHttpResponse(
  status: status,
  contentType: 'application/json',
  body: jsonEncode({
    'error': {'message': 'no', 'type': 'authentication_error'},
  }),
);

void main() {
  late _Script script;
  final cited = <Duration>[];

  Widget host({AskLimits limits = const AskLimits(), bool kept = false}) {
    final e = AiTemplates.deepSeek.endpoint();
    return ProviderScope(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        askModelProvider.overrideWithValue('deepseek-flash'),
        askClipKeptProvider(_clip).overrideWithValue(kept),
        askEngineMakerProvider.overrideWithValue(
          ({String? clip}) async => AskEngine(
            provider: AiProvider(
              e,
              key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
              transport: script,
            ),
            model: 'deepseek-flash',
            source: _Clip(),
            limits: limits,
          ),
        ),
      ],
      child: MTDesktopApp(
        child: MaterialApp(
          theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AskBox(
                clip: _clip,
                title: 'Home Lab Hour',
                onCite: cited.add,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(TextField), question);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  setUp(cited.clear);

  testWidgets('before a question: the field, and the limits and model it '
      'will be asked under', (tester) async {
    script = _Script([]);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('Ask this clip'), findsWidgets);
    expect(
      find.textContaining('up to 6 steps and 20 thousand'),
      findsOneWidget,
    );
    expect(script.sent, 0);
  });

  testWidgets('**the guard**: the answer shows in place, each citation plays '
      'the clip from its second, and what is uncited says it is the '
      "model's", (tester) async {
    script = _Script([
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'He restores a folder every month.',
            'evidence': [2],
          },
          {'text': 'Most test once a year.', 'evidence': <int>[]},
        ],
      }),
    ]);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await ask(tester, 'How often does he test?');

    expect(find.text('How often does he test?'), findsOneWidget);
    expect(
      find.textContaining('He restores a folder every month.'),
      findsOneWidget,
    );
    expect(
      find.text("from the model's knowledge, not your library"),
      findsOneWidget,
    );
    // The chip sits inside its sentence's run of text, so it ends the
    // sentence instead of falling onto a line of its own.
    final run = tester.widget<RichText>(
      find
          .ancestor(of: find.text('14:20'), matching: find.byType(RichText))
          .last,
    );
    expect(
      run.text.toPlainText(),
      contains('He restores a folder every month.'),
    );
    await tester.tap(find.text('14:20'));
    expect(cited, [const Duration(seconds: 860)]);
    expect(find.textContaining('2180 tokens'), findsOneWidget);
    expect(find.text('Another question about this clip'), findsWidgets);
    expect(find.text('Clear conversation'), findsOneWidget);
  });

  testWidgets('**the guard**: stopped at the step limit, it says so and '
      'offers to search on from what it found', (tester) async {
    script = _Script([
      _step({'action': 'search', 'query': 'month'}),
      _step({
        'action': 'answer',
        'answer': [
          {'text': 'Not found yet.', 'evidence': <int>[]},
        ],
      }),
      _step({
        'action': 'answer',
        'answer': [
          {
            'text': 'Once a month.',
            'evidence': [2],
          },
        ],
      }),
    ]);
    await tester.pumpWidget(host(limits: const AskLimits(steps: 1)));
    await tester.pumpAndSettle();
    await ask(tester, 'How often?');
    expect(
      find.textContaining('stopped at the limit of 1 steps'),
      findsOneWidget,
    );
    await tester.tap(find.textContaining('Search on'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('Once a month.'), findsOneWidget);
    expect(find.textContaining('Not found yet.'), findsNothing);
    expect(script.sent, 3);
  });

  testWidgets('a refused key says so and leads to the provider page, not to '
      'trying again', (tester) async {
    script = _Script([_failure(401)]);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await ask(tester, 'How often?');
    final l = MTLocalizations.of(tester.element(find.byType(AskBox)));
    expect(find.text(l.aiFailKeyRejected), findsOneWidget);
    expect(find.text(l.aiSummaryProviderPage), findsOneWidget);
    expect(find.text(l.aiUnfinishedRetry), findsNothing);
  });

  testWidgets('**the guard**: a private clip with a provider on the '
      'internet says so in place of the field', (tester) async {
    script = _Script([]);
    await tester.pumpWidget(host(kept: true));
    await tester.pumpAndSettle();
    expect(find.byType(AskKeptNotice), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('the box fits every window, text size and language, before '
      'and after an answer', (tester) async {
    // Each window asks once: a search, then the answer the step limit
    // forces, so the stop warning and "search on" are measured too.
    script = _Script([
      for (var i = 0; i < 400; i++) ...[
        _step({'action': 'search', 'query': 'month'}),
        _step({
          'action': 'answer',
          'answer': [
            {
              'text':
                  'He restores a random folder once a month and compares '
                  'it with the original, so a broken copy shows early.',
              'evidence': [1, 2],
            },
            {'text': 'Most people test once a year.', 'evidence': <int>[]},
          ],
        }),
      ],
    ]);
    await expectNoOverflow(
      tester,
      () => host(limits: const AskLimits(steps: 1)),
      then: (tester) => ask(tester, 'How often does he test the backups?'),
    );
    expect(find.byType(AskCiteChip), findsNWidgets(2));
  });
}
