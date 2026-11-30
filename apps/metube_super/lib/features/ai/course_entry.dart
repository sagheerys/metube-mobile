import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show TypedReads;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show TranscriptIndex;
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../library/library_providers.dart';
import '../playlists/playlists_providers.dart';
import '../transcripts/transcripts_state.dart';
import 'card_data.dart';

/// The user's own word on a course's entry: shown or hidden whatever its
/// clips look like, or null to go by them. Kept on this phone.
final courseShownChoiceProvider = AsyncNotifierProvider.autoDispose
    .family<CourseShownChoice, bool?, String>(CourseShownChoice.new);

class CourseShownChoice extends AutoDisposeFamilyAsyncNotifier<bool?, String> {
  String get _key => 'ai_course_shown_$arg';

  @override
  Future<bool?> build(String key) =>
      ref.read(keyValueStoreProvider).getBool(_key);

  Future<void> set(bool shown) async {
    await ref.read(keyValueStoreProvider).setBool(_key, shown);
    state = AsyncData(shown);
  }
}

/// Whether a course's entry shows: the user's word when given; otherwise
/// when its clips look like a course (not songs) and there is something to
/// make it from, a provider or a summary already made.
bool courseEntryDecision({
  required bool? choice,
  required List<LibraryItem> clips,
  required Set<String> cards,
  required TranscriptIndex? index,
  required bool provider,
}) {
  if (clips.isEmpty) return false;
  if (choice != null) return choice;
  final likely = courseLikely([
    for (final c in clips)
      (
        audio: c.isAudio,
        spoken:
            cards.contains(c.canonicalUrl) ||
            (index?.shownFor(c.canonicalUrl).isNotEmpty ?? false),
      ),
  ]);
  return likely &&
      (provider || clips.any((c) => cards.contains(c.canonicalUrl)));
}

/// The library items of the saved list [listId], in its order.
List<LibraryItem> courseClipsOf(WidgetRef ref, String listId) {
  final view = ref.watch(playlistViewProvider(listId)).valueOrNull;
  final library = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
  final byUrl = {for (final i in library) i.canonicalUrl: i};
  return [for (final p in view?.items ?? const []) ?byUrl[p.canonicalUrl]];
}

/// [courseEntryDecision] for a widget, kept up to date as summaries,
/// transcripts and the user's word change.
bool courseEntryShown(WidgetRef ref, String listId) => courseEntryDecision(
  choice: ref
      .watch(courseShownChoiceProvider(courseKey(listId: listId)))
      .valueOrNull,
  clips: courseClipsOf(ref, listId),
  cards: ref.watch(cardUrlsProvider).valueOrNull ?? const {},
  index: ref.watch(transcriptIndexProvider).valueOrNull,
  provider: ref.watch(cardProviderProvider) != null,
);

/// "Show course summary" or "Hide course summary" in a list's actions:
/// the word that wins over the guess. Nothing for an empty list.
class CourseEntryTile extends ConsumerWidget {
  const CourseEntryTile({super.key, required this.listId, this.onDone});

  final String listId;

  /// Closes the sheet the row sits in.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (courseClipsOf(ref, listId).isEmpty) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final shown = courseEntryShown(ref, listId);
    return ListTile(
      leading: MTIcon(MTIcons.summary, color: p.ink2),
      title: Text(shown ? l.courseHideEntry : l.courseShowEntry),
      onTap: () {
        final choice = ref.read(
          courseShownChoiceProvider(courseKey(listId: listId)).notifier,
        );
        onDone?.call();
        unawaited(choice.set(!shown));
      },
    );
  }
}
