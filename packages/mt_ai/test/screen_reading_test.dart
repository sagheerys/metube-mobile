import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// A line as a reader returns it: words at their left edges, one row.
OcrLine line(List<(String, int)> words, {int y = 100, int h = 30}) =>
    OcrLine([for (final (t, x) in words) OcrWord(t, x, y, t.length * 12, h)]);

ScreenFrame frame(
  int seconds, {
  List<OcrLine> ar = const [],
  List<OcrLine> en = const [],
}) => ScreenFrame(Duration(seconds: seconds), {'ar': ar, 'en': en});

void main() {
  group('the Arabic reader\u2019s word order', () {
    // Measured 2026-11-19: it returns an Arabic line's words left to right
    // as they sit on screen, which reverses the sentence.
    test('is put right to left', () {
      expect(
        arabicLineText(line([('منه', 457), ('تطلب', 581), ('لما', 765)])),
        'لما تطلب منه',
      );
    });

    test('keeps a Latin run inside in its own order', () {
      expect(
        arabicLineText(
          line([('Claude', 300), ('Code', 380), ('مع', 600), ('اشتغل', 700)]),
        ),
        'اشتغل مع Claude Code',
      );
    });
  });

  group('one frame', () {
    test('Arabic from the Arabic reader, code from the English one', () {
      final lines = mergeFrame(
        frame(
          0,
          ar: [
            line([('منه', 457), ('تطلب', 581), ('لما', 765)], y: 500),
            line([('github.c0m/rnankidev', 100)], y: 50),
          ],
          en: [
            line([('github.com/mankidev/antialgorithm', 100)], y: 50),
          ],
        ),
      );
      expect(lines, ['github.com/mankidev/antialgorithm', 'لما تطلب منه']);
    });

    test(
      'the English reader\u2019s noise over an Arabic caption is dropped',
      () {
        final lines = mergeFrame(
          frame(
            0,
            ar: [
              line([('منه', 457), ('تطلب', 581), ('لما', 765)]),
            ],
            en: [
              line([('Qi-a', 460), ('(', 584)]),
            ],
          ),
        );
        expect(lines, ['لما تطلب منه']);
      },
    );

    test('the Arabic reader\u2019s noise over an English page is dropped', () {
      final lines = mergeFrame(
        frame(
          0,
          ar: [
            line([('عبعطعف', 100)]),
          ],
          en: [
            line([('Read', 100), ('our', 160), ('documentation', 200)]),
          ],
        ),
      );
      expect(lines, ['Read our documentation']);
    });

    test('what a pattern or a broken word reads as is not kept', () {
      final lines = mergeFrame(
        frame(
          0,
          en: [
            line([('..lll', 10), ('Ill..', 80)], y: 10),
            line([('J', 10), ('u', 30), ('LY', 50), ('16', 80)], y: 60),
            line([('o', 10)], y: 110),
            line([('JULY', 10), ('16', 80)], y: 160),
          ],
        ),
      );
      expect(lines, ['JULY 16']);
    });
  });

  group('through the clip', () {
    test('a slide held for a while is one line, from when it showed', () {
      final slide = line([
        ('Claude', 10),
        ('Code', 100),
        ('+', 160),
        ('Ollama', 200),
      ]);
      final lines = collectScreenLines([
        frame(0, en: [slide]),
        frame(2, en: [slide]),
        frame(4, en: [slide]),
        frame(
          6,
          en: [
            line([('Next', 10), ('slide', 80)]),
          ],
        ),
      ]);
      expect(lines.map((l) => (l.at.inSeconds, l.text)), [
        (0, 'Claude Code + Ollama'),
        (6, 'Next slide'),
      ]);
    });

    test('a line the reader missed in one frame does not come back twice', () {
      final slide = line([('qwen3.5:27b', 10)]);
      final lines = collectScreenLines([
        frame(0, en: [slide]),
        frame(2),
        frame(4, en: [slide]),
      ]);
      expect(lines, hasLength(1));
    });
  });

  test('a line read short in the next frame is the same line', () {
    final lines = collectScreenLines([
      frame(
        19,
        en: [
          line([('design.md', 10)]),
        ],
      ),
      frame(
        22,
        en: [
          line([('design.m', 10)]),
        ],
      ),
      frame(
        24,
        en: [
          line([('design.', 10)]),
        ],
      ),
      frame(
        25,
        en: [
          line([('plan.md', 10)]),
        ],
      ),
    ]);
    expect(lines.map((l) => l.text), ['design.md', 'plan.md']);
  });

  test('the reader script\u2019s JSON, one picture or many', () {
    final one = jsonEncode({
      'path': r'C:\work\000004500.jpg',
      'read': {
        'en': {
          'words': {'t': 'Hello', 'x': 1, 'y': 2, 'w': 3, 'h': 4},
        },
      },
    });
    final frames = ScreenFrame.parse(one, (path) {
      final name = path.split(RegExp(r'[\\/]')).last.split('.').first;
      return Duration(milliseconds: int.parse(name));
    })!;
    expect(frames.single.at, const Duration(milliseconds: 4500));
    expect(frames.single.read['en']!.single.words.single.text, 'Hello');
    expect(ScreenFrame.parse('not json', (_) => Duration.zero), isNull);
  });

  test('a long clip is looked at less often, never more than 600 times', () {
    expect(
      ScreenSampling.step(const Duration(seconds: 43)),
      ScreenSampling.finest,
    );
    final hour = ScreenSampling.step(const Duration(hours: 1));
    expect(hour, const Duration(seconds: 6));
    expect(const Duration(hours: 1).inMilliseconds / hour.inMilliseconds, 600);
  });
}
