import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// Which frames an assistant is shown of a prepared clip.
void main() {
  /// A frame of one grey [level], with a faint [pattern] so two frames of a
  /// scene differ a little, as a presenter moving does.
  FrameSample frame(int i, int level, {int pattern = 0}) => (
    ms: i * 3000,
    grey: [
      for (var p = 0; p < frameGreySide * frameGreySide; p++)
        (level + (p.isEven ? pattern : 0)).clamp(0, 255),
    ],
  );

  /// One long scene that keeps moving a little: every frame differs from
  /// the one before by 5, under a cut.
  List<FrameSample> moving(int count) => [
    for (var i = 0; i < count; i++) frame(i, 40, pattern: i.isEven ? 0 : 10),
  ];

  test('**the guard**: a clip with no more than 90 different frames keeps '
      'them all, as before; only repeats go', () {
    final samples = [for (var i = 0; i < 60; i++) frame(i, 40 + (i ~/ 2) * 4)];
    final kept = pickFrames(samples);
    // Each level twice in a row: the second of each pair is a repeat.
    expect(kept, [for (var i = 0; i < 60; i += 2) i * 3000]);
  });

  test('**the guard**: a long clip keeps a scene too short for frames '
      'spread evenly', () {
    final samples = moving(270);
    // A page shown for two frames where neither an even spread of ninety
    // (every third) nor filling the widest stretches would look.
    samples[103] = frame(103, 230);
    samples[104] = frame(104, 230, pattern: 4);
    final kept = pickFrames(samples);
    expect(kept, hasLength(PrepareLimits.maxFrames));
    expect(kept, contains(103 * 3000));
    final even = [for (var i = 0; i < 270; i += 3) i * 3000];
    expect(even, isNot(contains(103 * 3000)));
  });

  test('a long clip with no cut is still seen from start to end', () {
    final kept = pickFrames(moving(270));
    expect(kept, hasLength(PrepareLimits.maxFrames));
    expect(kept.first, 0);
    final gaps = [for (var i = 1; i < kept.length; i++) kept[i] - kept[i - 1]];
    // Ninety from 270 is every third; the widest stretch is filled first,
    // so none may be more than twice that.
    expect(gaps.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(6 * 3000));
    expect(kept.last, greaterThanOrEqualTo(260 * 3000));
  });

  test(
    'a clip of cuts only keeps the strongest, and the rest still spread',
    () {
      final samples = [
        for (var i = 0; i < 270; i++)
          frame(i, i.isEven ? 20 : 20 + 40 + i % 150),
      ];
      final kept = pickFrames(samples);
      expect(kept, hasLength(PrepareLimits.maxFrames));
      expect(kept, orderedEquals([...kept]..sort()));
      expect(kept.first, 0);
      expect(kept.last, greaterThan(200 * 3000));
    },
  );

  test('nothing in, nothing out', () {
    expect(pickFrames(const []), isEmpty);
  });
}
