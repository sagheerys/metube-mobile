import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import '../library/library_providers.dart';
import 'ai_ends.dart';
import 'auto_tag_one.dart';
import 'card_jobs.dart';
import 'hear_jobs.dart';
import 'translate_jobs.dart';

/// Where a piece of work in "Processing" stands.
enum ProcessingPhase { running, done, failed }

/// One line of "Processing": the work, its clip, and how far it is.
final class ProcessingRow {
  const ProcessingRow({
    required this.work,
    required this.canonicalUrl,
    required this.title,
    required this.phase,
    this.progress,
    this.done = 0,
    this.total = 0,
    this.step = 1,
    this.steps = 1,
    this.language,
    this.failure,
    this.waiting = false,
    this.again,
  });

  final AiWork work;
  final String canonicalUrl;
  final String title;
  final ProcessingPhase phase;

  /// From 0 to 1, or null when the work cannot say.
  final double? progress;

  /// A translation's lines, done of all.
  final int done;
  final int total;

  /// A summary's part, of all, for a model that takes a long text in parts.
  final int step;
  final int steps;

  /// The language a translation goes into.
  final String? language;
  final AiFailure? failure;

  /// A hearing whose turn has not come: one clip is heard at a time.
  final bool waiting;

  /// The same work asked again, on a line that failed for a reason that
  /// may have passed.
  final void Function()? again;

  bool get running => phase == ProcessingPhase.running;
}

/// **What "Processing" shows**: the AI work under way on this phone, then
/// what ended since "Clear finished", the newest first. A clip being
/// worked on again shows once, as running.
final processingRowsProvider = Provider<List<ProcessingRow>>((ref) {
  final items = ref.watch(libraryItemsProvider).valueOrNull ?? const [];
  final titles = {for (final i in items) i.canonicalUrl: i.title};
  String title(String url) => titles[url] ?? url;
  final running = <ProcessingRow>[
    for (final MapEntry(key: url, value: job)
        in ref.watch(translateJobsProvider).entries)
      if (job.busy)
        ProcessingRow(
          work: AiWork.translate,
          canonicalUrl: url,
          title: title(url),
          phase: ProcessingPhase.running,
          progress: job.total == 0 ? null : job.done / job.total,
          done: job.done,
          total: job.total,
          language: job.to,
        ),
    for (final MapEntry(key: url, value: job)
        in ref.watch(hearJobsProvider).entries)
      if (job.busy)
        ProcessingRow(
          work: AiWork.hear,
          canonicalUrl: url,
          title: title(url),
          phase: ProcessingPhase.running,
          // Still and empty while it waits: a moving strip would say it
          // had started.
          progress: job.waiting ? 0 : job.percent / 100,
          waiting: job.waiting,
        ),
    for (final MapEntry(key: url, value: job)
        in ref.watch(cardJobsProvider).entries)
      if (job.busy)
        ProcessingRow(
          work: AiWork.summary,
          canonicalUrl: url,
          title: title(url),
          phase: ProcessingPhase.running,
          step: job.step,
          steps: job.steps,
        ),
    for (final url in ref.watch(autoTagOneProvider).busy)
      ProcessingRow(
        work: AiWork.tags,
        canonicalUrl: url,
        title: title(url),
        phase: ProcessingPhase.running,
      ),
  ];
  final busy = {for (final r in running) (r.work, r.canonicalUrl)};
  final done = ref.read(aiDoneProvider.notifier);
  return [
    ...running,
    for (final end in ref.watch(aiDoneProvider))
      if (!busy.contains((end.work, end.canonicalUrl)))
        ProcessingRow(
          work: end.work,
          canonicalUrl: end.canonicalUrl,
          title: titles[end.canonicalUrl] ?? end.title,
          phase: end.failure == null
              ? ProcessingPhase.done
              : ProcessingPhase.failed,
          language: end.language,
          failure: end.failure,
          again: done.againFor(end),
        ),
  ];
});
