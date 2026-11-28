import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mt_ai/src/link/style_card.dart';
import 'package:mt_ai/src/link/style_measure.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

TranscriptSegment _seg(
  int fromMs,
  int toMs,
  String text, {
  bool timed = false,
}) => TranscriptSegment(
  start: Duration(milliseconds: fromMs),
  end: Duration(milliseconds: toMs),
  text: text,
  words: timed
      ? [
          for (final (i, w) in text.split(' ').indexed)
            TranscriptWord(Duration(milliseconds: fromMs + i * 300), w),
        ]
      : null,
);

Transcript _transcript(List<TranscriptSegment> segments) => Transcript(
  canonicalUrl: 'https://example.com/v',
  language: 'en',
  source: Transcript.captions,
  fetchedAt: DateTime.utc(2026, 11, 27),
  segments: segments,
);

void main() {
  group('colours', () {
    test('**the guard**: the largest colour comes first with its share, '
        'and a shade too rare is left out', () {
      final pixels = [
        for (var i = 0; i < 600; i++) 0x1E1A17,
        for (var i = 0; i < 300; i++) 0xF4EFE6,
        for (var i = 0; i < 80; i++) 0xC98B5B,
        for (var i = 0; i < 20; i++) 0x00FF00,
      ];
      final found = styleColours(pixels);
      expect(found.map((c) => c.percent), [60, 30, 8]);
      expect(found.first.rgb >> 16, closeTo(0x1E, 12));
      expect(found.any((c) => c.rgb == 0x00FF00), isFalse);
    });

    test('two near shades are one colour, not two', () {
      final pixels = [
        for (var i = 0; i < 500; i++) 0xF4EFE6,
        for (var i = 0; i < 500; i++) 0xF0EAE0,
      ];
      expect(styleColours(pixels), hasLength(1));
    });

    test('never more than the card holds, and nothing from nothing', () {
      final many = [for (var i = 0; i < 4000; i++) (i % 8) * 0x202020];
      expect(styleColours(many).length, lessThanOrEqualTo(StyleLimits.colours));
      expect(styleColours(const []), isEmpty);
    });
  });

  group('silence', () {
    Int16List sound(List<(int ms, double level)> parts) {
      final out = <int>[];
      for (final (ms, level) in parts) {
        for (var i = 0; i < ms * 16; i++) {
          out.add((math.sin(i / 3) * level * 32767).round());
        }
      }
      return Int16List.fromList(out);
    }

    test('**the guard**: a pause far under the speech counts, a soft word '
        'does not', () {
      final clip = sound([
        (4000, 0.5),
        (1000, 0.0001),
        (4000, 0.5),
        (1000, 0.1),
      ]);
      expect(silencePercent(clip, 16000), 10);
    });

    test(
      'measured against the clip itself, so a quiet reel reads the same',
      () {
        final loud = sound([(8000, 0.6), (2000, 0.0002)]);
        final soft = sound([(8000, 0.06), (2000, 0.00002)]);
        expect(silencePercent(loud, 16000), silencePercent(soft, 16000));
      },
    );

    test('too short to measure is no number', () {
      expect(silencePercent(Int16List(10), 16000), isNull);
    });
  });

  group('writing on screen', () {
    ScreenLine at(double sec, String text) =>
        ScreenLine(Duration(milliseconds: (sec * 1000).round()), text);

    test('**the guard**: the reader\'s noise and a line caught while it was '
        'still appearing are not counted, and nothing written is lost', () {
      final lines = [
        at(0, 'oooooo'),
        at(0, '516 OOOOO'),
        at(1.5, '•••'),
        at(3, 'Pick from these'),
        at(4.5, 'Pick from these 30'),
        at(6, 'تصاميمك'),
        at(7.5, 'تصاميمك نفس التصاميم'),
        // A name and its repository are two lines, not one.
        at(9, 'Superpowers'),
        at(9, 'obra/superpowers'),
        // The same line again at once is one line; much later, a new one.
        at(12, 'GSD'),
        at(13.5, 'GSD'),
        at(30, 'GSD'),
        // Two letters are a word, not noise.
        at(33, 'AI'),
      ];
      expect(screenLines(lines), 7);
    });

    test('a line\'s start is only dropped near the whole of it', () {
      expect(screenLines([at(0, 'Your'), at(10, 'Your Claude will')]), 2);
    });
  });

  group('speech share', () {
    test('overlapping lines are counted once', () {
      final share = speechPercent([
        _seg(0, 4000, 'a'),
        _seg(3000, 5000, 'b'),
      ], 10000);
      expect(share, 50);
    });

    test('a line past the end stops at the end', () {
      expect(speechPercent([_seg(8000, 20000, 'a')], 10000), 20);
      expect(speechPercent(const [], 10000), isNull);
    });
  });

  group('words', () {
    test('words a second while speaking, and whether each word is timed', () {
      final timed = styleWords(
        _transcript([_seg(0, 2000, 'one two three four', timed: true)]),
      );
      expect(timed!.perSecond, 2.0);
      expect(timed.perWord, isTrue);
      final lines = styleWords(
        _transcript([
          _seg(0, 4000, 'one two three'),
          _seg(5000, 6000, 'four five'),
        ]),
      );
      expect(lines!.perSecond, 1.0);
      expect(lines.perWord, isFalse);
    });

    test('a transcript with no words gives none', () {
      expect(styleWords(_transcript([_seg(0, 1000, '  ')])), isNull);
    });
  });

  group('card', () {
    test('**the guard**: what is written is read back the same', () {
      const card = StyleCard(
        lengthMs: 43000,
        changes: [1600, 3200],
        bursts: [
          [0, 200, 400, 600, 800, 1000],
        ],
        words: StyleWords(perSecond: 2.8, perWord: true),
        screen: StyleScreen(lines: 31),
        colours: [StyleColour(rgb: 0x1E1A17, percent: 34)],
        silencePercent: 3,
        speechPercent: 88,
      );
      final back = StyleCard.fromJson(card.toJson())!;
      expect(back.toJson(), card.toJson());
      // By name, so a field dropped on both sides is still missed.
      expect(back.lengthMs, 43000);
      expect(back.changes, [1600, 3200]);
      expect(back.bursts.single, hasLength(6));
      expect(back.words!.perSecond, 2.8);
      expect(back.words!.perWord, isTrue);
      expect(back.screen!.lines, 31);
      expect(back.silencePercent, 3);
      expect(back.speechPercent, 88);
      expect(back.colours.single.hex, '#1E1A17');
      expect(back.sceneLengths, [1600, 1600, 39800]);
    });

    test('a card Ember did not write is refused, a bad part dropped', () {
      expect(StyleCard.fromJson({'schema': 2, 'lengthMs': 10}), isNull);
      expect(StyleCard.fromJson({'schema': 1, 'lengthMs': -1}), isNull);
      final odd = StyleCard.fromJson({
        'schema': 1,
        'lengthMs': 5000,
        'changes': [100, -5, 'x'],
        'colours': [
          {'rgb': 'red', 'percent': 5},
        ],
        'silence': 140,
      })!;
      expect(odd.changes, [100]);
      expect(odd.colours, isEmpty);
      expect(odd.silencePercent, isNull);
    });
  });
}
