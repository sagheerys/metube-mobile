import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../appearance_data.dart';
import '../library_data.dart';
import '../transcripts_data.dart';
import 'batch_plan.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'translate_data.dart';

/// One clip of a batch, with the provider and model it was given: a
/// provider changed since is not asked in its place.
Future<void> runBatchJob(Ref ref, AiJob job, AiCancel cancel) async {
  final settings = ref.read(aiProviderStateProvider).valueOrNull?.settings;
  final provider = await ref.read(aiProviderStateProvider.notifier).provider();
  final store = ref.read(transcriptStoreProvider);
  if (ref.read(aiOffProvider) || settings == null || provider == null) {
    throw AiFailure(
      AiFailureKind.blockedBySetting,
      blockedBy: AiBlockedBy.aiOff,
    );
  }
  if (settings.endpoint.host != job.host || store == null) {
    throw AiFailure(
      AiFailureKind.blockedBySetting,
      blockedBy: AiBlockedBy.otherHost,
    );
  }
  final items = await ref.read(libraryItemsProvider.future);
  final item = items.where((i) => i.canonicalUrl == job.canonicalUrl);
  final kept = await store.readFor(job.canonicalUrl);
  final context = settings.local
      ? settings.contextTokens ?? AiProviderSettings.localContextDefault
      : null;
  switch (BatchTask.ofJob(job.task)) {
    case BatchTask.summary:
      await _summarise(
        ref,
        job,
        item.firstOrNull,
        kept,
        provider,
        context,
        cancel,
      );
    case BatchTask.translation:
      final source = translationSource(kept);
      if (source == null) throw AiFailure(AiFailureKind.refused);
      final done =
          await TranscriptTranslator(
            provider: provider,
            model: job.model,
            ledger: ref.read(aiLedgerProvider),
            badReplies: ref.read(aiBadRepliesProvider),
            contextTokens: context,
            store: store,
          ).translate(
            clip: translateClipOf(items, job.canonicalUrl),
            title: item.firstOrNull?.title ?? '',
            source: source,
            to: job.language,
            terms: ref.read(translateWishesProvider).valueOrNull?.terms ?? [],
            cancel: cancel,
          );
      await keepTranscript(ref, store, done, fetched: true);
    case null:
      throw AiFailure(AiFailureKind.unknown, message: 'task ${job.task}');
  }
}

Future<void> _summarise(
  Ref ref,
  AiJob job,
  LibraryItem? item,
  List<Transcript> kept,
  AiProvider provider,
  int? context,
  AiCancel cancel,
) async {
  final url = job.canonicalUrl;
  final artifacts = ref.read(aiArtifactStoreProvider);
  final id = ArtifactId(ClipCard.kind, url, job.language);
  // Made meanwhile from the clip's own panel: nothing left to do.
  if (await artifacts?.read(id) != null) return;
  final text = batchTextOf(
    kept,
    readerLanguages(ref.read(appearanceProvider).locale),
  );
  final screen = await ref.read(summaryScreenForProvider(url).future);
  if (text == null && screen == null) throw AiFailure(AiFailureKind.refused);
  await CardMaker(
    provider: provider,
    model: job.model,
    ledger: ref.read(aiLedgerProvider),
    store: artifacts,
    contextTokens: context,
    badReplies: ref.read(aiBadRepliesProvider),
  ).make(
    clip: CardClip(
      canonicalUrl: url,
      title: item?.title ?? '',
      channel: item?.uploader,
      duration: item?.duration ?? Duration.zero,
      folder: item?.topFolder,
      tags: item?.tags ?? const [],
    ),
    transcript: text,
    screen: screen,
    language: job.language,
    wishes: await ref.read(summaryWishesProvider.future),
    cancel: cancel,
  );
  ref
    ..invalidate(clipCardProvider(url))
    ..invalidate(cardUrlsProvider)
    ..invalidate(aiUsageProvider)
    ..invalidate(aiMadeProvider);
}
