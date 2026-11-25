import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../appearance_data.dart';
import '../transcripts_data.dart';
import 'privacy_data.dart';
import 'results_sync.dart';
import 'provider_data.dart';
import 'summary_screen.dart';
import 'summary_wishes.dart';

export 'card_jobs.dart';
export 'summary_screen.dart';
export 'summary_wishes.dart';

/// The language a card is written in: the app's own, so an English clip
/// is summarised in Arabic for a reader who uses the app in Arabic.
final cardLanguageProvider = Provider<String>(
  (ref) => readerLanguages(ref.watch(appearanceProvider).locale).first,
);

/// A clip's card in that language, as kept on this computer; null when it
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

/// Every card in that language by clip, for the search to look through.
final searchedCardsProvider = FutureProvider<Map<String, ClipCard>>((
  ref,
) async {
  final store = ref.watch(aiArtifactStoreProvider);
  final language = ref.watch(cardLanguageProvider);
  ref.watch(cardUrlsProvider);
  if (store == null) return const {};
  return {
    await for (final a in store.readAll(kind: ClipCard.kind))
      if (a.id.language == language)
        a.id.canonicalUrl: ?ClipCard.fromJson(a.data),
  };
});

/// Whether a clip's summary shows at all: once a provider is set up, or
/// for a clip that has a card already. Without either it would only ever
/// say "add a provider" to someone who never asked for AI.
final summaryShownProvider = Provider.family<bool, String>(
  (ref, canonicalUrl) =>
      ref.watch(aiProviderStateProvider).valueOrNull?.settings != null ||
      (ref.watch(cardUrlsProvider).valueOrNull?.contains(canonicalUrl) ??
          false),
);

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
/// is asked for, with the screen text it would go with. Null without a
/// provider or a text.
final cardEstimateProvider = FutureProvider.autoDispose
    .family<CardEstimate?, TranscriptKey>((ref, key) async {
      ref.watch(cardProviderProvider);
      final transcript = await ref.watch(transcriptForProvider(key).future);
      final screen = await ref.watch(
        summaryScreenForProvider(key.canonicalUrl).future,
      );
      if ((transcript == null || transcript.isEmpty) && screen == null) {
        return null;
      }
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

/// Puts back the card [id] replaced, as it was before.
Future<void> undoCard(WidgetRef ref, ArtifactId id) => _write(
  ref,
  id.canonicalUrl,
  () async => ref.read(aiArtifactStoreProvider)?.undo(id),
);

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

/// Whether [artifact] was made from a text other than the clip's now: what
/// was said was replaced or switched, or what the screen showed was read
/// again or deleted.
bool cardIsStale(
  Artifact artifact,
  ClipCard card, {
  Transcript? transcript,
  ScreenText? screen,
}) => cardTextChanged(artifact, card, transcript: transcript, screen: screen);
