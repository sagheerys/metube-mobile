import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart' show mtLocalizationsFor;

import '../../di.dart';
import '../screen/screen_data.dart' show summaryScreenForProvider;
import '../transcripts/transcript_language.dart';
import '../transcripts/transcripts_state.dart';
import 'privacy_data.dart';
import 'results_sync.dart';
import 'provider_data.dart';
import 'summary_wishes.dart';

export 'card_jobs.dart';
export 'summary_wishes.dart';

/// The language a card is written in: the app's own, so an English clip
/// is summarised in Arabic for a reader who uses the app in Arabic. The
/// same rule as Ember's, so a card made on either reads the same.
final cardLanguageProvider = Provider<String>(
  (ref) => mtLocalizationsFor(
    ref.watch(settingsProvider.select((s) => s.localeCode)),
  ).localeName,
);

/// A clip's card in that language, as kept on this phone; null when it
/// has none.
final clipCardProvider = FutureProvider.family<Artifact?, String>((
  ref,
  canonicalUrl,
) async {
  final store = ref.watch(aiArtifactStoreProvider);
  if (store == null) return null;
  return store.read(
    ArtifactId(ClipCard.kind, canonicalUrl, ref.watch(cardLanguageProvider)),
  );
});

/// Every clip with a card in that language, for the library's marker and
/// its "has a summary" filter.
final cardUrlsProvider = FutureProvider<Set<String>>((ref) async {
  final store = ref.watch(aiArtifactStoreProvider);
  final language = ref.watch(cardLanguageProvider);
  if (store == null) return const {};
  return {
    await for (final a in store.readAll(kind: ClipCard.kind))
      if (a.id.language == language) a.id.canonicalUrl,
  };
});

/// The library's "has a summary" filter. Super's own, beside the shared
/// view options rather than in them: Lite has no summaries to filter by.
final summaryOnlyProvider = StateProvider<bool>((ref) => false);

/// Whether a clip's summary shows at all: once a provider is set up, or
/// for a clip that has a card already. Without either it would only ever
/// say "add a provider" to someone who never asked for AI.
final summaryShownProvider = Provider.family<bool, String>(
  (ref, canonicalUrl) => ref.watch(summaryShownForProvider)(canonicalUrl),
);

/// The same rule as a lookup, for a list whose rows are built inside a
/// child's build, where a family cannot be watched.
final summaryShownForProvider = Provider<bool Function(String canonicalUrl)>((
  ref,
) {
  final ready = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  final cards = ref.watch(cardUrlsProvider).valueOrNull ?? const <String>{};
  return (url) => ready != null || cards.contains(url);
});

/// The text a clip's card is made from: the reader's language first, then
/// English, then whatever the clip has. A card is written in the app's
/// language from any of them, so a clip with only French words can still
/// be summarised in Arabic.
final cardTextProvider = Provider.family<Transcript?, String>((ref, url) {
  ref.watch(transcriptsRevisionProvider);
  final kept =
      ref.watch(transcriptIndexProvider).valueOrNull?.shownFor(url) ??
      const <Transcript>[];
  return preferredTranscript(
        kept,
        chosen: null,
        interface: ref.watch(cardLanguageProvider),
      ) ??
      kept.where((t) => !t.isEmpty).firstOrNull;
});

/// The provider as a card is asked of it, or null when there is none to
/// ask: none set up, no model chosen for summaries, or all AI stopped.
final class CardProvider {
  const CardProvider(this.settings, this.model);

  final AiProviderSettings settings;
  final String model;

  /// The context a local program runs with; a provider on the internet is
  /// sent the text whole.
  int? get contextTokens => settings.local
      ? settings.contextTokens ?? AiProviderSettings.localContextDefault
      : null;
}

final cardProviderProvider = Provider<CardProvider?>((ref) {
  if (ref.watch(aiOffProvider)) return null;
  final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  final model = settings?.modelFor(AiTask.summary);
  if (settings == null || model == null) return null;
  return CardProvider(settings, model);
});

/// The card maker for the provider as it is set up now, or null.
Future<CardMaker?> cardMakerFor(Ref ref) async {
  final p = ref.read(cardProviderProvider);
  if (p == null) return null;
  final provider = await ref.read(aiProviderStateProvider.notifier).provider();
  if (provider == null) return null;
  return CardMaker(
    provider: provider,
    model: p.model,
    ledger: ref.read(aiLedgerProvider),
    store: ref.read(aiArtifactStoreProvider),
    contextTokens: p.contextTokens,
    badReplies: ref.read(aiBadRepliesProvider),
  );
}

/// What a card of a clip is expected to take, said on the line before it
/// is asked for. Null without a provider or a text.
final cardEstimateProvider = FutureProvider.autoDispose
    .family<CardEstimate?, String>((ref, url) async {
      ref.watch(cardProviderProvider);
      final transcript = ref.watch(cardTextProvider(url));
      if (transcript == null || transcript.isEmpty) return null;
      final screen = await ref.watch(summaryScreenForProvider(url).future);
      final wishes = await ref.watch(summaryWishesProvider.future);
      final maker = await cardMakerFor(ref);
      return maker?.estimate(
        transcript,
        screen: screen,
        language: ref.read(cardLanguageProvider),
        wishes: wishes,
      );
    });

/// The card as the user changed it by hand: no model writes over it unasked
/// afterwards.
Future<void> saveEditedCard(WidgetRef ref, Artifact card, ClipCard edited) =>
    _write(ref, card.id.canonicalUrl, () async {
      await ref
          .read(aiArtifactStoreProvider)
          ?.write(
            Artifact(
              id: card.id,
              model: card.model,
              createdAt: card.createdAt,
              data: edited.toJson(),
              edited: true,
              textPrint: card.textPrint,
              promptVersion: card.promptVersion,
              assistant: card.assistant,
            ),
          );
      // Edited by hand, it beats every device's copy.
      await publishResult(ref.read, card.id);
    });

/// Removes a clip's card in every language, with its earlier versions,
/// here and on the other devices.
Future<void> removeCard(WidgetRef ref, String canonicalUrl) =>
    _write(ref, canonicalUrl, () async {
      final store = ref.read(aiArtifactStoreProvider);
      if (store == null) return;
      bool mine(Artifact a) =>
          a.id.kind == ClipCard.kind && a.id.canonicalUrl == canonicalUrl;
      await forgetResults(ref.read, [
        for (final a in await store.readFor(canonicalUrl))
          if (mine(a)) a.id,
      ]);
      await store.removeWhere(mine);
    });

Future<void> _write(
  WidgetRef ref,
  String url,
  Future<void> Function() write,
) async {
  await write();
  ref
    ..invalidate(clipCardProvider(url))
    ..invalidate(cardUrlsProvider)
    ..invalidate(aiMadeProvider);
}

/// Whether [artifact] was made from a text other than [transcript] or
/// [screen]: replaced, or its source switched since. A card made with
/// screen text this phone has not read (the computer's) is not called
/// stale for it.
bool cardIsStale(
  Artifact artifact,
  ClipCard card,
  Transcript? transcript, {
  ScreenText? screen,
}) => cardTextChanged(
  artifact,
  card,
  transcript: transcript,
  screen: screen,
  screenKnown: screen != null,
);
