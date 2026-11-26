import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/shell/panel/summary_card.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'support/shell_harness.dart' show FakePlayer;

const _url = 'https://www.youtube.com/watch?v=copy1';

Artifact _card({bool edited = false}) => Artifact(
  id: ArtifactId(ClipCard.kind, _url, 'en'),
  model: 'deepseek-chat',
  createdAt: DateTime(2026, 11, 2),
  edited: edited,
  data: const ClipCard(
    summary: 'A walk through home backups.',
    basis: CardBasis(source: 'captions', language: 'en'),
    points: [(at: Duration(seconds: 75), text: 'The nightly job')],
  ).toJson(),
);

void main() {
  late String? copied;
  setUp(() => copied = null);

  Future<void> pump(WidgetTester tester, Artifact card) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      MTDesktopApp(
        child: MaterialApp(
          theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SummaryCard(
              title: 'Home backups',
              artifact: card,
              card: ClipCard.fromJson(card.data)!,
              player: FakePlayer(),
              stale: false,
              onRegenerate: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('**the guard**: "Copy" puts the whole summary on the '
      'clipboard, and the line that says a model wrote it last', (
    tester,
  ) async {
    await pump(tester, _card());
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copied, startsWith('Home backups\n$_url\n\n'));
    expect(copied, contains('A walk through home backups.'));
    expect(copied, contains('Key points\n1:15  The nightly job'));
    expect(copied, endsWith('From the platform transcript (English)'));
    expect(copied, contains('AI-generated · deepseek-chat · Nov 2, 2026'));
    expect(
      RegExp('[\u200E\u200F\u2066-\u2069]').hasMatch(copied!),
      isFalse,
      reason: 'the marks that steer direction on screen stay on screen',
    );
    expect(find.text('Summary copied'), findsOneWidget);
  });

  testWidgets('a summary edited by hand is still said to be made by a model, '
      'and edited', (tester) async {
    await pump(tester, _card(edited: true));
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copied, contains('AI-generated · deepseek-chat'));
    expect(copied, contains('You edited it · Nov 2, 2026'));
  });
}
