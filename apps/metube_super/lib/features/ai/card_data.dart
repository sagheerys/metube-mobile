import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart' show mtLocalizationsFor;

import '../../di.dart';
import '../transcripts/transcript_language.dart';
import '../transcripts/transcripts_state.dart';
import 'privacy_data.dart';
import 'provider_data.dart';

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
      ref.watch(transcriptIndexProvider).valueOrNull?.transcriptsFor(url) ??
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

Future<CardMaker?> _maker(Ref ref) async {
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
  );
}

/// What a card of a clip is expected to take, said on the line before it
/// is asked for. Null without a provider or a text.
final cardEstimateProvider = FutureProvider.autoDispose
    .family<CardEstimate?, String>((ref, url) async {
      ref.watch(cardProviderProvider);
      final transcript = ref.watch(cardTextProvider(url));
      if (transcript == null || transcript.isEmpty) return null;
      final maker = await _maker(ref);
      return maker?.estimate(
        transcript,
        language: ref.read(cardLanguageProvider),
      );
    });

/// A card being made, or the last attempt that failed.
final class CardJob {
  const CardJob({this.step = 1, this.steps = 1, this.failure, this.cancel});

  final int step;
  final int steps;
  final AiFailure? failure;
  final AiCancel? cancel;

  bool get busy => failure == null;
}

final cardJobsProvider = NotifierProvider<CardJobs, Map<String, CardJob>>(
  CardJobs.new,
);

/// The cards being made, by clip. Kept here rather than in the sheet, so
/// closing it or moving to the transcript does not stop one.
class CardJobs extends Notifier<Map<String, CardJob>> {
  @override
  Map<String, CardJob> build() => const {};

  void _put(String url, CardJob? job) => state = {
    for (final e in state.entries)
      if (e.key != url) e.key: e.value,
    url: ?job,
  };

  /// Makes [clip]'s card from [transcript]. With [replaceEdited], a card
  /// the user edited is written over (they confirmed it).
  Future<void> start(
    CardClip clip,
    Transcript transcript, {
    bool replaceEdited = false,
  }) async {
    final url = clip.canonicalUrl;
    if (state[url]?.busy ?? false) return;
    final cancel = AiCancel();
    _put(url, CardJob(cancel: cancel));
    try {
      final maker = await _maker(ref);
      if (maker == null) {
        throw AiFailure(
          AiFailureKind.blockedBySetting,
          blockedBy: AiBlockedBy.aiOff,
        );
      }
      await maker.make(
        clip: clip,
        transcript: transcript,
        language: ref.read(cardLanguageProvider),
        cancel: cancel,
        replaceEdited: replaceEdited,
        onProgress: (step, steps) {
          if (state[url]?.cancel == cancel) {
            _put(url, CardJob(step: step, steps: steps, cancel: cancel));
          }
        },
      );
      _put(url, null);
    } on AiFailure catch (f) {
      _put(url, f.kind == AiFailureKind.cancelled ? null : CardJob(failure: f));
    } finally {
      _changed(url);
    }
  }

  void cancel(String url) => state[url]?.cancel?.cancel();

  /// Forgets a failure, back to the offer to summarise.
  void dismiss(String url) => _put(url, null);

  void _changed(String url) => ref
    ..invalidate(clipCardProvider(url))
    ..invalidate(cardUrlsProvider)
    ..invalidate(aiUsageProvider)
    ..invalidate(aiSentProvider)
    ..invalidate(aiMadeProvider);
}

/// The card as the user changed it by hand: no model writes over it unasked
/// afterwards.
Future<void> saveEditedCard(WidgetRef ref, Artifact card, ClipCard edited) =>
    _write(
      ref,
      card.id.canonicalUrl,
      () async => ref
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
          ),
    );

/// Removes a clip's card in every language, with its earlier versions.
Future<void> removeCard(WidgetRef ref, String canonicalUrl) => _write(
  ref,
  canonicalUrl,
  () async => ref
      .read(aiArtifactStoreProvider)
      ?.removeWhere(
        (a) => a.id.kind == ClipCard.kind && a.id.canonicalUrl == canonicalUrl,
      ),
);

Future<void> _write(
  WidgetRef ref,
  String url,
  Future<Object?> Function() write,
) async {
  await write();
  ref
    ..invalidate(clipCardProvider(url))
    ..invalidate(cardUrlsProvider)
    ..invalidate(aiMadeProvider);
}

/// Whether [card] was made from a text other than [transcript]: the text was
/// replaced or its source switched since.
bool cardIsStale(Artifact card, Transcript transcript) {
  final made = card.textPrint;
  if (made == null || transcript.isEmpty) return false;
  return made != printOfText(TextPack.of(transcript.segments).whole.text);
}
