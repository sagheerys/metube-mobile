import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import 'prepare_worker.dart';

/// The style references a linked assistant asked for, newest first, read
/// again every few seconds while the link page shows them: the companion
/// writes them from another process. Reading also drops one past its day,
/// as its clips' frames are.
final styleReferencesProvider =
    FutureProvider.autoDispose<List<StyleReferences>>((ref) async {
      final files = ref.watch(prepareFilesProvider);
      if (files == null) return const [];
      // Cancelled with the page, so no read is left waiting behind it.
      final again = Timer(_every, ref.invalidateSelf);
      ref.onDispose(again.cancel);
      return files.readReferences(DateTime.now().toUtc());
    });

const _every = Duration(seconds: 2);

/// The cards of [r]'s clips that are studied, in its order: null for a
/// clip not studied yet.
Future<List<StyleCard?>> referenceCards(
  PrepareFiles files,
  StyleReferences r,
) async => [for (final clip in r.clips) await files.readStyle(clip)];
