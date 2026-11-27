import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart' show TextSources;
import 'package:mt_transcripts/mt_transcripts.dart';

import '../di.dart';
import 'transcripts_data.dart';

/// The source of each clip's text the user chose, and this computer's
/// "prefer AI text" switch.
final textSourcesProvider = Provider(
  (ref) => TextSources(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  ),
);

/// Moved on whenever a choice changes, here or by a sync.
final textSourcesRevisionProvider = StateProvider<int>((ref) => 0);

/// The source chosen for each clip and language, by [TextSources.keyOf].
/// Unreadable settings read as no choice: the platform's text is shown,
/// never an error in its place.
final chosenSourcesProvider = FutureProvider<Map<String, String>>((ref) async {
  ref.watch(textSourcesRevisionProvider);
  try {
    return await ref.watch(textSourcesProvider).chosen();
  } on Object {
    return const {};
  }
});

final preferAiTextProvider = FutureProvider<bool>((ref) async {
  ref.watch(textSourcesRevisionProvider);
  try {
    return await ref.watch(textSourcesProvider).preferAi();
  } on Object {
    return false;
  }
});

/// [t]'s source made the one shown for its clip and language, here and,
/// through sync, on the user's other devices. The app's container, not a
/// widget's ref: the menu that asked has closed by then.
Future<void> chooseSourceIn(ProviderContainer app, Transcript t) async {
  await app
      .read(textSourcesProvider)
      .choose(t.canonicalUrl, t.language, t.source);
  app.read(textSourcesRevisionProvider.notifier).state++;
  app.invalidate(transcriptForProvider);
}

/// The switch "prefer AI text when there is one".
Future<void> setPreferAiText(WidgetRef ref, bool on) async {
  await ref.read(textSourcesProvider).setPreferAi(on);
  ref.read(textSourcesRevisionProvider.notifier).state++;
  ref.invalidate(transcriptForProvider);
}

/// The one of [sameLanguage] to show for [canonicalUrl], by the choice in
/// [chosen] and the switch [preferAi].
Transcript? shownOf(
  Iterable<Transcript> sameLanguage, {
  required Map<String, String> chosen,
  required bool preferAi,
}) {
  final first = sameLanguage.firstOrNull;
  if (first == null) return null;
  return SourceChoice.pick(
    sameLanguage,
    chosen: chosen[TextSources.keyOf(first.canonicalUrl, first.language)],
    preferAi: preferAi,
  );
}
