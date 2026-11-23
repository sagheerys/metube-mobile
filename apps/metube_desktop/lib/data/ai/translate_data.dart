import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../transcripts_data.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

/// **Whether "translate into…" shows, on this computer.** On unless turned
/// off: nothing is ever translated without the user's click and a cost
/// line before it.
final translateOnProvider = AsyncNotifierProvider<TranslateOn, bool>(
  TranslateOn.new,
);

class TranslateOn extends AsyncNotifier<bool> {
  static const key = 'ember_translate_on';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? true;

  Future<void> set(bool on) async {
    await ref.read(keyValueStoreProvider).setBool(key, on);
    state = AsyncData(on);
  }
}

/// The words never translated, as the user wrote them, and the language
/// offered first; none chosen offers the interface's.
final translateWishesProvider =
    AsyncNotifierProvider<
      TranslateWishes,
      ({List<String> terms, String? first})
    >(TranslateWishes.new);

class TranslateWishes
    extends AsyncNotifier<({List<String> terms, String? first})> {
  static const termsKey = 'ai_translate_terms';
  static const firstKey = 'ai_translate_first';

  @override
  Future<({List<String> terms, String? first})> build() async {
    final kv = ref.read(keyValueStoreProvider);
    return (
      terms: termsOf(await kv.getString(termsKey) ?? ''),
      first: await kv.getString(firstKey),
    );
  }

  /// The terms as typed: split at commas, each trimmed, none twice.
  static List<String> termsOf(String typed) => {
    for (final t in typed.split(RegExp('[,،\n]')))
      if (t.trim().isNotEmpty) t.trim(),
  }.toList();

  Future<void> setTerms(String typed) async {
    final terms = termsOf(typed);
    await ref.read(keyValueStoreProvider).setString(termsKey, terms.join(', '));
    state = AsyncData((terms: terms, first: state.valueOrNull?.first));
  }

  Future<void> setFirst(String code) async {
    await ref.read(keyValueStoreProvider).setString(firstKey, code);
    state = AsyncData((
      terms: state.valueOrNull?.terms ?? const [],
      first: code,
    ));
  }
}

/// The language offered first: the one chosen on the translation page,
/// else the interface's.
final translateFirstLanguageProvider = Provider<String>(
  (ref) =>
      ref.watch(translateWishesProvider).valueOrNull?.first ??
      ref.watch(cardLanguageProvider),
);

/// The model translations are asked of, or null when there is none to ask:
/// no provider, no model, or all AI stopped.
final translateModelProvider = Provider<String?>((ref) {
  if (ref.watch(aiOffProvider)) return null;
  final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  return settings?.modelFor(AiTask.translation);
});

/// "Translate into…" offers itself: turned on, and a model to ask.
final translateOfferedProvider = Provider<bool>(
  (ref) =>
      (ref.watch(translateOnProvider).valueOrNull ?? false) &&
      ref.watch(translateModelProvider) != null,
);

/// The translator for the provider as it is set up now, or null.
Future<TranscriptTranslator?> translatorFor(Ref ref) async {
  final model = ref.read(translateModelProvider);
  if (model == null) return null;
  final state = ref.read(aiProviderStateProvider).valueOrNull?.settings;
  final provider = await ref.read(aiProviderStateProvider.notifier).provider();
  if (provider == null || state == null) return null;
  return TranscriptTranslator(
    provider: provider,
    model: model,
    ledger: ref.read(aiLedgerProvider),
    badReplies: ref.read(aiBadRepliesProvider),
    contextTokens: state.local
        ? state.contextTokens ?? AiProviderSettings.localContextDefault
        : null,
    store: ref.read(transcriptStoreProvider),
  );
}

/// The transcript a clip is translated from: the platform's own first,
/// else a machine transcription; never a translation, whose mistakes a
/// second one would only carry further.
Transcript? translationSource(List<Transcript> kept) {
  final open = [
    for (final t in kept)
      if (t.source != Transcript.translation && !t.isEmpty) t,
  ];
  for (final t in open) {
    if (!t.machineMade) return t;
  }
  return open.isEmpty ? null : open.first;
}

/// The languages a clip can be translated into: never one it has a
/// transcript in, which a translation would replace.
List<String> translationTargets(List<Transcript> kept) {
  final have = {for (final t in kept) Transcript.baseLanguage(t.language)};
  return [
    for (final code in translationLanguages)
      if (!have.contains(code)) code,
  ];
}

/// What a clip is sent as: its address, and the folder and tags the
/// privacy list is checked against, found among [items].
AiClipRef translateClipOf(Iterable<LibraryItem> items, String canonicalUrl) {
  LibraryItem? item;
  for (final i in items) {
    if (i.canonicalUrl == canonicalUrl) item = i;
  }
  return AiClipRef(
    canonicalUrl: canonicalUrl,
    folder: item?.topFolder,
    tags: item?.tags ?? const [],
  );
}

typedef TranslateAsk = ({String canonicalUrl, String to});

/// What translating a clip into a language is expected to take, from
/// where a run cut short left it; null without a translator or a text.
final translateEstimateProvider = FutureProvider.autoDispose
    .family<(TranslateEstimate, Transcript)?, TranslateAsk>((ref, ask) async {
      ref.watch(translateModelProvider);
      final kept = await ref.watch(
        transcriptLanguagesProvider(ask.canonicalUrl).future,
      );
      final source = translationSource(kept);
      if (source == null) return null;
      final translator = await translatorFor(ref);
      if (translator == null) return null;
      final terms = ref.read(translateWishesProvider).valueOrNull?.terms;
      final e = await translator.estimate(
        source,
        ask.to,
        terms: terms ?? const [],
      );
      return (e, source);
    });
