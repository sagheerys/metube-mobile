import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/ask_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/features/palette/palette_ask.dart';
import 'package:metube_desktop/features/reading/ask_answer_view.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

const _pools = 'https://youtu.be/ccccccccccc';

final _library = [
  LibraryItem(
    canonicalUrl: _pools,
    title: 'Pool layouts compared',
    uploader: 'Field Notes',
    onServer: true,
    timestamp: DateTime(2026, 10, 20),
    sizeBytes: 100,
  ),
];

/// The library's text as the engine finds it: one excerpt, at 0:40.
final class _Library implements AskSource {
  @override
  Future<List<AskExcerpt>> search(String query, {int limit = 6}) async => [
    const AskExcerpt(
      clip: _pools,
      title: 'Pool layouts compared',
      atSec: 40,
      text: 'Then we replicate every night to a second box.',
    ),
  ];

  @override
  Future<List<AskExcerpt>> read(String clip, int fromSec, int toSec) async =>
      [];

  @override
  AiClipRef refOf(String clip) => AiClipRef(canonicalUrl: clip);
}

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

AiHttpResponse _answer({String text = 'Every night, to a second box.'}) =>
    AiHttpResponse(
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
                    'text': text,
                    'evidence': [1],
                  },
                ],
              }),
            },
            'finish_reason': 'stop',
          },
        ],
        'usage': {'prompt_tokens': 1800, 'completion_tokens': 90},
      }),
    );

void main() {
  late _Script script;

  ShellHarness harness({String? model, AskLimits limits = const AskLimits()}) {
    final e = AiTemplates.deepSeek.endpoint();
    return ShellHarness(
      library: _library,
      overrides: [
        transcriptIndexProvider.overrideWith((ref) async => TranscriptIndex()),
        askModelProvider.overrideWithValue(model),
        askEngineMakerProvider.overrideWithValue(
          ({String? clip}) async => AskEngine(
            provider: AiProvider(
              e,
              key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
              transport: script,
            ),
            model: 'deepseek-flash',
            source: _Library(),
            limits: limits,
          ),
        ),
      ],
    );
  }

  Future<void> ctrlK(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  Future<ShellHarness> open(WidgetTester tester, {String? model}) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    final h = harness(model: model);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await ctrlK(tester);
    return h;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('**the guard**: the last row asks the library; it says what '
      'is sent first, and Enter asks; the answer lists its sources, each '
      'playing its clip from its second', (tester) async {
    script = _Script([_answer()]);
    final h = await open(tester, model: 'deepseek-flash');
    await tester.enterText(find.byType(TextField).last, 'replicate');
    await tester.pumpAndSettle();
    expect(find.byType(AskLibraryRow), findsOneWidget);

    await tester.tap(find.byType(AskLibraryRow));
    await tester.pumpAndSettle();
    expect(find.byType(PaletteAsk), findsOneWidget);
    expect(find.textContaining('then sends only the matching'), findsOneWidget);
    expect(script.sent, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(script.sent, 1);
    expect(
      find.textContaining('Every night, to a second box.'),
      findsOneWidget,
    );
    expect(find.text('Citations'), findsOneWidget);
    expect(find.byType(AskSources), findsOneWidget);
    // Enter again asks nothing more: the question is answered.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(script.sent, 1);

    await tester.tap(find.text('0:40'));
    await tester.pumpAndSettle();
    expect(find.byType(PaletteAsk), findsNothing);
    expect(h.player.played.single.canonicalUrl, _pools);
    expect(h.player.sought, const Duration(seconds: 40));
  });

  testWidgets('**the guard**: a library question stopped at its limit '
      'searches on from what it found', (tester) async {
    script = _Script([_answer(text: 'Not found yet.'), _answer()]);
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(
      harness(model: 'deepseek-flash', limits: const AskLimits(steps: 1)).app(),
    );
    await tester.pumpAndSettle();
    await ctrlK(tester);
    await tester.enterText(find.byType(TextField).last, '? how often');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(find.textContaining('Not found yet.'), findsOneWidget);
    await tester.tap(find.textContaining('Search on'));
    await settle(tester);
    expect(script.sent, 2);
    expect(
      find.textContaining('Every night, to a second box.'),
      findsOneWidget,
    );
    expect(find.textContaining('Not found yet.'), findsNothing);
  });

  testWidgets('**the guard**: Ctrl+Enter asks the words as they are', (
    tester,
  ) async {
    script = _Script([_answer()]);
    await open(tester, model: 'deepseek-flash');
    await tester.enterText(find.byType(TextField).last, 'how often');
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester);
    expect(script.sent, 1);
    expect(
      find.textContaining('Every night, to a second box.'),
      findsOneWidget,
    );
  });

  testWidgets('without a model to ask, neither the row nor ? asks anything', (
    tester,
  ) async {
    script = _Script([]);
    await open(tester);
    await tester.enterText(find.byType(TextField).last, 'replicate');
    await tester.pumpAndSettle();
    expect(find.byType(AskLibraryRow), findsNothing);
    await tester.enterText(find.byType(TextField).last, '? replicate');
    await tester.pumpAndSettle();
    expect(find.byType(PaletteAsk), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(script.sent, 0);
  });

  testWidgets('the palette, answered, fits every window, text size and '
      'language', (tester) async {
    script = _Script([for (var i = 0; i < 200; i++) _answer()]);
    await expectNoOverflow(
      tester,
      () => harness(model: 'deepseek-flash').app(),
      then: (tester) async {
        await ctrlK(tester);
        await tester.enterText(find.byType(TextField).last, '? replicate');
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await settle(tester);
        expect(find.byType(AskSources), findsOneWidget);
      },
    );
  });

  test('the question is what follows a leading ?', () {
    expect(paletteQuestion('  ? where is it '), 'where is it');
    expect(paletteQuestion('where is it'), isNull);
  });

  test('**the guard**: the Arabic question mark asks too, since an Arabic '
      'keyboard types it on the same key', () {
    expect(paletteQuestion(' ؟ أين '), 'أين');
    expect(asksAbout('> theme'), isFalse);
    expect(askAboutThousands(const AskLimits()), 6);
  });
}
