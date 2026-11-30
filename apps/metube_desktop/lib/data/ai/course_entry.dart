import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show TypedReads;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show TranscriptIndex;

import '../../di.dart';
import '../transcripts_data.dart';
import 'card_data.dart';

/// The user's own word on a course's entry: shown or hidden whatever its
/// clips look like, or null to go by them. Kept on this computer.
final courseShownChoiceProvider = AsyncNotifierProvider.autoDispose
    .family<CourseShownChoice, bool?, String>(CourseShownChoice.new);

class CourseShownChoice extends AutoDisposeFamilyAsyncNotifier<bool?, String> {
  String get _key => 'ember_course_shown_$arg';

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

/// [courseEntryDecision] for a widget, kept up to date as summaries,
/// transcripts and the user's word change.
bool courseEntryShown(WidgetRef ref, String key, List<LibraryItem> clips) =>
    courseEntryDecision(
      choice: ref.watch(courseShownChoiceProvider(key)).valueOrNull,
      clips: clips,
      cards: ref.watch(cardUrlsProvider).valueOrNull ?? const {},
      index: ref.watch(transcriptIndexProvider).valueOrNull,
      provider: ref.watch(cardProviderProvider) != null,
    );

/// [courseEntryDecision] read once, for a menu about to open.
Future<bool> courseEntryShownNow(
  WidgetRef ref,
  String key,
  List<LibraryItem> clips,
) async => courseEntryDecision(
  choice: await ref.read(courseShownChoiceProvider(key).future),
  clips: clips,
  cards: await ref.read(cardUrlsProvider.future),
  index: await ref.read(transcriptIndexProvider.future),
  provider: ref.read(cardProviderProvider) != null,
);
