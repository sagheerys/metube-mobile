import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:mt_ai/mt_ai.dart';

import 'sheet_draw.dart';

/// Composes each burst's frames, taken into [raw] and named by their
/// millisecond, into one picture beside the clip's frames, each frame
/// labelled to the tenth of a second. Returns how many were written.
Future<int> writeBursts(
  Directory raw,
  List<List<int>> bursts,
  PrepareFiles files,
  String clip,
) {
  final from = raw.path, data = files.dataDir.path;
  return Isolate.run(() {
    final out = PrepareFiles(Directory(data));
    var written = 0;
    for (final (i, burst) in bursts.indexed) {
      final frames = <(int, img.Image)>[];
      for (final ms in burst) {
        final file = File(
          '$from${Platform.pathSeparator}${'$ms'.padLeft(9, '0')}.jpg',
        );
        if (!file.existsSync()) continue;
        final picture = img.decodeJpg(file.readAsBytesSync());
        // Shrunk as each is read: six 4K frames held at once take 200 MB.
        if (picture != null) {
          frames.add((ms, img.copyResize(picture, width: sheetTileSide * 2)));
        }
      }
      if (frames.length < burst.length) continue;
      out
          .burstOf(clip, i)
          .writeAsBytesSync(
            img.encodeJpg(drawSheet(frames, label: sheetTenths), quality: 80),
          );
      written++;
    }
    return written;
  });
}

/// Pixels of up to [_frames] of [frames], spread over the clip, each
/// shrunk to [_side] pixels across: enough to tell a clip's main colours,
/// and quick, since every frame is read again from disk.
Future<List<int>> framePixels(List<File> frames) {
  if (frames.isEmpty) return Future.value(const []);
  final count = frames.length < _frames ? frames.length : _frames;
  final picked = [
    for (var i = 0; i < count; i++) frames[i * frames.length ~/ count].path,
  ];
  return Isolate.run(() {
    final out = <int>[];
    for (final path in picked) {
      final file = File(path);
      if (!file.existsSync()) continue;
      final picture = img.decodeJpg(file.readAsBytesSync());
      if (picture == null) continue;
      final small = img.copyResize(picture, width: _side);
      for (final p in small) {
        out.add(p.r.toInt() << 16 | p.g.toInt() << 8 | p.b.toInt());
      }
    }
    return out;
  });
}

const _frames = 12;
const _side = 48;
