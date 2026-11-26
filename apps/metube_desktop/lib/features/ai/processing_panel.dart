import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/ai_ends.dart';
import '../../data/ai/batch_jobs.dart';
import '../../data/ai/batch_plan.dart';
import '../../data/ai/card_jobs.dart';
import '../../data/ai/translate_jobs.dart';
import '../../data/library_data.dart';
import '../../data/speech/speech_queue.dart';
import '../../router.dart';
import '../../shell/right_panel.dart';
import '../../shell/section_header.dart';
import '../downloads/panel_line.dart';
import '../speech/speech_open.dart';
import '../speech/speech_panel_section.dart';
import 'ai_failure_text.dart';
import 'batch/batch_dialog.dart';

/// Whether any AI work runs on this computer now, transcription with it:
/// a still dot on the downloads button, whose arrow moves for downloads
/// alone.
final processingRunningProvider = Provider<bool>((ref) {
  bool busy(Iterable<bool> jobs) => jobs.any((b) => b);
  return busy([
        for (final j in ref.watch(translateJobsProvider).values) j.busy,
        for (final j in ref.watch(cardJobsProvider).values) j.busy,
        for (final v in ref.watch(batchJobsProvider).views) !v.counts.finished,
      ]) ||
      ref.watch(speechQueueProvider).tasks.isNotEmpty;
});

/// **"Processing"** in the downloads panel: what this computer does with
/// AI under one heading (batches, translations, summaries, then the
/// transcription lines as they were), with a cross to stop what runs and
/// what ended kept until "Clear finished".
class ProcessingPanelSection extends ConsumerWidget {
  const ProcessingPanelSection({super.key});

  /// Whether the section has anything to show, and anything finished, for
  /// the panel's "nothing here" line and its "clear finished".
  static ({bool any, bool finished}) shown(WidgetRef ref) {
    final speech = SpeechPanelSection.shown(ref.watch(speechQueueProvider));
    final ai = _aiShown(ref);
    return (
      any: speech.any || ai.any,
      finished: speech.finished || ai.finished,
    );
  }

  static ({bool any, bool finished}) _aiShown(WidgetRef ref) {
    final done = ref.watch(aiDoneProvider).isNotEmpty;
    final batches = ref.watch(batchJobsProvider).views;
    final running =
        ref.watch(translateJobsProvider).values.any((j) => j.busy) ||
        ref.watch(cardJobsProvider).values.any((j) => j.busy);
    return (any: done || running || batches.isNotEmpty, finished: done);
  }

  /// Hides what ended; nothing is deleted.
  static void clearFinished(WidgetRef ref) {
    ref.read(speechQueueProvider.notifier).clearFinished();
    ref.read(aiDoneProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!shown(ref).any) return const SizedBox.shrink();
    final l = context.mtl;
    final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
    final titles = {for (final i in items) i.canonicalUrl: i.title};
    final translations = ref.watch(translateJobsProvider);
    final cards = ref.watch(cardJobsProvider);
    final batches = ref.watch(batchJobsProvider).views;
    final router = GoRouter.of(context);
    final busy = {
      for (final e in translations.entries)
        if (e.value.busy) (AiWork.translate, e.key),
      for (final e in cards.entries)
        if (e.value.busy) (AiWork.summary, e.key),
    };
    void open(AiWork work, String url) {
      Navigator.of(context).maybePop();
      switch (work) {
        case AiWork.translate:
          unawaited(playWithTranscript(ref, router, url));
        case AiWork.summary:
          router.go(EmberRoutes.item(url));
          ref.read(panelTabRequestProvider.notifier).state = PanelTabRequest(
            PanelTab.summary,
          );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmberSectionHeader(title: l.processingSection),
        for (final v in batches)
          PanelLine(
            title: batchWhereName(l, (
              scope: v.batch.scope,
              label: v.batch.label,
            )),
            icon: v.batch.task == BatchTask.summary.job
                ? MTIcons.summary
                : MTIcons.translate,
            status: v.counts.finished
                ? l.batchDone(v.counts.done, v.counts.total)
                : v.batch.task == BatchTask.summary.job
                ? l.batchLineSummary(v.counts.done, v.counts.total)
                : l.batchLineTranslate(v.counts.done, v.counts.total),
            done: v.counts.finished,
            progress: v.counts.finished || v.counts.total == 0
                ? null
                : v.counts.done / v.counts.total,
            onClose: () => unawaited(
              v.counts.finished
                  ? ref.read(batchJobsProvider.notifier).dismiss(v.batch.id)
                  : ref.read(batchJobsProvider.notifier).stop(v.batch.id),
            ),
          ),
        for (final MapEntry(key: url, value: job) in translations.entries)
          if (job.busy)
            PanelLine(
              title: titles[url] ?? url,
              icon: MTIcons.translate,
              status: job.total == 0
                  ? l.processingTranslatingStart(_language(job.to))
                  : l.processingTranslating(
                      _language(job.to),
                      job.done,
                      job.total,
                    ),
              progress: job.total == 0 ? null : job.done / job.total,
              onClose: () =>
                  ref.read(translateJobsProvider.notifier).cancel(url),
            ),
        for (final MapEntry(key: url, value: job) in cards.entries)
          if (job.busy)
            PanelLine(
              title: titles[url] ?? url,
              icon: MTIcons.summary,
              status: job.steps > 1
                  ? l.processingSummarisingPart(job.step, job.steps)
                  : l.processingSummarising,
              onClose: () => ref.read(cardJobsProvider.notifier).cancel(url),
            ),
        for (final end in ref.watch(aiDoneProvider))
          if (!busy.contains((end.work, end.canonicalUrl)))
            PanelLine(
              title: titles[end.canonicalUrl] ?? end.title,
              icon: end.work == AiWork.translate
                  ? MTIcons.translate
                  : MTIcons.summary,
              status: switch ((end.work, end.failure)) {
                (AiWork.translate, final f?) => l.processingTranslateFailed(
                  aiFailureText(l, f),
                ),
                (AiWork.summary, final f?) => l.processingSummaryFailed(
                  aiFailureText(l, f),
                ),
                (AiWork.translate, null) => l.processingTranslated,
                (AiWork.summary, null) => l.processingSummarised,
              },
              error: end.failure != null,
              done: end.failure == null,
              actions: [
                if (ref.read(aiDoneProvider.notifier).againFor(end)
                    case final again?)
                  MTLinkButton(label: l.retry, onPressed: again),
              ],
              onTap: () => open(end.work, end.canonicalUrl),
            ),
        const SpeechPanelSection(heading: false),
      ],
    );
  }

  static String _language(String code) => mtName(mtSpokenLanguageName(code));
}
