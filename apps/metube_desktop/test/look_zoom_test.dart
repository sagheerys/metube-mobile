import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:metube_desktop/data/link/look_zoom.dart';
import 'package:mt_ai/mt_ai.dart';

import 'support/temp_dir.dart';

/// A zoomed part is cut from the frame the engine took, at the clip's own
/// resolution: the point is to read what a sheet's small frames blur.
void main() {
  late Directory dir, raw;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_zoom_');
    raw = Directory('${dir.path}/raw')..createSync();
  });
  tearDown(() => removeTempDir(dir));

  /// A frame dark everywhere but its bottom right quarter, which is cream.
  void frame(int width, int height, {int ms = 30000}) {
    final picture = img.Image(width: width, height: height);
    img.fill(picture, color: img.ColorRgb8(20, 20, 20));
    img.fillRect(
      picture,
      x1: width ~/ 2,
      y1: height ~/ 2,
      x2: width - 1,
      y2: height - 1,
      color: img.ColorRgb8(240, 230, 210),
    );
    File('${raw.path}/${'$ms'.padLeft(9, '0')}.jpg')
        .writeAsBytesSync(img.encodeJpg(picture, quality: 95));
  }

  Future<(LookZoom, img.Image)> cut(LookRegion region) async {
    final out = File('${dir.path}/zoom.jpg');
    final zoom = (await writeLookZoom(raw, out, region))!;
    return (zoom, img.decodeJpg(out.readAsBytesSync())!);
  }

  test('**the guard**: the part named is the part cut, at full '
      'resolution', () async {
    frame(1920, 1080);
    final (zoom, part) = await cut(LookRegion.bottomRight);
    expect((zoom.ms, zoom.width, zoom.height), (30000, 1920, 1080));
    expect((part.width, part.height), (960, 540));
    // All of it the cream quarter, none of the dark around it.
    for (final (x, y) in [(5, 5), (480, 270), (950, 530)]) {
      expect(part.getPixel(x, y).r, greaterThan(200), reason: '($x, $y)');
    }
    final (_, top) = await cut(LookRegion.topLeft);
    expect(top.getPixel(480, 270).r, lessThan(60));
  });

  test('a 4K quarter is shrunk only to what an assistant keeps', () async {
    frame(3840, 2160);
    final (zoom, part) = await cut(LookRegion.topRight);
    expect((zoom.width, zoom.height), (3840, 2160));
    expect((part.width, part.height), (LookLimits.zoomLargest, 882));
    final (_, half) = await cut(LookRegion.left);
    expect(half.height, LookLimits.zoomLargest);
  });

  test('a reel stands upright: its top half keeps its width', () async {
    frame(1080, 1920);
    final (_, part) = await cut(LookRegion.top);
    expect((part.width, part.height), (1080, 960));
  });

  test('no frame, no part', () async {
    expect(
      await writeLookZoom(raw, File('${dir.path}/zoom.jpg'), LookRegion.whole),
      isNull,
    );
  });
}
