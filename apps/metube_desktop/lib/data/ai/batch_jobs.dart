import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../appearance_data.dart';
import '../library_data.dart';
import '../transcripts_data.dart';
import 'auto_tag_new_clips.dart';
import 'batch_plan.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'translate_data.dart';

/// `%APPDATA%\MeTube Ember\ai\queue.json`, overridden in main; null in
/// tests that have no batches.
final aiQueueProvider = Provider<AiQueue?>((ref) => null);

/// The AI work that goes on by itself while Ember is open: new clips
/// tagged, and a library batch closed halfway carried on. The shell
/// watches it once.
final aiBackgroundProvider = Provider<void>((ref) {
  ref
    ..watch(autoTagNewClipsProvider)
    ..watch(batchJobsProvider);
});

/// A batch and where it stands.
typedef BatchView = ({AiBatch batch, AiBatchCounts counts});

/// Every batch, and why the queue under them stopped when it did: a
/// privacy switch, or a provider failing the same way again and again.
typedef BatchesState = ({List<BatchView> views, AiQueueStop? stop});

final batchJobsProvider = NotifierProvider<BatchJobs, BatchesState>(
  BatchJobs.new,
);

/// The library batches: their clips run one after another through the
/// queue, which outlives the app, so a batch closed halfway goes on by
/// itself the next time Ember opens. The user asked for it and saw its
/// cost; asking again would only be in the way.
class BatchJobs extends Notifier<BatchesState> {
  AiQueueRunner? _runner;
  bool _pumping = false;
  Timer? _wake;

  AiQueue? get _queue => ref.read(aiQueueProvider);

  @override
  BatchesState build() {
    // A privacy switch stops the clip being sent now, and holds the rest
    // until it is switched back.
    ref
      ..listen(aiOffProvider, (_, off) => unawaited(_hold(off)))
      ..listen(
        aiProviderStateProvider.select((s) {
          final settings = s.valueOrNull?.settings;
          return settings != null && settings.localOnly && !settings.local;
        }),
        (was, now) {
          if (now != (was ?? false)) unawaited(_hold(now));
        },
      )
      ..onDispose(() => _wake?.cancel());
    unawaited(
      Future.microtask(() async {
        await _refresh();
        _pump();
      }),
    );
    return (views: const [], stop: null);
  }

  /// What a batch of [clips] would do, for its dialog.
  Future<BatchPlan?> plan(
    BatchTask task,
    List<LibraryItem> clips, {
    required BatchWhere where,
    String? to,
  }) => planBatch(ref, task, clips, where: where, to: to);

  /// Starts [plan]'s clips, or its first five as a sample.
  Future<void> start(BatchPlan plan, {bool trial = false}) async {
    final queue = _queue;
    if (queue == null || plan.urls.isEmpty) return;
    await queue.addBatch(
      task: plan.task.job,
      scope: plan.where.scope,
      label: plan.where.label,
      language: plan.language,
      host: plan.host,
      model: plan.model,
      urls: trial ? plan.urls.take(batchTrialSize).toList() : plan.urls,
      trial: trial,
    );
    await _refresh();
    _pump();
  }

  Future<void> pause(String id, {required bool paused}) async {
    await _queue?.pauseBatch(id, paused: paused);
    await _refresh();
    if (!paused) _pump();
  }

  /// Lets go of what is left; what finished stays.
  Future<void> stop(String id) async {
    final running = await _queue?.cancelBatch(id);
    if (running != null) await _runner?.cancel(running);
    await _refresh();
  }

  /// Forgets a batch that ended, once its line was read.
  Future<void> dismiss(String id) async {
    await _queue?.dismissBatch(id);
    await _refresh();
  }

  /// Lets a stopped queue go on, once the user has seen why it stopped.
  Future<void> resumeQueue() async {
    await _queue?.resume();
    await _refresh();
    _pump();
  }

  Future<void> _hold(bool held) async {
    final queue = _queue;
    if (queue == null) return;
    if (held) {
      await (_runner ??= _newRunner(
        queue,
      )).stopNow(kind: AiFailureKind.blockedBySetting);
    } else if ((await queue.stopped())?.kind ==
        AiFailureKind.blockedBySetting) {
      await queue.resume();
      _pump();
    }
    await _refresh();
  }

  AiQueueRunner _newRunner(AiQueue queue) => AiQueueRunner(queue, _work);

  void _pump() {
    final queue = _queue;
    if (queue == null || _pumping) return;
    _pumping = true;
    _wake?.cancel();
    final runner = _runner ??= _newRunner(queue);
    unawaited(() async {
      try {
        while (await runner.runOnce()) {
          await _refresh();
        }
      } finally {
        _pumping = false;
        await _refresh();
        // A clip waiting for a retry is picked up when it falls due.
        final due = await queue.nextDue();
        if (due != null) {
          final wait = due.difference(DateTime.now());
          _wake = Timer(wait.isNegative ? Duration.zero : wait, _pump);
        }
      }
    }());
  }

  Future<void> _refresh() async {
    final queue = _queue;
    if (queue == null) return;
    state = (
      views: [
        for (final b in await queue.batches())
          if (await queue.batchCounts(b.id) case final c?)
            (batch: b, counts: c),
      ],
      stop: await queue.stopped(),
    );
  }

  /// One clip of a batch, with the provider and model it was given: a
  /// provider changed since is not asked in its place.
  Future<void> _work(AiJob job, AiCancel cancel) async {
    final settings = ref.read(aiProviderStateProvider).valueOrNull?.settings;
    final provider = await ref
        .read(aiProviderStateProvider.notifier)
        .provider();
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
}
