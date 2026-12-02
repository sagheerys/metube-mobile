import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/transcripts/transcript_heading.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

Transcript _in(String language) => Transcript(
  canonicalUrl: 'https://videos.example/watch/demo-07',
  language: language,
  source: Transcript.captions,
  fetchedAt: DateTime(2026, 12, 2),
  segments: const [
    TranscriptSegment(
      start: Duration.zero,
      end: Duration(seconds: 2),
      text: 'Hello',
    ),
  ],
);

/// The transcript's languages above its lines.
void main() {
  testWidgets('**the guard**: a clip with six languages shows every name '
      'whole on a narrow phone, beside the translate button, rather than '
      '"En…"', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final all = [
      for (final l in ['ar', 'en', 'fr', 'de', 'es', 'pt']) _in(l),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        locale: const Locale('en'),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Scaffold(
          body: TranscriptHeading(
            title: 'Mechanical Keyboards, Explained',
            transcripts: all,
            shown: all[1],
            query: '',
            matchCount: 0,
            searching: false,
            field: TextEditingController(),
            onSearchToggle: () {},
            onQueryChanged: () {},
            onStep: (_) {},
            onShow: (_) {},
            languageAction: TextButton(
              onPressed: () {},
              child: const Text('Translate'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final t in all) {
      final name = find.text(mtLanguageName(t.language));
      expect(name, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(name);
      expect(paragraph.didExceedMaxLines, isFalse, reason: t.language);
    }
    expect(tester.takeException(), isNull);
  });
}
