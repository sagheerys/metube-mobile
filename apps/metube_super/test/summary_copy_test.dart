import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/ai/summary_card.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _url = 'https://www.youtube.com/watch?v=copy1';

Artifact _card({bool edited = false}) => Artifact(
  id: ArtifactId(ClipCard.kind, _url, 'ar'),
  model: 'gemini-2.5-flash',
  createdAt: DateTime(2026, 11, 2),
  edited: edited,
  data: const ClipCard(
    summary: 'جولة في النسخ الاحتياطي المنزلي.',
    basis: CardBasis(source: 'captions', language: 'ar'),
    points: [(at: Duration(seconds: 75), text: 'المهمة الليلية')],
    mentions: [
      CardMention(
        name: 'restic',
        kind: MentionKind.program,
        evidence: MentionEvidence.spoken,
        at: Duration(minutes: 2),
      ),
    ],
  ).toJson(),
);

void main() {
  late String? copied;
  setUp(() => copied = null);

  Widget host(Artifact a, {String locale = 'ar'}) => ProviderScope(
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      locale: Locale(locale),
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: Scaffold(
        body: SummaryCard(
          title: 'النسخ الاحتياطي',
          artifact: a,
          card: ClipCard.fromJson(a.data)!,
          onMoment: (_) {},
          stale: false,
          onRegenerate: () {},
          onEdit: () {},
          onDelete: () {},
        ),
      ),
    ),
  );

  void listen(WidgetTester tester) {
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
  }

  testWidgets('**the guard**: «انسخ» puts the whole summary on the '
      'clipboard, and the line that says a model wrote it at its foot', (
    tester,
  ) async {
    listen(tester);
    await tester.pumpWidget(host(_card()));
    await tester.tap(find.text('انسخ'));
    await tester.pump();
    expect(copied, startsWith('النسخ الاحتياطي\n$_url\n\n'));
    expect(copied, contains('جولة في النسخ الاحتياطي المنزلي.'));
    expect(copied, contains('أهم ما فيه\n1:15  المهمة الليلية'));
    expect(copied, contains('ما ذُكر في المقطع\n- restic ('));
    expect(copied, contains('مولَّد بالذكاء الاصطناعي · gemini-2.5-flash'));
    expect(copied, contains('2026'));
    expect(
      RegExp('[\u200E\u200F\u2066-\u2069]').hasMatch(copied!),
      isFalse,
      reason: 'the marks that steer direction on screen stay on screen',
    );
    expect(find.text('نُسخ الملخص'), findsOneWidget);
  });

  testWidgets('a summary edited by hand is still said to be made by a model, '
      'and edited', (tester) async {
    listen(tester);
    await tester.pumpWidget(host(_card(edited: true), locale: 'en'));
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copied, contains('AI-generated · gemini-2.5-flash'));
    expect(copied, contains('You edited it · Nov 2, 2026'));
  });

  testWidgets('the card with its new link fits every phone and text size', (
    tester,
  ) async {
    await expectNoOverflow(tester, () => host(_card(edited: true)));
  });
}
