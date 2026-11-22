import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:mt_ai/mt_ai.dart';

import '../../platform/cores.dart';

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
///
/// The work is spread over the computer's cores: each frame costs close to
/// a second to read, shrink and write, and a long clip has up to 270 of
/// them. [onProgress] hears the share done, from 0 to 100, as it goes, so
/// an assistant waiting on it does not take a long clip for a stuck one.
Future<ComposedFrames> composeFrames({
  required Directory raw,
  required PrepareFiles files,
  required String clip,
  void Function(int percent)? onProgress,
}) async {
  final paths = <int, String>{};
  for (final file in raw.listSync().whereType<File>()) {
    final ms = int.tryParse(file.uri.pathSegments.last.split('.').first);
    if (ms != null) paths[ms] = file.path;
  }
  final order = paths.keys.toList()..sort();
  final data = files.dataDir.path;
  // A clip with no more frames than are shown keeps every one that differs
  // from the last, read once. A longer one is read twice: up to 270 frames
  // held at once would take gigabytes, so the first pass keeps only the
  // small grey copy [pickFrames] chooses by.
  final whole = order.length <= PrepareLimits.maxFrames;
  final firstShare = whole ? 0 : 40;
  void report(int from, int share, int done, int of) =>
      onProgress?.call(from + share * done ~/ (of == 0 ? 1 : of));

  final List<int> chosen;
  if (whole) {
    chosen = order;
  } else {
    final samples = await _pool(
      order,
      (chunk) => _greysOf(chunk, paths),
      (done) => report(0, firstShare, done, order.length),
    );
    chosen = pickFrames(samples);
  }

  final written = await _pool(
    chosen,
    (chunk) => _writeFrames(chunk, paths, data, clip),
    (done) => report(firstShare, 90 - firstShare, done, chosen.length),
  );
  final kept = <int>[];
  List<int>? lastGrey;
  for (final (ms, grey) in written) {
    // Only a short clip's frames are compared here: a long clip's were
    // when they were picked.
    if (whole &&
        lastGrey != null &&
        frameDifference(grey, lastGrey) < frameSameBelow) {
      File(files.frameOf(clip, ms).path).deleteSync();
      continue;
    }
    lastGrey = grey;
    kept.add(ms);
  }

  final groups = [
    for (var i = 0; i < kept.length; i += PrepareLimits.perSheet)
      kept.skip(i).take(PrepareLimits.perSheet).toList(),
  ].take(PrepareLimits.maxSheets).toList();
  await _pool(
    [for (var i = 0; i < groups.length; i++) i],
    (chunk) => _writeSheets(chunk, groups, data, clip),
    (done) => report(90, 10, done, groups.length),
  );
  final shown = {for (final g in groups) ...g};
  return (
    frames: [
      for (final ms in kept)
        if (shown.contains(ms)) ms,
    ],
    sheets: groups,
  );
}

const _largest = 1280;

/// A sheet's longer frame side: three across stays under about 1280
/// pixels, where assistants start shrinking a picture.
const _tileSide = 426;
const _gap = 4;

/// Runs [work] over [items] in small chunks, [workerCores] at a time, and
/// tells [done] how many items are finished after each chunk.
Future<List<R>> _pool<R>(
  List<int> items,
  Future<List<R>> Function(List<int> chunk) work,
  void Function(int done) done,
) async {
  const size = 4;
  final chunks = [
    for (var i = 0; i < items.length; i += size)
      items.sublist(i, i + size > items.length ? items.length : i + size),
  ];
  final results = List<List<R>>.filled(chunks.length, const []);
  var next = 0, finished = 0;
  Future<void> lane() async {
    while (next < chunks.length) {
      final i = next++;
      results[i] = await work(chunks[i]);
      finished += chunks[i].length;
      done(finished);
    }
  }

  await Future.wait([for (var w = 0; w < workerCores; w++) lane()]);
  return [for (final r in results) ...r];
}

// Each isolate is started from a function of its own, so what it is sent
// is its arguments alone: a closure started inside [composeFrames] would
// carry that scope's progress callback along, which cannot cross.
Future<List<FrameSample>> _greysOf(List<int> chunk, Map<int, String> paths) =>
    Isolate.run(
      () => [
        for (final ms in chunk)
          if (_read(paths[ms]!) case final picture?)
            (ms: ms, grey: _greyOf(picture)),
      ],
    );

Future<List<(int, List<int>)>> _writeFrames(
  List<int> chunk,
  Map<int, String> paths,
  String data,
  String clip,
) => Isolate.run(
  () => [for (final ms in chunk) ?_writeFrame(paths[ms]!, data, clip, ms)],
);

Future<List<int>> _writeSheets(
  List<int> chunk,
  List<List<int>> groups,
  String data,
  String clip,
) => Isolate.run(() {
  for (final i in chunk) {
    _writeSheet(groups[i], data, clip, i);
  }
  return const <int>[];
});

img.Image? _read(String path) => img.decodeJpg(File(path).readAsBytesSync());

/// One sheet of the frames in [raw] (each named by its millisecond), for a
/// closer look at a stretch, written to [sheet]; returns the moments on it.
Future<List<int>> writeLookSheet(Directory raw, File sheet) =>
    _lookSheet(raw.path, sheet.path);

Future<List<int>> _lookSheet(String raw, String sheet) => Isolate.run(() {
  final files = Directory(raw).listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final frames = <(int, img.Image)>[];
  for (final f in files) {
    final ms = int.tryParse(f.uri.pathSegments.last.split('.').first);
    if (ms == null) continue;
    // Shrunk as each is read: nine 4K frames held at once take 300 MB.
    if (_read(f.path) case final picture?) {
      frames.add((ms, img.copyResize(picture, width: _tileSide * 2)));
    }
    if (frames.length == LookLimits.maxFrames) break;
  }
  if (frames.isEmpty) return const <int>[];
  File(sheet)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(img.encodeJpg(_sheet(frames), quality: 80));
  return [for (final (ms, _) in frames) ms];
});

/// Writes the frame at [path] at most [_largest] pixels on its long side,
/// and returns its grey copy; null when it cannot be read.
(int, List<int>)? _writeFrame(String path, String data, String clip, int ms) {
  final picture = _read(path);
  if (picture == null) return null;
  final long = picture.width > picture.height ? picture.width : picture.height;
  final frame = long <= _largest
      ? picture
      : picture.width >= picture.height
      ? img.copyResize(picture, width: _largest)
      : img.copyResize(picture, height: _largest);
  PrepareFiles(Directory(data))
      .frameOf(clip, ms)
      .writeAsBytesSync(img.encodeJpg(frame, quality: 82));
  return (ms, _greyOf(picture));
}

/// Writes sheet [index] from the frames of [group], already written.
void _writeSheet(List<int> group, String data, String clip, int index) {
  final files = PrepareFiles(Directory(data));
  final frames = [
    for (final ms in group)
      if (_read(files.frameOf(clip, ms).path) case final f?) (ms, f),
  ];
  if (frames.isEmpty) return;
  files
      .sheetOf(clip, index)
      .writeAsBytesSync(img.encodeJpg(_sheet(frames), quality: 80));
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
