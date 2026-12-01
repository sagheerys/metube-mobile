import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'ai_ends.dart';
import '../screen/screen_data.dart' show summaryScreenForProvider;
import 'card_data.dart';
import 'privacy_data.dart';
import 'results_sync.dart';
import 'provider_data.dart';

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
  /// The jobs a privacy switch stopped, and which: they end saying so,
  /// not as if nothing had been asked.
  final _heldBy = <String, AiBlockedBy>{};

  @override
  Map<String, CardJob> build() {
    // A privacy switch stops a summary now, not when it ends: what it
    // would send next must not leave. "Local only" changes nothing for a
    // provider that is at home already.
    ref
      ..listen(aiOffProvider, (_, off) {
        if (off) holdAll(AiBlockedBy.aiOff);
      })
      ..listen(
        aiProviderStateProvider.select((s) {
          final settings = s.valueOrNull?.settings;
          return settings != null && settings.localOnly && !settings.local;
        }),
        (was, now) {
          if (now && !(was ?? false)) holdAll(AiBlockedBy.localOnly);
        },
      );
    return const {};
  }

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
    final started = DateTime.now();
    try {
      final maker = await cardMakerFor(ref);
      if (maker == null) {
        throw AiFailure(
          AiFailureKind.blockedBySetting,
          blockedBy: AiBlockedBy.aiOff,
        );
      }
      final language = ref.read(cardLanguageProvider);
      final screen = await ref.read(summaryScreenForProvider(url).future);
      await maker.make(
        clip: clip,
        transcript: transcript,
        screen: screen,
        language: language,
        wishes: await ref.read(summaryWishesProvider.future),
        cancel: cancel,
        replaceEdited: replaceEdited,
        onProgress: (step, steps) {
          if (state[url]?.cancel == cancel) {
            _put(url, CardJob(step: step, steps: steps, cancel: cancel));
          }
        },
      );
      _put(url, null);
      // To the other devices, where it beats a copy they made before.
      await publishResult(ref.read, ArtifactId(ClipCard.kind, url, language));
      _ended(clip, started);
    } on AiFailure catch (f) {
      final by = _heldBy[url];
      _put(url, switch (f.kind) {
        AiFailureKind.cancelled when by != null => CardJob(
          failure: AiFailure(AiFailureKind.blockedBySetting, blockedBy: by),
        ),
        AiFailureKind.cancelled => null,
        _ => CardJob(failure: f),
      });
      _ended(
        clip,
        started,
        f,
        () => unawaited(start(clip, transcript, replaceEdited: replaceEdited)),
      );
    } finally {
      _heldBy.remove(url);
      _changed(url);
    }
  }

  void _ended(
    CardClip clip,
    DateTime started, [
    AiFailure? failure,
    void Function()? again,
  ]) => ref
      .read(aiEndsProvider.notifier)
      .report(
        AiWork.summary,
        canonicalUrl: clip.canonicalUrl,
        title: clip.title,
        started: started,
        failure: failure,
        again: again,
      );

  void cancel(String url) => state[url]?.cancel?.cancel();

  /// Stops every card being made, each to say [by] stopped it.
  void holdAll(AiBlockedBy by) {
    for (final e in state.entries) {
      if (!e.value.busy) continue;
      _heldBy[e.key] = by;
      e.value.cancel?.cancel();
    }
  }

  /// [url]'s clip was deleted: its card stops being made, and what was
  /// on its way is not kept.
  void forget(String url) {
    state[url]?.cancel?.cancel();
    _put(url, null);
  }

  /// Forgets a failure, back to the offer to summarise.
  void dismiss(String url) => _put(url, null);

  void _changed(String url) => ref
    ..invalidate(clipCardProvider(url))
    ..invalidate(cardUrlsProvider)
    ..invalidate(aiUsageProvider)
    ..invalidate(aiSentProvider)
    ..invalidate(aiMadeProvider);
}
