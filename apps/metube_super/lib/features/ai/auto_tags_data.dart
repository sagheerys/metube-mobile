import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../sync/phone_sync.dart';
import '../transcripts/transcripts_state.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

/// Where the AI's tags are kept, beside the user's own, and synced with
/// them: the computer tags the library, and its tags arrive here.
final autoTagStoreProvider = Provider<AutoTagStore>(
  (ref) => AutoTagStore(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  ),
);

/// **"Tagging from this phone"**: whether "tag this clip" is offered here.
/// The computer's tags show either way.
final autoTagsHereProvider = AsyncNotifierProvider<AutoTagsHere, bool>(
  AutoTagsHere.new,
);

class AutoTagsHere extends AsyncNotifier<bool> {
  static const key = 'super_auto_tags_here';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? false;

  Future<void> set(bool on) async {
    await ref.read(keyValueStoreProvider).setBool(key, on);
    state = AsyncData(on);
  }
}

/// The AI's tags as the library shows them.
final autoTagViewProvider = FutureProvider<AutoTagView>((ref) {
  // A sync that brought tags from the computer shows here.
  ref.watch(phoneSyncReportProvider);
  return ref.watch(autoTagStoreProvider).read();
});

/// Which clips this phone tagged, and from what.
final autoTagSeenProvider = FutureProvider<Map<String, AutoTagBasis>>((ref) {
  ref.watch(autoTagViewProvider);
  return ref.watch(autoTagStoreProvider).seen();
});

/// Each starter tag's name in the interface's language: the key is what
/// is kept, so the tag follows the language when it changes.
Map<String, String> starterTagNames(MTLocalizations l) => {
  'education': l.aiStarterEducation,
  'programming': l.aiStarterProgramming,
  'ai': l.aiStarterAi,
  'tech': l.aiStarterTech,
  'music': l.aiStarterMusic,
  'religion': l.aiStarterReligion,
  'cooking': l.aiStarterCooking,
  'sports': l.aiStarterSports,
  'kids': l.aiStarterKids,
  'news': l.aiStarterNews,
  'entertainment': l.aiStarterEntertainment,
  'travel': l.aiStarterTravel,
  'health': l.aiStarterHealth,
  'business': l.aiStarterBusiness,
  'science': l.aiStarterScience,
  'history': l.aiStarterHistory,
  'languages': l.aiStarterLanguages,
  'gaming': l.aiStarterGaming,
  'cars': l.aiStarterCars,
  'documentary': l.aiStarterDocumentary,
};

/// [word]'s name with the starter names in [starters].
String autoTagNameIn(Map<String, String> starters, AutoTagWord word) =>
    (word.starter == null ? null : starters[word.starter]) ?? word.name;

/// [word]'s name as the user reads it.
String autoTagLabel(MTLocalizations l, AutoTagWord word) =>
    autoTagNameIn(starterTagNames(l), word);

/// The starter tags' names, for code that has no `BuildContext` to read
/// the localizations from.
final autoTagNamesProvider = Provider<Map<String, String>>((ref) {
  final code = ref.watch(cardLanguageProvider);
  final supported = MTLocalizations.supportedLocales.any(
    (l) => l.languageCode == code,
  );
  return starterTagNames(
    lookupMTLocalizations(Locale(supported ? code : 'en')),
  );
});

/// Each clip's AI tags by name, for the library's filter.
final autoTagNamesByClipProvider = Provider<Map<String, List<String>>>((ref) {
  final view = ref.watch(autoTagViewProvider).valueOrNull;
  if (view == null || view.isEmpty) return const {};
  final starters = ref.watch(autoTagNamesProvider);
  return {
    for (final url in view.byClip.keys)
      url: [
        for (final t in view.of(url))
          autoTagNameIn(starters, view.words[t.id]!),
      ],
  };
});

/// The model "tag this clip" asks, or null when none can be: no provider,
/// no model for tags, or all AI stopped.
final autoTagModelProvider = Provider<String?>((ref) {
  if (ref.watch(aiOffProvider)) return null;
  final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  return settings?.modelFor(AiTask.tags);
});

/// The tagger for the provider as it is set up now, or null.
Future<AutoTagger?> autoTaggerFor(Ref ref) async {
  final model = ref.read(autoTagModelProvider);
  final settings = ref.read(aiProviderStateProvider).valueOrNull?.settings;
  if (model == null || settings == null) return null;
  final provider = await ref.read(aiProviderStateProvider.notifier).provider();
  if (provider == null) return null;
  return AutoTagger(
    provider: provider,
    model: model,
    store: ref.read(autoTagStoreProvider),
    language: languageName(ref.read(cardLanguageProvider)),
    starterNames: ref.read(autoTagNamesProvider),
    ledger: ref.read(aiLedgerProvider),
    badReplies: ref.read(aiBadRepliesProvider),
    contextTokens: settings.local
        ? settings.contextTokens ?? AiProviderSettings.localContextDefault
        : null,
  );
}

/// What is sent about [item]: its card's summary, else the start of its
/// text, else its title and the like alone.
Future<AutoTagClip> autoTagClipOf(Ref ref, LibraryItem item) async {
  final url = item.canonicalUrl;
  String? text;
  final card = await ref.read(clipCardProvider(url).future);
  if (card != null) text = ClipCard.fromJson(card.data)?.summary;
  if (text == null || text.isEmpty) {
    final store = await ref.read(transcriptStoreProvider.future);
    final kept = await store.readFor(url);
    if (kept.isNotEmpty) {
      final words = StringBuffer();
      for (final s in kept.first.segments) {
        if (words.length > autoTagTextChars) break;
        words.write('${s.text} ');
      }
      text = words.toString().trim();
    }
  }
  return AutoTagClip(
    canonicalUrl: url,
    title: item.title,
    channel: item.uploader,
    platform: item.platform.name,
    folder: item.topFolder,
    tags: item.tags,
    text: text,
  );
}

/// The user's own tags that may start the list: not the favourites mark,
/// and not a private tag.
List<String> autoTagSeedTags(Ref ref, Iterable<LibraryItem> items) {
  final private = ref.read(aiPrivateProvider).valueOrNull?.tags ?? const {};
  final counts = <String, int>{};
  for (final i in items) {
    for (final t in i.tags) {
      if (t == MTConstants.favoritesSystemTag || private.contains(t)) continue;
      counts[t] = (counts[t] ?? 0) + 1;
    }
  }
  return (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
      .map((e) => e.key)
      .toList();
}

/// After a change to the AI's tags: they are read again, and the computer
/// hears of it.
void autoTagsChanged(Ref ref) {
  ref
    ..invalidate(autoTagViewProvider)
    ..invalidate(aiMadeProvider);
  ref.read(phoneSyncProvider).nudge();
}

/// [autoTagsChanged], from a widget.
void autoTagsChangedBy(WidgetRef ref) {
  ref
    ..invalidate(autoTagViewProvider)
    ..invalidate(aiMadeProvider);
  ref.read(phoneSyncProvider).nudge();
}
