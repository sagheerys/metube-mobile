import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:mt_ai/mt_ai.dart';

/// A zoomed part, as written: the moment it shows and the size of the
/// clip's frame it was cut from.
typedef LookZoom = ({int ms, int width, int height});

/// Cuts [region] out of the one frame in [raw] (named by its millisecond)
/// at the clip's own resolution, and writes it to [out], shrunk only past
/// [LookLimits.zoomLargest] on its long side: that is where an assistant
/// shrinks it anyway. Null when there is no frame to cut from.
Future<LookZoom?> writeLookZoom(Directory raw, File out, LookRegion region) =>
    _zoom(raw.path, out.path, region.index);

// Started from a function of its own so the isolate is sent its arguments
// alone; an enum crosses as its index.
Future<LookZoom?> _zoom(String raw, String out, int regionIndex) =>
    Isolate.run(() {
      final region = LookRegion.values[regionIndex];
      final files = Directory(raw).listSync().whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final f in files) {
        final ms = int.tryParse(f.uri.pathSegments.last.split('.').first);
        if (ms == null) continue;
        final frame = img.decodeJpg(f.readAsBytesSync());
        if (frame == null) continue;
        final part = img.copyCrop(
          frame,
          x: (frame.width * region.x).round(),
          y: (frame.height * region.y).round(),
          width: (frame.width * region.across).round(),
          height: (frame.height * region.down).round(),
        );
        const largest = LookLimits.zoomLargest;
        final shown = part.width >= part.height
            ? (part.width > largest
                  ? img.copyResize(
                      part,
                      width: largest,
                      interpolation: img.Interpolation.average,
                    )
                  : part)
            : (part.height > largest
                  ? img.copyResize(
                      part,
                      height: largest,
                      interpolation: img.Interpolation.average,
                    )
                  : part);
        File(out)
          ..parent.createSync(recursive: true)
          // Sharper than a sheet's: small writing is what it is for.
          ..writeAsBytesSync(img.encodeJpg(shown, quality: 90));
        return (ms: ms, width: frame.width, height: frame.height);
      }
      return null;
    });
