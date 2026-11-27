import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mt_ai/src/link/style_card.dart';
import 'package:mt_ai/src/link/style_changes.dart';
import 'package:test/test.dart';

/// Two real reels' fingerprints at ten a second, as the video engine
/// printed them, and the changes counted on them by eye.
Map<String, ({List<StyleFingerprint> prints, List<int> byEye})> _reels() {
  final raw = gzip.decode(
    File('test/style_data/style_prints.json.gz').readAsBytesSync(),
  );
  final all = jsonDecode(utf8.decode(raw)) as Map<String, Object?>;
  return {
    for (final MapEntry(:key, :value) in all.entries)
      key: (
        prints: [
          for (final row in (value! as Map)['prints'] as List)
            (ms: row[0] as int, grey: _hex(row[1] as String)),
        ],
        byEye: [for (final ms in (value as Map)['byEye'] as List) ms as int],
      ),
  };
}

Uint8List _hex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2)
    int.parse(s.substring(i, i + 2), radix: 16),
]);

/// A flat picture of one shade, with a bright square at [x], [y].
Uint8List _picture(int shade, {int x = -1, int y = -1}) {
  final g = Uint8List(256)..fillRange(0, 256, shade);
  if (x >= 0) {
    for (var dy = 0; dy < 4; dy++) {
      for (var dx = 0; dx < 4; dx++) {
        g[(y + dy) * 16 + x + dx] = 250;
      }
    }
  }
  return g;
}

List<StyleFingerprint> _clip(int seconds, Uint8List Function(int ms) at) => [
  for (var ms = 0; ms < seconds * 1000; ms += 40) (ms: ms, grey: at(ms)),
];

int _near(List<int> found, List<int> byEye) =>
    byEye.where((eye) => found.any((f) => (f - eye).abs() <= _within)).length;

int _extra(List<int> found, List<int> byEye) =>
    found.where((f) => !byEye.any((eye) => (f - eye).abs() <= _within)).length;

const _within = 450;

void main() {
  final reels = _reels();

  test('**the guard**: on a motion-graphics reel counted by eye, eleven '
      'of its twelve changes of scene within half a second, as measured', () {
    final reel = reels['rakan']!;
    final found = [for (final c in styleChanges(reel.prints)) c.ms];
    expect(_near(found, reel.byEye), greaterThanOrEqualTo(11));
    expect(_extra(found, reel.byEye), lessThanOrEqualTo(2));
  });

  test('**the guard**: on a split-screen reel, eleven of its twelve '
      'changes, and nothing that was not there', () {
    final reel = reels['ig43']!;
    final found = [for (final c in styleChanges(reel.prints)) c.ms];
    expect(_near(found, reel.byEye), greaterThanOrEqualTo(11));
    expect(_extra(found, reel.byEye), 0);
  });

  test('a still clip has no change, and a hand moving in it makes none', () {
    final still = _clip(10, (_) => _picture(120));
    expect(styleChanges(still), isEmpty);
    final waving = _clip(10, (ms) => _picture(120, x: ms ~/ 400 % 3, y: 6));
    expect(styleChanges(waving), isEmpty);
  });

  test('a cut from one scene to another is one change, where it happens', () {
    final cut = _clip(
      8,
      (ms) =>
          ms < 4000 ? _picture(40, x: 2, y: 2) : _picture(200, x: 10, y: 10),
    );
    final found = styleChanges(cut);
    expect(found, hasLength(1));
    expect((found.single.ms - 4000).abs(), lessThanOrEqualTo(_within));
  });

  test('a wipe, which jumps away and back, is one change, not two', () {
    final wipe = _clip(8, (ms) {
      if (ms >= 3800 && ms < 4200) return _picture(250);
      return ms < 4000 ? _picture(40, x: 2, y: 2) : _picture(200, x: 10, y: 10);
    });
    expect(styleChanges(wipe), hasLength(1));
  });

  test('a clip too short to compare has none', () {
    expect(styleChanges(_clip(0, (_) => _picture(0))), isEmpty);
    expect(styleChanges([(ms: 0, grey: _picture(9))]), isEmpty);
  });

  group('bursts', () {
    test('the first second first, then the clearest changes in order of '
        'time, each over one second', () {
      final changes = [
        (ms: 9000, strength: 0.9),
        (ms: 3000, strength: 0.2),
        (ms: 5000, strength: 0.8),
        for (var i = 0; i < 6; i++) (ms: 20000 + i * 2000, strength: 0.5),
      ];
      final bursts = styleBursts(changes, 60000);
      expect(bursts, hasLength(StyleLimits.bursts));
      expect(bursts.first, [0, 200, 400, 600, 800, 1000]);
      expect(bursts[1], [4500, 4700, 4900, 5100, 5300, 5500]);
      expect(bursts[2], [8500, 8700, 8900, 9100, 9300, 9500]);
      expect(
        [for (final b in bursts) b.first],
        orderedEquals(
          [
            ...[for (final b in bursts) b.first],
          ]..sort(),
        ),
      );
      expect(bursts.expand((b) => b).contains(2500), isFalse);
    });

    test('a clip shorter than a second keeps its burst inside it', () {
      final bursts = styleBursts(const [], 600);
      expect(bursts.single.every((ms) => ms >= 0 && ms < 600), isTrue);
    });

    test('a change in the first second makes no second burst there', () {
      expect(styleBursts([(ms: 400, strength: 1)], 9000), hasLength(1));
    });
  });
}
