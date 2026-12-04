import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show shownAssistant;

import '../ai/privacy_data.dart';
import 'link_settings.dart';
import 'save_pending.dart';
import 'save_requests_data.dart';

/// The save requests the user has already been told of in this window: by
/// opening the link page, from the bar or a notification, or by setting
/// the bar aside. Kept for the run only; a request still waiting when the
/// app opens again is news again.
final seenSavesProvider = NotifierProvider<SeenSaves, Set<String>>(
  SeenSaves.new,
);

class SeenSaves extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void see(Iterable<String> ids) {
    if (ids.every(state.contains)) return;
    state = {...state, ...ids};
  }
}

/// The save requests waiting that the user has not opened or set aside:
/// what the bar at the top of the window counts. None while the link or
/// saving is off or all AI is stopped, when requests are dropped unread
/// and there is nothing to approve.
final waitingSavesProvider = Provider<List<PendingSave>>((ref) {
  final settings = ref.watch(linkSettingsProvider);
  if (!settings.on || !settings.save || ref.watch(aiOffProvider)) {
    return const [];
  }
  final seen = ref.watch(seenSavesProvider);
  return [
    for (final save in ref.watch(pendingSavesProvider))
      if (!seen.contains(save.id)) save,
  ];
});

/// The name of the assistant that asked for all of [saves], as the user
/// knows it; null when none gave a name or they came from more than one.
String? askedBy(List<PendingSave> saves) {
  final names = {for (final s in saves) s.request.assistant};
  if (names.length != 1) return null;
  return switch (names.single) {
    final String who => shownAssistant(who),
    null => null,
  };
}
