import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/card_data.dart';
import '../../data/library_data.dart';
import '../../data/recent_played.dart';
import '../../data/saved_searches.dart';
import '../../data/transcripts_data.dart';
import '../settings/search/settings_index.dart';
import '../settings/search/settings_state.dart';
import 'palette_model.dart';

/// What the palette shows for [query]: read from the library, what was
/// said, the summaries, the searches kept and the settings.
PaletteResults readPaletteResults(
  WidgetRef ref,
  BuildContext context, {
  required String query,
  required List<PaletteCommand> commands,
}) {
  final saved = ref.watch(savedSearchesProvider).valueOrNull ?? const [];
  final recent = ref.watch(recentlyPlayedProvider);
  // Nothing for the moment the clips played are being read: the
  // commands shown for that moment would flicker into the clips.
  if (query.trim().isEmpty && recent.isLoading) {
    return const PaletteResults();
  }
  return paletteResults(
    query: query,
    items: ref.watch(libraryItemsProvider).valueOrNull ?? const [],
    commands: commands,
    index: ref.watch(transcriptIndexProvider).valueOrNull,
    cards: ref.watch(searchedCardsProvider).valueOrNull ?? const {},
    savedQueries: {for (final s in saved) s.query},
    saved: [for (final s in saved) (name: s.name, query: s.query)],
    recent: recent.valueOrNull ?? const [],
    settings: emberSettings(context.mtl, ref.watch(emberSettingsStateProvider)),
  );
}
