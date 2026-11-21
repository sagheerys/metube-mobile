import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:mt_ai/mt_ai.dart';

/// What an assistant is shown of a clip: its frames, each at most
/// [_largest] pixels on its long side, and sheets of up to nine of them,
/// each frame labelled with its time.
///
/// Sheets because a picture costs an assistant about as much as its size,
/// and nine small frames in one say more about a clip than one large
/// frame; a single frame is there for reading small text up close.
typedef ComposedFrames = ({List<int> frames, List<List<int>> sheets});

/// Composes the frames in [raw] (each named by its millisecond) into
/// [files]' folder for [clip], away from the window's thread. Which of
/// them are kept is [pickFrames]' choice: a frame the same as the one
/// before it goes, and a long clip keeps its scene changes first.
Future<ComposedFrames> composeFrames({
  required Directory raw,
  required PrepareFiles files,
  required String clip,
}) {
  final rawPath = raw.path, data = files.dataDir.path;
  return Isolate.run(
    () => _compose(rawPath, PrepareFiles(Directory(data)), clip),
  );
}

const _largest = 1280;

/// A sheet's longer frame side: three across stays under about 1280
/// pixels, where assistants start shrinking a picture.
const _tileSide = 426;
const _gap = 4;

ComposedFrames _compose(String rawPath, PrepareFiles files, String clip) {
  final pictures = <int, File>{};
  for (final file in Directory(rawPath).listSync().whereType<File>()) {
    final ms = int.tryParse(file.uri.pathSegments.last.split('.').first);
    if (ms != null) pictures[ms] = file;
  }
  final order = pictures.keys.toList()..sort();
  // A clip with no more frames than are shown keeps every one that differs
  // from the last, read once. A longer one is read twice: up to 270 frames
  // held at once would take gigabytes, so the first pass keeps only the
  // small grey copy [pickFrames] chooses by.
  final whole = order.length <= PrepareLimits.maxFrames;
  final Iterable<int> chosen;
  if (whole) {
    chosen = order;
  } else {
    final samples = <FrameSample>[];
    for (final ms in order) {
      final picture = img.decodeJpg(pictures[ms]!.readAsBytesSync());
      if (picture != null) samples.add((ms: ms, grey: _greyOf(picture)));
    }
    chosen = pickFrames(samples);
  }
  final kept = <(int, img.Image)>[];
  List<int>? lastGrey;
  for (final ms in chosen) {
    final picture = img.decodeJpg(pictures[ms]!.readAsBytesSync());
    if (picture == null) continue;
    if (whole) {
      final grey = _greyOf(picture);
      if (lastGrey != null &&
          frameDifference(grey, lastGrey) < frameSameBelow) {
        continue;
      }
      lastGrey = grey;
    }
    final long = picture.width > picture.height
        ? picture.width
        : picture.height;
    final frame = long <= _largest
        ? picture
        : picture.width >= picture.height
        ? img.copyResize(picture, width: _largest)
        : img.copyResize(picture, height: _largest);
    files.frameOf(clip, ms).writeAsBytesSync(img.encodeJpg(frame, quality: 82));
    kept.add((ms, frame));
  }
  final sheets = <List<int>>[];
  for (var i = 0; i < kept.length; i += PrepareLimits.perSheet) {
    final group = kept.skip(i).take(PrepareLimits.perSheet).toList();
    files
        .sheetOf(clip, sheets.length)
        .writeAsBytesSync(img.encodeJpg(_sheet(group), quality: 80));
    sheets.add([for (final (ms, _) in group) ms]);
    if (sheets.length == PrepareLimits.maxSheets) break;
  }
  final shown = {for (final s in sheets) ...s};
  return (
    frames: [
      for (final (ms, _) in kept)
        if (shown.contains(ms)) ms,
    ],
    sheets: sheets,
  );
}

List<int> _greyOf(img.Image picture) {
  final small = img.grayscale(
    img.copyResize(picture, width: frameGreySide, height: frameGreySide),
  );
  return [
    for (var y = 0; y < frameGreySide; y++)
      for (var x = 0; x < frameGreySide; x++) small.getPixel(x, y).r.toInt(),
  ];
}

img.Image _sheet(List<(int, img.Image)> group) {
  final first = group.first.$2;
  final wide = first.width >= first.height;
  final tileW = wide
      ? _tileSide
      : (_tileSide * first.width / first.height).round();
  final tileH = wide
      ? (_tileSide * first.height / first.width).round()
      : _tileSide;
  final columns = group.length < 3 ? group.length : 3;
  final rows = (group.length / 3).ceil();
  final sheet = img.Image(
    width: columns * tileW + (columns + 1) * _gap,
    height: rows * tileH + (rows + 1) * _gap,
  );
  img.fill(sheet, color: img.ColorRgb8(23, 21, 19));
  for (final (i, (ms, frame)) in group.indexed) {
    final x = _gap + (i % 3) * (tileW + _gap);
    final y = _gap + (i ~/ 3) * (tileH + _gap);
    img.compositeImage(
      sheet,
      img.copyResize(frame, width: tileW, height: tileH),
      dstX: x,
      dstY: y,
    );
    final label = _clock(ms);
    // A dark box under the time, so it reads over any picture.
    img.fillRect(
      sheet,
      x1: x,
      y1: y + tileH - 30,
      x2: x + 14 * label.length + 12,
      y2: y + tileH,
      color: img.ColorRgba8(0, 0, 0, 190),
    );
    img.drawString(
      sheet,
      label,
      font: img.arial24,
      x: x + 6,
      y: y + tileH - 28,
      color: img.ColorRgb8(255, 255, 255),
    );
  }
  return sheet;
}

/// `m:ss`, or `h:mm:ss` past an hour.
String _clock(int ms) {
  final s = ms ~/ 1000;
  String two(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}'
      : '${s ~/ 60}:${two(s % 60)}';
}
