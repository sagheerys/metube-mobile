import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_media/library.dart';

import '../library_data.dart';
import 'auto_tag_runner.dart';

/// Watched by the shell: each clip that arrives while the app is open is
/// tagged once the library was, and at start-up the clips that came while
/// it was closed, and those tagged from a title that now have text.
final autoTagNewClipsProvider = Provider<void>((ref) {
  Set<String>? known;
  ref.listen<AsyncValue<List<LibraryItem>>>(libraryItemsProvider, (_, next) {
    final items = next.valueOrNull;
    if (items == null) return;
    final before = known;
    known = {for (final i in items) i.canonicalUrl};
    unawaited(() async {
      if (before != null) {
        await ref.read(autoTagWorkProvider.notifier).tagNew([
          for (final i in items)
            if (!before.contains(i.canonicalUrl)) i,
        ]);
        return;
      }
      await ref.read(autoTagWorkProvider.notifier).tagNew(items);
    }());
  }, fireImmediately: true);
});
