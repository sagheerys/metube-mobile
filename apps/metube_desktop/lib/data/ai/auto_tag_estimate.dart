import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

import 'auto_tags_data.dart';

/// What tagging [items] is expected to take, and how many private clips
/// stay out of it, for the dialog before a run starts: the whole library,
/// or a folder or list tagged again. Null when no tagger can be made.
///
/// Counted as if every clip had a full piece of text: reading each clip's
/// card and transcript first took longer than the dialog can wait on a
/// library of a thousand clips, and an estimate a little high is the
/// honest side to err on.
Future<({AutoTagEstimate estimate, int private})?> estimateAutoTags(
  Ref ref,
  List<LibraryItem> items, {
  bool again = false,
}) async {
  final tagger = await autoTaggerFor(ref);
  if (tagger == null) return null;
  final provider = tagger.provider;
  final open = <AutoTagClip>[];
  var private = 0;
  final piece = 'x' * autoTagTextChars;
  for (final i in items) {
    final c = autoTagTitleOf(i, text: piece);
    if (!provider.endpoint.local && await provider.keepsHome(c.ref)) {
      private++;
    } else {
      open.add(c);
    }
  }
  return (
    estimate: await tagger.estimate(open, again: again),
    private: private,
  );
}
