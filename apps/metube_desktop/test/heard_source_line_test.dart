import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/speech/speech_empty.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

/// Text a phone heard through a model and synced here: Ember says who
/// heard it and that its times are approximate, as the phone does.
void main() {
  Transcript heard(String source) => Transcript(
    canonicalUrl: 'https://www.instagram.com/reel/sleep000000/',
    language: source == Transcript.translation ? 'ar' : 'en',
    source: source,
    fetchedAt: DateTime(2026, 11, 24, 12),
    segments: const [
      TranscriptSegment(
        start: Duration.zero,
        end: Duration(seconds: 4),
        text: 'Two things I stopped doing.',
      ),
    ],
    model: 'gemini-3.8-flash',
    from: source == Transcript.translation ? 'en' : null,
    approxTiming: true,
  );

  Future<BuildContext> host(WidgetTester tester, Locale locale) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    return context;
  }

  testWidgets('**the guard**: a text heard on the phone says by whom and '
      'that its times are approximate, in both languages', (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final context = await host(tester, locale);
      final l = context.mtl;
      final model = mtLtrRun('Gemini 3.8 Flash');
      final said = speechSourceLine(context, heard(Transcript.speech))!;
      expect(said, contains(l.hearSourceSaid(model, '').split('·').first));
      expect(said, contains(l.transcriptApproxTiming));
      final translated = speechSourceLine(
        context,
        heard(Transcript.translation),
      )!;
      expect(
        translated,
        contains(l.hearSourceTranslated(model, '').split('·').first),
      );
      expect(translated, contains(l.transcriptApproxTiming));
    }
  });

  testWidgets('a text this computer transcribed reads as before', (
    tester,
  ) async {
    final context = await host(tester, const Locale('en'));
    final own = Transcript(
      canonicalUrl: 'https://www.instagram.com/reel/sleep000000/',
      language: 'en',
      source: Transcript.speech,
      fetchedAt: DateTime(2026, 11, 24, 12),
      segments: const [],
      model: 'large-v3-turbo-q5_0',
    );
    final line = speechSourceLine(context, own)!;
    expect(line, isNot(contains(context.mtl.transcriptApproxTiming)));
    expect(line, contains(context.mtl.desktopSpeechModelAccurate));
  });

  testWidgets("**the guard**: a phone's model, heard with measured times, "
      'reads by its name and stays apart from the date in Arabic', (
    tester,
  ) async {
    final context = await host(tester, const Locale('ar'));
    final phone = Transcript(
      canonicalUrl: 'https://www.instagram.com/reel/sleep000000/',
      language: 'en',
      source: Transcript.speech,
      fetchedAt: DateTime(2026, 11, 24, 12),
      segments: const [],
      model: 'base.en-q5_1',
    );
    final line = speechSourceLine(context, phone)!;
    expect(line, contains(mtLtrRun('Base.en Q5_1')));
    expect(line, isNot(contains('base.en-q5_1')));
  });
}
