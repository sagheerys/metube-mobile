import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

import '../library/library_providers.dart';
import 'ai_ends.dart';
import 'auto_tags_data.dart';

/// "Tag this clip" on the phone: which clips are being tagged, and why the
/// last one could not be.
final class AutoTagOne {
  const AutoTagOne({this.busy = const {}, this.failure});

  final Set<String> busy;
  final AiFailure? failure;
}

final autoTagOneProvider = NotifierProvider<AutoTagOneWorker, AutoTagOne>(
  AutoTagOneWorker.new,
);

/// **The phone tags one clip at a time, when asked**: the library and every
/// new clip are tagged on the computer, and arrive here by sync.
class AutoTagOneWorker extends Notifier<AutoTagOne> {
  @override
  AutoTagOne build() => const AutoTagOne();

  Future<void> tagOne(LibraryItem item) async {
    final url = item.canonicalUrl;
    if (state.busy.contains(url)) return;
    final tagger = await autoTaggerFor(ref);
    if (tagger == null) return;
    state = AutoTagOne(busy: {...state.busy, url});
    final started = DateTime.now();
    AiFailure? failure;
    try {
      final store = ref.read(autoTagStoreProvider);
      await store.forgetSeen([url]);
      if ((await store.read()).words.isEmpty) {
        // No list yet, the computer never having tagged: one from the
        // library's titles first, as the computer would make it.
        final items = ref.read(libraryItemsProvider).valueOrNull ?? const [];
        await tagger.vocabulary(
          sample: [
            for (final i in items)
              AutoTagClip(
                canonicalUrl: i.canonicalUrl,
                title: i.title,
                folder: i.topFolder,
                tags: i.tags,
              ),
          ],
          userTags: autoTagSeedTags(ref, items),
        );
      }
      await tagger.tag([await autoTagClipOf(ref, item)], allowNew: true);
    } on AiFailure catch (f) {
      if (f.kind != AiFailureKind.cancelled) failure = f;
    } on Object catch (e) {
      // Anything else (a store that cannot be read) is said too: no failure
      // goes unseen.
      failure = AiFailure(AiFailureKind.unknown, message: '$e');
    } finally {
      state = AutoTagOne(busy: {...state.busy}..remove(url), failure: failure);
      autoTagsChanged(ref);
      ref
          .read(aiEndsProvider.notifier)
          .report(
            AiWork.tags,
            canonicalUrl: url,
            title: item.title,
            started: started,
            failure: failure,
            again: () => unawaited(tagOne(item)),
          );
    }
  }
}
