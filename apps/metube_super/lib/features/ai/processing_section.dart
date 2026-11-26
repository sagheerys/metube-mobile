import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'ai_ends.dart';
import 'ai_failure_text.dart';
import 'ai_notices.dart';
import 'card_jobs.dart';
import 'hear_jobs.dart';
import 'processing_rows.dart';
import 'translate_jobs.dart';

/// **"Processing"**, under the downloads in their sheet: the AI work under
/// way with a cross to stop it, and what ended, kept with "Open" (or
/// "Retry", for what failed) until "Clear finished". Nothing at all while
/// there is none.
class ProcessingSection extends ConsumerWidget {
  const ProcessingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(processingRowsProvider);
    if (rows.isEmpty) return const SizedBox.shrink();
    final l = context.mtl;
    final ended = rows.any((r) => !r.running);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: MTSectionHeader(
                title: l.processingSection,
                trailing: '${rows.length}',
              ),
            ),
            if (ended)
              TextButton(
                onPressed: () => ref.read(aiDoneProvider.notifier).clear(),
                child: Text(l.desktopClearFinished),
              ),
          ],
        ),
        const SizedBox(height: MTSpace.sm),
        for (final row in rows) ...[
          MTDownloadProgressCard(
            key: ValueKey('${row.work.name}-${row.canonicalUrl}'),
            title: row.title,
            thumbnail: ProcessingKind(work: row.work),
            statusText: processingStatus(l, row),
            // A finished line stands full and still: with no measure the
            // card would run its film strip for as long as it stays.
            progress: row.running ? row.progress : 1,
            isError: row.phase == ProcessingPhase.failed,
            done: row.phase == ProcessingPhase.done,
            onCancel: row.running ? _stop(ref, row) : null,
          ),
          if (row.again case final again? when !row.running)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              // In place: the line turns to the work under way again.
              child: TextButton(onPressed: again, child: Text(l.retry)),
            )
          else if (!row.running)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () {
                  // The clip opens on the result, or where a failure
                  // held back by a setting is mended; the sheet goes
                  // first.
                  openAiNotice(
                    ref,
                    aiNoticePayload((
                      work: row.work,
                      canonicalUrl: row.canonicalUrl,
                      title: row.title,
                      took: Duration.zero,
                      failure: row.failure,
                      language: row.language,
                    )),
                  );
                  Navigator.pop(context);
                },
                child: Text(l.processingOpen),
              ),
            ),
          const SizedBox(height: MTSpace.xs),
        ],
        const SizedBox(height: MTSpace.md),
      ],
    );
  }

  /// The cross on a running line: the job's own stop, which keeps what
  /// it finished. Tags have none: one clip's are a single short request.
  VoidCallback? _stop(WidgetRef ref, ProcessingRow row) => switch (row.work) {
    AiWork.translate =>
      () => ref.read(translateJobsProvider.notifier).cancel(row.canonicalUrl),
    AiWork.hear =>
      () => ref.read(hearJobsProvider.notifier).cancel(row.canonicalUrl),
    AiWork.summary =>
      () => ref.read(cardJobsProvider.notifier).cancel(row.canonicalUrl),
    AiWork.tags => null,
  };
}

/// What a line says: what is being done and how far, what came of it, or
/// why it stopped.
String processingStatus(MTLocalizations l, ProcessingRow row) {
  final language = mtName(mtSpokenLanguageName(row.language ?? ''));
  if (row.failure case final f?) {
    final reason = aiFailureText(l, f);
    return switch (row.work) {
      AiWork.translate => l.processingTranslateFailed(reason),
      AiWork.hear => l.processingHearFailed(reason),
      AiWork.summary => l.processingSummaryFailed(reason),
      AiWork.tags => l.processingTagsFailed(reason),
    };
  }
  if (!row.running) {
    return switch (row.work) {
      AiWork.translate => l.processingTranslated,
      AiWork.hear => l.processingHeard,
      AiWork.summary => l.processingSummarised,
      AiWork.tags => l.processingTagged,
    };
  }
  return switch (row.work) {
    AiWork.translate when row.total > 0 => l.processingTranslating(
      language,
      row.done,
      row.total,
    ),
    AiWork.translate => l.processingTranslatingStart(language),
    AiWork.hear when row.waiting => l.processingWaiting,
    AiWork.hear => l.processingHearing,
    AiWork.summary when row.steps > 1 => l.processingSummarisingPart(
      row.step,
      row.steps,
    ),
    AiWork.summary => l.processingSummarising,
    AiWork.tags => l.processingTagging,
  };
}

/// The kind of work where a download shows its cover: a round mark in the
/// action colour, so a line of processing is told from a download's at a
/// glance.
class ProcessingKind extends StatelessWidget {
  const ProcessingKind({super.key, required this.work});

  final AiWork work;

  static const _size = 36.0;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Center(
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
        child: Center(
          child: MTIcon(
            switch (work) {
              AiWork.translate => MTIcons.translate,
              AiWork.hear => MTIcons.mic,
              AiWork.summary => MTIcons.summary,
              AiWork.tags => MTIcons.tags,
            },
            size: 18,
            color: p.onAccent,
          ),
        ),
      ),
    );
  }
}
