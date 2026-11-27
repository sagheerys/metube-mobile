import 'package:image/image.dart' as img;

/// A sheet of frames, three to a row, each labelled with its moment by
/// [label] (by default `m:ss`): what an assistant is shown of a clip.
img.Image drawSheet(
  List<(int, img.Image)> group, {
  String Function(int ms) label = sheetClock,
}) {
  final first = group.first.$2;
  final wide = first.width >= first.height;
  final tileW = wide
      ? sheetTileSide
      : (sheetTileSide * first.width / first.height).round();
  final tileH = wide
      ? (sheetTileSide * first.height / first.width).round()
      : sheetTileSide;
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
    final text = label(ms);
    // A dark box under the time, so it reads over any picture.
    img.fillRect(
      sheet,
      x1: x,
      y1: y + tileH - 30,
      x2: x + 14 * text.length + 12,
      y2: y + tileH,
      color: img.ColorRgba8(0, 0, 0, 190),
    );
    img.drawString(
      sheet,
      text,
      font: img.arial24,
      x: x + 6,
      y: y + tileH - 28,
      color: img.ColorRgb8(255, 255, 255),
    );
  }
  return sheet;
}

/// A sheet's longer frame side: three across stays under about 1280
/// pixels, where assistants start shrinking a picture.
const sheetTileSide = 426;
const _gap = 4;

/// `m:ss`, or `h:mm:ss` past an hour.
String sheetClock(int ms) {
  final s = ms ~/ 1000;
  String two(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}'
      : '${s ~/ 60}:${two(s % 60)}';
}

/// `m:ss.d`, for frames less than a second apart.
String sheetTenths(int ms) {
  final s = ms ~/ 1000;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}.${ms % 1000 ~/ 100}';
}
