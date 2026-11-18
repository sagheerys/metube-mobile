import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_task.dart';
import '../../di.dart';
import '../settings/assistant/assistant_pane.dart'
    show LinkHeading, LinkRowLayout;
import 'speech_words.dart';

/// The clips waiting to be transcribed, the one under way first, with the
/// queue's pause beside its heading. A clip that did not finish says why
/// and offers to try again.
class SpeechQueueList extends ConsumerWidget {
  const SpeechQueueList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final queue = ref.watch(speechQueueProvider);
    final notifier = ref.read(speechQueueProvider.notifier);
    final playing = ref.watch(_playingProvider).valueOrNull ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(
          l.desktopSpeechQueue,
          trailing: queue.tasks.isEmpty
              ? null
              : MTLinkButton(
                  label: queue.paused
                      ? l.desktopSpeechResumeQueue
                      : l.desktopSpeechPauseQueue,
                  icon: queue.paused ? MTIcons.play : MTIcons.pause,
                  onPressed: () => unawaited(notifier.setPaused(!queue.paused)),
                ),
        ),
        const SizedBox(height: MTSpace.xs),
        if (queue.tasks.isEmpty)
          Text(
            l.desktopSpeechQueueEmpty,
            style: text.bodySmall?.copyWith(color: p.ink3),
          ),
        for (final task in queue.tasks)
          _TaskRow(
            task: task,
            held: playing && task.phase == SpeechTaskPhase.running,
            onCancel: () => unawaited(notifier.cancel(task.canonicalUrl)),
            onRetry: () => unawaited(notifier.retry(task.canonicalUrl)),
          ),
      ],
    );
  }
}

/// Whether a clip is playing, for the "paused while a clip plays" line.
final _playingProvider = StreamProvider.autoDispose<bool>((ref) {
  final player = ref.watch(playerProvider);
  return player.states.map(playerRunning).distinct();
});

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.held,
    required this.onCancel,
    required this.onRetry,
  });

  final SpeechTask task;
  final bool held;
  final VoidCallback onCancel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final failed = task.phase == SpeechTaskPhase.failed;
    final status = switch (task.phase) {
      SpeechTaskPhase.running when held => l.desktopSpeechHeld,
      SpeechTaskPhase.running => l.desktopSpeechRunning(task.percent ?? 0),
      SpeechTaskPhase.waiting => l.desktopSpeechWaiting,
      SpeechTaskPhase.failed => speechFailureText(
        l,
        task.failure ?? SpeechFailure.crashed,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      // The actions take at most their share and wrap, so a long title at
      // a large text size never pushes them out of the window.
      child: LinkRowLayout(
        action: Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (failed)
              MTLinkButton(
                label: l.retry,
                icon: MTIcons.refresh,
                onPressed: onRetry,
              ),
            MTLinkButton(
              label: task.phase == SpeechTaskPhase.running
                  ? l.cancel
                  : l.remove,
              onPressed: onCancel,
            ),
          ],
        ),
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(color: p.ink),
                ),
                Text(
                  status,
                  style: text.labelSmall?.copyWith(
                    color: failed ? p.err : p.ink3,
                  ),
                ),
                if (task.phase == SpeechTaskPhase.running && !held) ...[
                  const SizedBox(height: MTSpace.xxs),
                  MTProgressBar(value: (task.percent ?? 0) / 100),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
