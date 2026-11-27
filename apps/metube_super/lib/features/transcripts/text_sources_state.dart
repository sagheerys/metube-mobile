import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart' show TextSources;
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import 'transcripts_state.dart';

/// The source of each clip's text the user chose, and this phone's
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

/// Keeps [index]'s idea of the chosen sources current, from a copy, so a
/// new choice changes what it shows without reading the files again.
void followChoices(Ref ref, TranscriptIndex index) {
  final chosen = <String, String>{};
  index.chosenSource = (url, language) =>
      chosen[TextSources.keyOf(url, language)];
  ref
    ..listen(chosenSourcesProvider, (_, next) {
      if (next.valueOrNull case final now?) {
        chosen
          ..clear()
          ..addAll(now);
      }
    }, fireImmediately: true)
    ..listen(preferAiTextProvider, (_, next) {
      if (next.valueOrNull case final on?) index.preferAi = on;
    }, fireImmediately: true);
}

/// [t]'s source made the one shown for its clip and language, here and,
/// through sync, on the user's other devices. The app's container: the
/// menu that asked has closed by then.
Future<void> chooseSourceIn(ProviderContainer app, Transcript t) async {
  await app
      .read(textSourcesProvider)
      .choose(t.canonicalUrl, t.language, t.source);
  await _changed(app.read(textSourcesRevisionProvider.notifier), app);
}

/// The switch "prefer AI text when there is one".
Future<void> setPreferAiText(WidgetRef ref, bool on) async {
  await ref.read(textSourcesProvider).setPreferAi(on);
  ref.read(textSourcesRevisionProvider.notifier).state++;
  await ref.read(preferAiTextProvider.future);
  ref.read(transcriptsRevisionProvider.notifier).state++;
}

/// The new choice is read before the screens are told: they read the
/// index, which follows it.
Future<void> _changed(
  StateController<int> revision,
  ProviderContainer app,
) async {
  revision.state++;
  await app.read(chosenSourcesProvider.future);
  app.read(transcriptsRevisionProvider.notifier).state++;
}
