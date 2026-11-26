import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/ai/summary_card.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// **Guard: a summary an assistant saved on the computer says so** when it
/// reaches the phone, at its head and its foot, and names no text when the
/// clip had none there.
void main() {
  const url = 'https://videos.example/watch/backups';

  Artifact card({String? assistant, String source = 'captions'}) => Artifact(
    id: ArtifactId(ClipCard.kind, url, 'en'),
    model: assistant ?? 'deepseek-chat',
    createdAt: DateTime(2026, 11, 21),
    assistant: assistant,
    data: ClipCard(
      summary: 'A walk through home backups.',
      basis: CardBasis(source: source, language: 'en'),
    ).toJson(),
  );

  Widget host(Artifact a, {String locale = 'en'}) => ProviderScope(
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      locale: Locale(locale),
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: Scaffold(
        body: SummaryCard(
          title: 'Backups',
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

  testWidgets('the mark and the foot name the assistant', (tester) async {
    await tester.pumpWidget(host(card(assistant: 'Claude Desktop')));
    expect(find.text('From the assistant'), findsOneWidget);
    expect(
      find.textContaining('Saved by your assistant · \u2068Claude Desktop'),
      findsOneWidget,
    );
    expect(find.textContaining('From the platform transcript'), findsOneWidget);
    expect(find.textContaining('AI-generated'), findsNothing);
    // It was not asked with a length or instructions of the user's.
    expect(find.textContaining('Length:'), findsNothing);
    expect(find.text('Show the instructions'), findsNothing);
  });

  testWidgets('one the provider made carries no mark', (tester) async {
    await tester.pumpWidget(host(card()));
    expect(find.text('From the assistant'), findsNothing);
    expect(find.textContaining('AI-generated'), findsOneWidget);
  });

  testWidgets('a clip with no text names none under it', (tester) async {
    await tester.pumpWidget(
      host(card(assistant: 'Claude Desktop', source: CardBasis.fromAssistant)),
    );
    expect(find.textContaining('(English)'), findsNothing);
  });

  testWidgets('fits every device and text size, in both languages', (
    tester,
  ) async {
    for (final locale in ['en', 'ar']) {
      await expectNoOverflow(
        tester,
        () => host(card(assistant: 'Claude Desktop'), locale: locale),
      );
    }
  });
}
