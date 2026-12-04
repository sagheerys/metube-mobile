import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show Transcript;
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../sync_data.dart';
import '../transcripts_data.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

/// Where the AI's tags are kept, beside the user's own in the same
/// settings file, and synced with them.
final autoTagStoreProvider = Provider<AutoTagStore>(
  (ref) => AutoTagStore(
    store: ref.watch(keyValueStoreProvider),
    mutex: ref.watch(prefsMutexProvider),
  ),
);

/// **Whether the AI's tags are on, on this computer.** Turned off with
/// "hide them", they stay kept and come back at no cost when it is on
/// again; the phone keeps its own choice.
final autoTagsOnProvider = AsyncNotifierProvider<AutoTagsOn, bool>(
  AutoTagsOn.new,
);

class AutoTagsOn extends AsyncNotifier<bool> {
  static const key = 'ember_auto_tags_on';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? false;

  Future<void> set(bool on) async {
    await ref.read(keyValueStoreProvider).setBool(key, on);
    state = AsyncData(on);
  }
}

/// The AI's tags as the library shows them: none while they are off.
final autoTagViewProvider = FutureProvider<AutoTagView>((ref) async {
  // A sync that brought tags from the phone shows here.
  ref.watch(syncReportProvider);
  if (!await ref.watch(autoTagsOnProvider.future)) return AutoTagView.empty;
  return ref.watch(autoTagStoreProvider).read();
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

/// [word]'s name with the starter names in [starters]: for code that has
/// no BuildContext to read the translations from.
String autoTagNameIn(Map<String, String> starters, AutoTagWord word) =>
    (word.starter == null ? null : starters[word.starter]) ?? word.name;

/// Each clip's AI tags by name, as the library filters by them: only those
/// not already among the clip's own tags.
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

/// [word]'s name as the user reads it.
String autoTagLabel(MTLocalizations l, AutoTagWord word) =>
    (word.starter == null ? null : starterTagNames(l)[word.starter]) ??
    word.name;

/// The starter tags' names for code that has no BuildContext: in the
/// language a card is written in, which is the interface's.
final autoTagNamesProvider = Provider<Map<String, String>>((ref) {
  final code = ref.watch(cardLanguageProvider);
  final supported = MTLocalizations.supportedLocales.any(
    (l) => l.languageCode == code,
  );
  return starterTagNames(
    lookupMTLocalizations(Locale(supported ? code : 'en')),
  );
});

/// The model the AI's tags are asked of, or null when none can be: no
/// provider, no model for tags, or all AI stopped.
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

/// What is sent about [item]: its card's summary when it has one, else the
/// start of its text, else its title and the like alone. [pieces], when
/// given, holds the start of every clip's text, read once.
Future<AutoTagClip> autoTagClipOf(
  Ref ref,
  LibraryItem item, {
  Map<String, String>? pieces,
}) async {
  final url = item.canonicalUrl;
  String? text;
  final card = await ref.read(clipCardProvider(url).future);
  if (card != null) text = ClipCard.fromJson(card.data)?.summary;
  if (text == null || text.isEmpty) {
    if (pieces != null) {
      text = pieces[url];
    } else {
      final kept = await ref.read(transcriptStoreProvider)?.readFor(url);
      if (kept != null && kept.isNotEmpty) text = _pieceOf(kept.first);
    }
  }
  return autoTagTitleOf(item, text: text);
}

/// The start of every clip's kept text, in one pass over the folder. Many
/// clips need it: asked of the store one clip at a time, each question
/// reads every file, and a thousand clips made a million reads.
Future<Map<String, String>> autoTagPieces(Ref ref) async {
  final store = ref.read(transcriptStoreProvider);
  if (store == null) return const {};
  final pieces = <String, String>{};
  await for (final t in store.readAll()) {
    if (t.isEmpty || pieces.containsKey(t.canonicalUrl)) continue;
    pieces[t.canonicalUrl] = _pieceOf(t);
  }
  return pieces;
}

String _pieceOf(Transcript t) {
  final words = StringBuffer();
  for (final s in t.segments) {
    if (words.length > autoTagTextChars) break;
    words.write('${s.text} ');
  }
  return words.toString().trim();
}

/// [item] as its title and the like tell it, with nothing read from disk:
/// all the list of tags and an estimate need. Reading each clip's card and
/// transcript takes minutes on a library of a thousand.
AutoTagClip autoTagTitleOf(LibraryItem item, {String? text}) => AutoTagClip(
  canonicalUrl: item.canonicalUrl,
  title: item.title,
  channel: item.uploader,
  platform: item.platform.name,
  folder: item.topFolder,
  tags: item.tags,
  text: text,
);

/// The user's own tags that may start the list: not the favourites mark,
/// and not a private tag, whose name says what is kept away.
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

/// After a change to the AI's tags: the library, its filter and the counts
/// read them again, and the phone hears of it.
void autoTagsChanged(Ref ref) {
  ref
    ..invalidate(autoTagViewProvider)
    ..invalidate(aiMadeProvider);
  unawaited(ref.read(emberSyncProvider).run());
}

/// Which clips were tagged on this computer, for the page's counts.
final autoTagSeenProvider = FutureProvider<Map<String, AutoTagBasis>>((ref) {
  ref.watch(autoTagViewProvider);
  return ref.watch(autoTagStoreProvider).seen();
});

/// [autoTagsChanged], from a widget.
void autoTagsChangedBy(WidgetRef ref) {
  ref
    ..invalidate(autoTagViewProvider)
    ..invalidate(aiMadeProvider);
  unawaited(ref.read(emberSyncProvider).run());
}

/// The list of tags first, when there is none: this first round reads the
/// library's titles once, and titles alone, so nothing is read from disk.
Future<void> ensureAutoTagWords(
  Ref ref,
  AutoTagger tagger,
  List<LibraryItem> items,
  AiCancel? cancel,
) async {
  final view = await ref.read(autoTagStoreProvider).read();
  if (view.words.isNotEmpty) return;
  await tagger.vocabulary(
    sample: [for (final i in items) autoTagTitleOf(i)],
    userTags: autoTagSeedTags(ref, items),
    cancel: cancel,
  );
}

/// One more automatic clip today under [key], unless the cap is reached. A
/// provider at home has none: it costs nothing.
Future<bool> takeAutoTagSlot(Ref ref, String key) async {
  final cap = await ref.read(aiProviderStoreProvider).autoPerDay();
  if (cap == null) return true;
  final kv = ref.read(keyValueStoreProvider);
  return ref.read(prefsMutexProvider).run(() async {
    final t = DateTime.now();
    final day = '${t.year}-${t.month}-${t.day}';
    final parts = (await kv.getString(key))?.split('|');
    var count = parts != null && parts.first == day
        ? int.tryParse(parts.last) ?? 0
        : 0;
    if (count >= cap) return false;
    count++;
    await kv.setString(key, '$day|$count');
    return true;
  });
}
