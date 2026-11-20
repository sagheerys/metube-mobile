import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

const _a = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
const _b = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';

Transcript _t(String url, String source, DateTime at, {String lang = 'ar'}) =>
    Transcript(
      canonicalUrl: url,
      language: lang,
      source: source,
      fetchedAt: at,
      segments: const [
        TranscriptSegment(
          start: Duration.zero,
          end: Duration(seconds: 2),
          text: 'x',
        ),
      ],
    );

void main() {
  late Directory dir;
  late AiMade made;
  late TranscriptStore transcripts;
  final early = DateTime.utc(2026, 11, 1);
  final late_ = DateTime.utc(2026, 11, 10);
  final cut = DateTime.utc(2026, 11, 5);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('mt_ai_made_');
    final artifacts = ArtifactStore(Directory('${dir.path}/ai'));
    transcripts = TranscriptStore(Directory('${dir.path}/transcripts'));
    final screen = ScreenTextStore(Directory('${dir.path}/screen'));
    made = AiMade(
      artifacts: artifacts,
      transcripts: transcripts,
      screen: screen,
    );
    for (final (url, at) in [(_a, early), (_b, late_)]) {
      await artifacts.write(
        Artifact(
          id: ArtifactId('card', url, 'ar'),
          model: 'm',
          createdAt: at,
          data: const {'summary': 's'},
        ),
      );
    }
    await transcripts.write(_t(_a, Transcript.captions, early, lang: 'en'));
    await transcripts.write(_t(_a, Transcript.speech, early));
    await transcripts.write(_t(_b, Transcript.speech, late_));
    await transcripts.write(_t(_b, Transcript.translation, early, lang: 'fr'));
    await screen.write(ScreenText(canonicalUrl: _a, readAt: early, lines: []));
    await screen.write(ScreenText(canonicalUrl: _b, readAt: late_, lines: []));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('counts what a model made, and nothing else', () async {
    final c = await made.count();
    expect(c.summaries, 2);
    expect(c.transcriptions, 2);
    expect(c.translations, 1);
    expect(c.screenTexts, 2);
    expect(c.total, 7);
  });

  test("**the guard**: erasing leaves the platform's subtitles", () async {
    final gone = await made.erase();
    expect(gone.total, 7);
    expect((await made.count()).total, 0);
    final left = await transcripts.readAll().toList();
    expect(left.single.source, Transcript.captions);
  });

  test('an erase from another device keeps what was made after it', () async {
    final gone = await made.erase(before: cut);
    expect(gone.summaries, 1);
    expect(gone.transcriptions, 1);
    expect(gone.translations, 1);
    expect(gone.screenTexts, 1);
    final c = await made.count();
    expect(c.summaries, 1);
    expect(c.transcriptions, 1);
    expect(c.screenTexts, 1);
  });
}
