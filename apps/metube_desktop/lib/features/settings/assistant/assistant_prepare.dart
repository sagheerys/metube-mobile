import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/library_data.dart';
import '../../../data/link/link_settings.dart';
import '../../../data/link/prepare_worker.dart';
import '../../../data/speech/speech_settings.dart';
import '../../../data/speech/speech_setup.dart';
import '../../palette/palette_rows.dart' show PaletteCover;
import '../simple_panes.dart';
import 'assistant_pane.dart' show LinkHeading, LinkRowLayout;

/// "Allow preparing clips and seeing their frames": the third switch of
/// the page, between reading and saving. Turning it on asks first, in a
/// dialog that says what the assistant does, sees and does not see.
class PrepareSwitch extends ConsumerWidget {
  const PrepareSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final on = ref.watch(linkSettingsProvider.select((s) => s.prepare));
    final speech = ref.watch(speechSettingsProvider);
    final speechReady =
        speech.on && ref.watch(speechModelsHereProvider).contains(speech.model);
    Widget note(String s) => Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.xs),
      child: Text(s, style: text.labelSmall?.copyWith(color: p.ink3)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          title: l.desktopAssistantPrepare,
          hint: on ? l.desktopAssistantPrepareOn : l.desktopAssistantPrepareOff,
          value: on,
          onChanged: (value) async {
            final settings = ref.read(linkSettingsProvider.notifier);
            if (!value) return settings.setPrepare(false);
            if (await _confirm(context)) await settings.setPrepare(true);
          },
        ),
        if (on) ...[
          note(l.desktopAssistantPrepareOpen),
          note(l.desktopAssistantPrepareLimit),
          if (!speechReady)
            LinkRowLayout(
              action: MTLinkButton(
                label: l.desktopSpeechTitle,
                onPressed: () => context.go('/settings/speech'),
              ),
              children: [
                MTIcon(MTIcons.alert, size: 14, color: p.accentInk),
                const SizedBox(width: MTSpace.sm),
                Expanded(
                  child: Text(
                    l.desktopAssistantPrepareNoSpeech,
                    style: text.labelSmall?.copyWith(color: p.ink2),
                  ),
                ),
              ],
            ),
        ],
      ],
    );
  }

  static Future<bool> _confirm(BuildContext context) {
    final l = context.mtl;
    return showMTConfirm(
      context,
      title: l.desktopAssistantPrepare,
      message: l.desktopAssistantPrepareLimit,
      confirmLabel: l.desktopAssistantPrepareAllow,
      cancelLabel: l.cancel,
      preview: _Disclosure(
        rows: [
          (l.desktopAssistantPrepareDoes, l.desktopAssistantPrepareDoesText),
          (l.desktopAssistantPrepareSees, l.desktopAssistantPrepareSeesText),
          (
            l.desktopAssistantPrepareNotSees,
            l.desktopAssistantPrepareNotSeesText,
          ),
          (l.desktopAssistantPrepareCost, l.desktopAssistantPrepareCostText),
          (l.desktopAssistantPrepareWhen, l.desktopAssistantPrepareWhenText),
          (
            l.desktopAssistantPrepareFrames,
            l.desktopAssistantPrepareFramesText,
          ),
        ],
      ),
    );
  }
}

/// The dialog's rows: what it does, sees, does not see, costs, when it
/// works, and where the frames go.
class _Disclosure extends StatelessWidget {
  const _Disclosure({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (label, body)) in rows.indexed) ...[
          if (i > 0) Divider(height: MTSpace.md, color: p.line),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  label,
                  style: text.labelMedium?.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(width: MTSpace.sm),
              Expanded(
                child: Text(
                  body,
                  style: text.bodySmall?.copyWith(color: p.ink2),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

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
    if (jobs.isEmpty) return const SizedBox.shrink();
    final items = {
      for (final i
          in ref.watch(libraryItemsProvider).valueOrNull ??
              const <LibraryItem>[])
        clipIdFor(i.canonicalUrl): i,
    };
    final worker = ref.read(prepareWorkerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(
          l.desktopAssistantPrepared,
          trailing: MTLinkButton(
            label: l.desktopAssistantPreparedErase,
            icon: MTIcons.trash,
            danger: true,
            onPressed: () => unawaited(worker.eraseFrames()),
          ),
        ),
        const SizedBox(height: MTSpace.xs),
        for (final job in jobs)
          _PreparedRow(
            job: job,
            item: items[job.clip],
            onStop: () => worker.stop(job.clip),
            onRetry: () => worker.retry(job.clip),
          ),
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
  });

  final PrepareStatus job;
  final LibraryItem? item;
  final VoidCallback onStop;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final busy =
        job.state == PrepareState.working || job.state == PrepareState.waiting;
    final failed = job.state == PrepareState.failed;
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
                  item?.title ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
    _ => l.desktopAssistantPreparedStepFrames,
  }, job.percent),
  PrepareState.ready => mtMetaLine([
    l.desktopAssistantPreparedReady,
    if (job.frames.isEmpty)
      l.desktopAssistantPreparedSoundOnly
    else ...[
      l.desktopAssistantPreparedFrameCount(job.frames.length),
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
