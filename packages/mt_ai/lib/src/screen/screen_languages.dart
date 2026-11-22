import 'screen_reading.dart';

/// Which readers a clip's screen is read with.
///
/// The Arabic reader costs about twice the English one (measured
/// 2026-11-22 on 4K frames: 0.35 s against 0.15 s a picture), and on a
/// screen with no Arabic it only adds noise: it reads Latin text and
/// pictures as Arabic letters with no meaning, which the merge cannot
/// always tell from words. So a clip is first read with both readers on a
/// sample ([screenSampleOf]); the rest gets the Arabic reader only when
/// the sample showed Arabic ([screenHasArabic]).
abstract final class ScreenLanguages {
  /// A clip with no more frames than this is read with both readers
  /// throughout: it is quick, and a sample of it would be too small.
  static const wholeUpTo = 40;

  /// Every this many frames goes into the sample of a longer clip, so the
  /// sample spans the whole clip.
  static const sampleEvery = 4;

  /// The share of Arabic lines that marks a clip as having Arabic on its
  /// screen. Measured 2026-11-22 on clips read with both readers: Arabic
  /// reels 43% and 65%; English talks and tutorials 2.2% to 5.1%, all of it
  /// noise, on two computers.
  static const arabicFrom = 0.15;
}

/// The indexes of [count] frames read with both readers first.
List<int> screenSampleOf(int count) => count <= ScreenLanguages.wholeUpTo
    ? [for (var i = 0; i < count; i++) i]
    : [for (var i = 0; i < count; i += ScreenLanguages.sampleEvery) i];

/// Whether [frames], read with both readers, show Arabic on screen.
bool screenHasArabic(List<ScreenFrame> frames) {
  var lines = 0, arabic = 0;
  for (final frame in frames) {
    for (final text in mergeFrame(frame)) {
      lines++;
      if (isArabicLine(text)) arabic++;
    }
  }
  return lines > 0 && arabic / lines >= ScreenLanguages.arabicFrom;
}

/// [frames] as if read without the Arabic reader.
List<ScreenFrame> withoutArabicReader(List<ScreenFrame> frames) => [
  for (final f in frames) ScreenFrame(f.at, {...f.read}..remove('ar')),
];
