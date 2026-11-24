import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

void main() {
  const url = 'https://www.instagram.com/reel/DfxtAGGk8NF/';
  final segments = [
    TranscriptSegment(
      start: Duration.zero,
      end: const Duration(seconds: 3),
      text: 'في سكيل أسطورية',
    ),
  ];

  group('speech transcripts', () {
    test('keep the model that wrote them through the file', () {
      final spoken = Transcript(
        canonicalUrl: url,
        language: 'ar',
        source: Transcript.speech,
        fetchedAt: DateTime.utc(2026, 11, 18),
        segments: segments,
        model: 'large-v3-turbo-q5_0',
      );
      final back = Transcript.fromJson(spoken.toJson())!;
      expect(back.isSpeech, isTrue);
      expect(back.model, 'large-v3-turbo-q5_0');
      expect(back.segments.single.text, 'في سكيل أسطورية');
    });

    test('times a model was asked for say so through the file, and only '
        'then', () {
      final heard = Transcript(
        canonicalUrl: url,
        language: 'ar',
        source: Transcript.speech,
        fetchedAt: DateTime.utc(2026, 11, 24),
        segments: segments,
        model: 'gemini-3.8-flash',
        approxTiming: true,
      );
      expect(Transcript.fromJson(heard.toJson())!.approxTiming, isTrue);
      final measured = Transcript(
        canonicalUrl: url,
        language: 'ar',
        source: Transcript.speech,
        fetchedAt: DateTime.utc(2026, 11, 24),
        segments: segments,
      );
      expect(measured.toJson().containsKey('approx'), isFalse);
      expect(Transcript.fromJson(measured.toJson())!.approxTiming, isFalse);
    });

    test('subtitles write no model key, so the file is as before', () {
      final captions = Transcript(
        canonicalUrl: url,
        language: 'en',
        source: Transcript.captions,
        fetchedAt: DateTime.utc(2026, 11, 18),
        segments: segments,
      );
      expect(captions.toJson().containsKey('model'), isFalse);
      final back = Transcript.fromJson(captions.toJson())!;
      expect(back.model, isNull);
      expect(back.isSpeech, isFalse);
    });

    test('a model that is not text reads as none rather than failing', () {
      final raw = Transcript(
        canonicalUrl: url,
        language: 'ar',
        source: Transcript.speech,
        fetchedAt: DateTime.utc(2026, 11, 18),
        segments: segments,
      ).toJson()..['model'] = 7;
      final back = Transcript.fromJson(raw)!;
      expect(back.model, isNull);
      expect(back.segments, hasLength(1));
    });
  });
}
