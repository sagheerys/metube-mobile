import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/ai/card_data.dart';
import 'package:metube_super/features/ai/summary_card.dart';
import 'package:metube_super/features/ai/summary_rows.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// A card the computer made with the clip's screen text, as the phone
/// shows it: the phone reads no screens, so it only says so.
void main() {
  const url = 'https://videos.example/watch/tells';

  final said = Transcript(
    canonicalUrl: url,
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

  Artifact card(CardBasis basis, {String? print}) => Artifact(
    id: ArtifactId(ClipCard.kind, url, 'en'),
    model: 'deepseek-flash',
    createdAt: DateTime(2026, 11, 23),
    textPrint: print,
    data: ClipCard(
      summary: 'A list of tells that a page was made in a hurry.',
      basis: basis,
      mentions: const [
        CardMention(
          name: 'Lucide',
          kind: MentionKind.tool,
          evidence: MentionEvidence.screen,
          at: Duration(seconds: 6),
        ),
      ],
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

  const both = CardBasis(
    source: Transcript.speech,
    language: 'en',
    screen: true,
  );

  testWidgets('**the guard**: the foot says the screen text went with it, '
      'and a name only shown is marked', (tester) async {
    await tester.pumpWidget(host(card(both)));
    expect(
      find.textContaining(
        'From a machine transcription (English) and the screen text',
      ),
      findsOneWidget,
    );
    expect(find.byType(ShownMark), findsOneWidget);
    expect(find.text('On screen'), findsOneWidget);
  });

  testWidgets('a card from the screen alone says only that', (tester) async {
    await tester.pumpWidget(
      host(
        card(const CardBasis(source: CardBasis.fromScreen, language: 'und')),
      ),
    );
    expect(find.textContaining('From the screen text'), findsOneWidget);
    expect(find.textContaining('machine transcription'), findsNothing);
  });

  test('**the guard**: a card made with the screen is not called stale on '
      'the phone, which cannot read the screen to check it', () {
    final a = card(both, print: 'made-on-the-computer');
    expect(cardIsStale(a, ClipCard.fromJson(a.data)!, said), isFalse);
    // One made from speech alone is still checked against it.
    const alone = CardBasis(source: Transcript.speech, language: 'en');
    final b = card(alone, print: 'another-text');
    expect(cardIsStale(b, ClipCard.fromJson(b.data)!, said), isTrue);
  });

  testWidgets('fits every device and text size, in both languages', (
    tester,
  ) async {
    for (final locale in ['en', 'ar']) {
      await expectNoOverflow(tester, () => host(card(both), locale: locale));
    }
  });
}
