import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show AutoTagChanges;

import '../screen/screen_data.dart';
import 'auto_tags_data.dart';
import 'card_data.dart';
import 'hear_jobs.dart';
import 'privacy_data.dart';
import 'results_sync.dart';
import 'translate_jobs.dart';

/// What the AI made of clips that are [gone] goes with them: work under
/// way stops, and their summaries, automatic tags and screen text are
/// deleted, the summaries and tags marked so every synced device drops them
/// too. Nothing is kept for a clip the user can no longer find.
Future<void> forgetClipAi(Ref ref, List<String> gone) async {
  if (gone.isEmpty) return;
  // Only a job that was started can be running.
  if (ref.exists(cardJobsProvider)) {
    gone.forEach(ref.read(cardJobsProvider.notifier).forget);
  }
  if (ref.exists(translateJobsProvider)) {
    gone.forEach(ref.read(translateJobsProvider.notifier).forget);
  }
  if (ref.exists(hearJobsProvider)) {
    gone.forEach(ref.read(hearJobsProvider.notifier).forget);
  }
  if (ref.exists(screenJobsProvider)) {
    for (final url in gone) {
      await ref.read(screenJobsProvider.notifier).cancel(url);
    }
  }
  // Marked first, or the other devices would hand their summaries back.
  await forgetClipResults(ref.read, gone.toSet());
  await ref
      .read(aiArtifactStoreProvider)
      ?.removeWhere((a) => gone.contains(a.id.canonicalUrl));
  ref.invalidate(cardUrlsProvider);
  await ref.read(autoTagStoreProvider).forgetClips(gone);
  ref.invalidate(autoTagViewProvider);
  final screen = ref.read(screenStoreProvider);
  for (final url in gone) {
    await screen?.remove(url);
    ref.invalidate(screenTextForProvider(url));
  }
}
