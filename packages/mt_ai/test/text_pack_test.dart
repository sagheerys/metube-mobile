import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

TranscriptSegment seg(int fromS, int toS, String text) => TranscriptSegment(
  start: Duration(seconds: fromS),
  end: Duration(seconds: toS),
  text: text,
);

/// A talk of [minutes], one line every five seconds, a pause every minute.
List<TranscriptSegment> talk(int minutes, {String word = 'bread'}) => [
  for (var s = 0; s < minutes * 60; s += 5)
    seg(s, s + (s % 60 == 55 ? 2 : 5), 'We knead the $word dough again $s.'),
];

void main() {
  test('lines become paragraphs, one stamp each', () {
    final pack = TextPack.of([
      seg(0, 3, 'First we feed'),
      seg(3, 6, 'the starter.'),
      seg(10, 12, 'Then we mix.'),
    ]);
    expect(pack.paragraphs, hasLength(2));
    expect(
      pack.whole.text,
      '[0:00] First we feed the starter.\n[0:10] Then we mix.',
    );
  });

  test('a looping line and sound tags are left out', () {
    final pack = TextPack.of([
      seg(0, 2, '[Music]'),
      seg(2, 4, 'Thank you.'),
      seg(4, 6, 'Thank you.'),
      seg(6, 8, 'Thank you.'),
      seg(8, 9, '♪ ♪'),
      seg(9, 11, 'Bye.'),
    ]);
    // The gap before the last line is a pause, so a paragraph of its own.
    expect(pack.whole.text, '[0:02] Thank you.\n[0:09] Bye.');
  });

  test('stamps past an hour', () {
    expect(
      packStamp(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
    expect(packStamp(const Duration(minutes: 9, seconds: 5)), '9:05');
  });

  test('a short text is one chunk', () {
    final pack = TextPack.of(talk(2));
    expect(pack.chunks(4000), hasLength(1));
  });

  group('a long clip in chunks', () {
    final pack = TextPack.of(talk(40));

    test('nothing is lost and nothing repeats', () {
      final chunks = pack.chunks(1500);
      expect(chunks.length, greaterThan(1));
      final again = chunks.expand((c) => c.paragraphs).map((p) => p.text);
      expect(again.join(' '), pack.paragraphs.map((p) => p.text).join(' '));
      for (final c in chunks) {
        expect(c.tokens, lessThanOrEqualTo(1500));
        expect(estimateTokens(c.text), lessThanOrEqualTo(1500 + 20));
      }
      for (var i = 1; i < chunks.length; i++) {
        expect(chunks[i].from, greaterThanOrEqualTo(chunks[i - 1].to));
      }
    });

    test('a chunk starts at a chapter when one is near', () {
      final starts = [for (var m = 0; m < 40; m += 6) Duration(minutes: m)];
      final chunks = pack.chunks(4000, chapterStarts: starts);
      final beginnings = chunks.skip(1).map((c) => c.from).toList();
      expect(beginnings.where(starts.contains), isNotEmpty);
    });

    test('a paragraph longer than a chunk is cut between words', () {
      final one = TextPack.of([
        seg(0, 600, List.filled(800, 'word').join(' ')),
      ]);
      final chunks = one.chunks(200);
      expect(chunks.length, greaterThan(3));
      expect(
        chunks.expand((c) => c.paragraphs).map((p) => p.text).join(' '),
        one.paragraphs.single.text,
      );
      expect(chunks.last.to, const Duration(seconds: 600));
    });
  });

  group('the estimate errs high', () {
    test('above what three tokenisers counted on the old card', () {
      // English: 11,581 characters took at most 3,110 tokens.
      final english = List.filled(1000, 'the bread is in.').join(' ');
      expect(estimateTokens(english), greaterThan(english.length / 3.7));
      // Arabic: 9,979 characters took at most 3,150 tokens.
      final arabic = List.filled(
        1000,
        String.fromCharCodes([
          0x0627,
          0x0644,
          0x062E,
          0x0628,
          0x0632,
          0x20,
          0x062C,
          0x0627,
          0x0647,
          0x0632,
          0x2E,
        ]),
      ).join(' ');
      expect(estimateTokens(arabic), greaterThan(arabic.length / 3.2));
    });

    test('wide scripts count a token a character', () {
      expect(estimateTokens(String.fromCharCodes([0x4F60, 0x597D])), 2);
    });
  });

  group('a local program that read less than it was sent', () {
    AiProvider local(int counted) => AiProvider(
      AiEndpoint.parse(
        'http://localhost:11434',
        protocol: AiProtocol.openAiCompatible,
        local: true,
      ),
      transport: _Answer(counted),
    );

    test('is caught by the count it reports', () async {
      try {
        await local(4096).complete(
          const AiRequest(model: 'm', user: 'x', estimatedInputTokens: 9000),
        );
        fail('expected a failure');
      } on AiFailure catch (f) {
        expect(f.kind, AiFailureKind.localInputCut);
        expect(f.kind.retries, 1);
      }
    });

    test('an estimate somewhat high is not taken for a cut', () async {
      final r = await local(3100).complete(
        const AiRequest(model: 'm', user: 'x', estimatedInputTokens: 3400),
      );
      expect(r.text, 'ok');
    });
  });
}

final class _Answer implements AiTransport {
  _Answer(this.input);
  final int input;

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async => AiHttpResponse(
    status: 200,
    contentType: 'application/json',
    body:
        '{"model":"m","choices":[{"message":{"content":"ok"},'
        '"finish_reason":"stop"}],"usage":{"prompt_tokens":$input,'
        '"completion_tokens":1}}',
  );
}
