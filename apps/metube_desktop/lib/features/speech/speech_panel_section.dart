import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/speech/speech_engine.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_task.dart';
import '../../shell/section_header.dart';
import '../downloads/panel_line.dart';
import 'speech_open.dart';
import 'speech_words.dart';

/// Transcription in the downloads panel: a section of its own under the
/// downloads, since those happen on the server and this on this computer.
/// Each line carries the transcript icon. A finished one opens its clip
/// playing, with the transcript in front; one under way is not opened by a
/// click, since playing would only hold it.
class SpeechPanelSection extends ConsumerWidget {
  const SpeechPanelSection({super.key, this.heading = true});

  /// Its own heading; off under "Processing", which heads it.
  final bool heading;

  /// Whether the section has anything to show, for the panel's "nothing
  /// here" line and its "clear finished".
  static ({bool any, bool finished}) shown(SpeechQueueState queue) => (
    any: queue.tasks.isNotEmpty || queue.finished.isNotEmpty,
    finished: queue.finished.isNotEmpty,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final queue = ref.watch(speechQueueProvider);
    if (!shown(queue).any) return const SizedBox.shrink();
    final notifier = ref.read(speechQueueProvider.notifier);
    final held = ref.watch(speechPlaybackProvider).valueOrNull ?? false;
    final router = GoRouter.of(context);
    void open(String url) {
      Navigator.of(context).maybePop();
      unawaited(playWithTranscript(ref, router, url));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading) EmberSectionHeader(title: l.desktopSpeechTitle),
        for (final task in queue.tasks)
          PanelLine(
            title: task.title,
            icon: MTIcons.transcript,
            status: switch (task.phase) {
              SpeechTaskPhase.running => speechRunningText(l, task, held: held),
              SpeechTaskPhase.waiting => l.desktopSpeechWaiting,
              SpeechTaskPhase.failed => speechFailureText(
                l,
                task.failure ?? SpeechFailure.crashed,
              ),
            },
            error: task.phase == SpeechTaskPhase.failed,
            progress: task.phase == SpeechTaskPhase.running && !held
                ? (task.percent ?? 0) / 100
                : null,
            actions: [
              if (task.phase == SpeechTaskPhase.failed)
                MTLinkButton(
                  label: l.retry,
                  onPressed: () => unawaited(notifier.retry(task.canonicalUrl)),
                ),
            ],
            onClose: () => unawaited(notifier.cancel(task.canonicalUrl)),
          ),
        for (final done in queue.finished)
          PanelLine(
            title: done.title,
            icon: MTIcons.transcript,
            status: done.silent
                ? l.desktopSpeechSilentTitle
                : l.desktopSpeechDone,
            done: !done.silent,
            onTap: () => open(done.canonicalUrl),
          ),
      ],
    );
  }
}
