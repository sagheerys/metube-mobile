import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/library_data.dart';
import '../../../data/link/look_worker.dart';
import '../../../data/link/prepare_worker.dart';
import '../../../data/link/references_data.dart';
import '../../palette/palette_rows.dart' show PaletteCover;
import 'assistant_pane.dart' show LinkHeading, LinkRowLayout;
import 'assistant_references.dart';
import 'assistant_style_card.dart';

/// "Clips the assistant prepared": what is being prepared, what is ready
/// and until when, and what did not finish and why. Shown once there is
/// one.
class PreparedSection extends ConsumerWidget {
  const PreparedSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final jobs = ref.watch(prepareWorkerProvider).values.toList()
      ..sort((a, b) => b.askedAt.compareTo(a.askedAt));
    final items = {
      for (final i
          in ref.watch(libraryItemsProvider).valueOrNull ??
              const <LibraryItem>[])
        clipIdFor(i.canonicalUrl): i,
    };
    // A request names clips from a folder any program can write to: only
    // those in the user's library are shown, and a style-references
    // request left with fewer than [ReferenceLimits.least] has nothing to
    // compare, so it is not shown.
    final groups = [
      for (final r
          in ref.watch(styleReferencesProvider).valueOrNull ??
              const <StyleReferences>[])
        if (r.clips.where(items.containsKey).length >= ReferenceLimits.least) r,
    ];
    if (jobs.isEmpty && groups.isEmpty) return const SizedBox.shrink();
    final grouped = {for (final r in groups) ...r.clips};
    final byClip = {for (final j in jobs) j.clip: j};
    final worker = ref.read(prepareWorkerProvider.notifier);
    final files = ref.read(prepareFilesProvider);
    Widget row(PrepareStatus job) => _PreparedRow(
      job: job,
      item: items[job.clip],
      onStop: () => worker.stop(job.clip),
      onRetry: () => worker.retry(job.clip),
      onView: () => showStyleCardDialog(
        context,
        files,
        job,
        items[job.clip]?.title ?? '',
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(
          l.desktopAssistantPrepared,
          trailing: MTLinkButton(
            label: l.desktopAssistantPreparedErase,
            icon: MTIcons.trash,
            danger: true,
            // A closer look is frames too.
            onPressed: () {
              unawaited(worker.eraseFrames());
              unawaited(ref.read(lookWorkerProvider.notifier).erase());
              if (files != null) unawaited(files.eraseReferences());
              ref.invalidate(styleReferencesProvider);
            },
          ),
        ),
        const SizedBox(height: MTSpace.xs),
        for (final r in groups)
          ReferencesGroup(
            references: r,
            jobs: byClip,
            items: items,
            files: files,
            row: row,
          ),
        for (final job in jobs)
          if (!grouped.contains(job.clip)) row(job),
        const SizedBox(height: MTSpace.xs),
        Text(
          l.desktopAssistantPreparedNote,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

class _PreparedRow extends StatelessWidget {
  const _PreparedRow({
    required this.job,
    required this.item,
    required this.onStop,
    required this.onRetry,
    required this.onView,
  });

  final PrepareStatus job;
  final LibraryItem? item;
  final VoidCallback onStop;
  final VoidCallback onRetry;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final busy =
        job.state == PrepareState.working || job.state == PrepareState.waiting;
    final failed = job.state == PrepareState.failed;
    // The title reads in its own direction, or an English title ending in
    // "___" shows the underscores first under the Arabic interface.
    final title = item?.title ?? '';
    final (titleDirection, titleAlign) = mtForeignLine(context, title);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      child: LinkRowLayout(
        action: busy
            ? MTLinkButton(
                label: l.desktopAssistantPreparedStop,
                onPressed: onStop,
              )
            : failed && job.failure != PrepareFailure.noSource
            ? MTLinkButton(
                label: l.desktopAssistantPreparedRetry,
                icon: MTIcons.refresh,
                onPressed: onRetry,
              )
            : job.state == PrepareState.ready && job.style == PreparePart.done
            ? MTLinkButton(
                label: l.desktopAssistantPreparedViewCard,
                onPressed: onView,
              )
            : null,
        children: [
          if (item case final item?)
            PaletteCover(item: item)
          else
            const SizedBox(
              width: PaletteCover.width,
              height: PaletteCover.height,
            ),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: titleDirection,
                  textAlign: titleAlign,
                  style: text.bodyMedium?.copyWith(color: p.ink),
                ),
                Text(
                  preparedLine(l, job, DateTime.now().toUtc()),
                  style: text.labelSmall?.copyWith(
                    color: failed ? p.accentInk : p.ink3,
                  ),
                ),
                if (job.state == PrepareState.working) ...[
                  const SizedBox(height: MTSpace.xxs),
                  MTProgressBar(value: job.percent / 100),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The line under a prepared clip's title.
String preparedLine(
  MTLocalizations l,
  PrepareStatus job,
  DateTime now,
) => switch (job.state) {
  PrepareState.waiting => l.desktopAssistantPreparedWaiting,
  PrepareState.working => l.desktopAssistantPreparedWorking(switch (job.step) {
    PrepareStep.screen => l.desktopAssistantPreparedStepScreen,
    PrepareStep.speech => l.desktopAssistantPreparedStepSpeech,
    PrepareStep.style => l.desktopAssistantPreparedStepStyle,
    _ => l.desktopAssistantPreparedStepFrames,
  }, job.percent),
  PrepareState.ready => mtMetaLine([
    l.desktopAssistantPreparedReady,
    if (job.frames.isEmpty)
      l.desktopAssistantPreparedSoundOnly
    else ...[
      l.desktopAssistantPreparedFrameCount(job.frames.length),
      if (job.style == PreparePart.done) l.desktopAssistantPreparedStyleCard,
      if (job.expiresAt case final end?)
        l.desktopAssistantPreparedErasedIn(end.difference(now).inHours),
    ],
  ]),
  PrepareState.failed => l.desktopAssistantPreparedFailed(switch (job.failure) {
    PrepareFailure.noSource => l.desktopAssistantPreparedNoSource,
    PrepareFailure.stopped => l.desktopAssistantPreparedStopped,
    PrepareFailure.closed => l.desktopAssistantPreparedClosed,
    PrepareFailure.tooMany => l.desktopAssistantPreparedTooMany,
    _ => l.desktopAssistantPreparedFetch,
  }),
};
