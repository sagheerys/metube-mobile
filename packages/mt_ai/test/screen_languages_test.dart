import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// One line a reader returns, at height [y].
OcrLine line(String text, int y) => OcrLine([
  for (final (i, w) in text.split(' ').indexed)
    OcrWord(w, 10 + i * 80, y, 70, 20),
]);

/// A frame where the English reader saw [english] and the Arabic reader
/// saw [arabic], each on its own line.
ScreenFrame frame(int i, String english, String arabic) =>
    ScreenFrame(Duration(milliseconds: i * 1500), {
      'en': [line(english, 20)],
      'ar': [line(arabic, 80)],
    });

void main() {
  test('a short clip is all sample; a longer one every fourth frame', () {
    expect(screenSampleOf(3), [0, 1, 2]);
    expect(screenSampleOf(ScreenLanguages.wholeUpTo), hasLength(40));
    expect(screenSampleOf(10 + ScreenLanguages.wholeUpTo), [
      for (var i = 0; i < 50; i += 4) i,
    ]);
  });

  test('an English screen with the Arabic reader\'s noise has no Arabic', () {
    // One noisy line in twenty, as measured on English talks (2% to 5%).
    final frames = [
      for (var i = 0; i < 20; i++)
        ScreenFrame(Duration(seconds: i), {
          'en': [line('Step $i of the build', 20)],
          if (i == 7) 'ar': [line('خـلالنلانظعقـحعنلا', 80)],
        }),
    ];
    expect(screenHasArabic(frames), isFalse);
  });

  test('an Arabic reel has Arabic, though it shows code too', () {
    final frames = [
      for (var i = 0; i < 20; i++)
        frame(i, 'const total = order.sum()', 'الخطوة $i في البناء'),
    ];
    expect(screenHasArabic(frames), isTrue);
  });

  test('a screen with nothing written has no Arabic', () {
    expect(screenHasArabic(const []), isFalse);
    expect(screenHasArabic([ScreenFrame(Duration.zero, const {})]), isFalse);
  });

  test('without the Arabic reader, only what the English one saw stays', () {
    final kept = withoutArabicReader([frame(0, 'Next slide', 'كصره')]);
    expect(kept.single.read.keys, ['en']);
    expect(mergeFrame(kept.single), ['Next slide']);
  });
}
