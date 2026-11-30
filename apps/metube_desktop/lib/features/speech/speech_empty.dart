import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart' show hearingModelName;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/speech/speech_engine.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_settings.dart';
import '../../data/speech/speech_setup.dart';
import '../../data/speech/speech_task.dart';
import '../../router.dart';
import '../clip/transcript_actions.dart';
import '../screen/screen_action.dart';
import '../stats/stats_page.dart' show westernDigits;
import 'speech_words.dart';

/// What the transcript tab shows for a clip with no text: what can be
/// done about it, rather than "no transcript" alone. Its speech can be
/// written down here; one being written shows how far it is; one found
/// silent says so, a result and not a fault.
class SpeechEmpty extends ConsumerWidget {
  const SpeechEmpty({
    super.key,
    required this.canonicalUrl,
    this.duration,
    this.screenOffer = true,
  });

  final String canonicalUrl;

  /// The offer to read the screen under it; off beside a screen already
  /// read.
  final bool screenOffer;

  /// The clip's length, for the expected wait; unknown, none is shown.
  final Duration? duration;

  /// Under whatever the speech shows, the offer to read the screen: a
  /// clip with no speech (slides under music) is the one it helps most.
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      RefetchOffer(canonicalUrl: canonicalUrl),
      _speech(context, ref),
      if (screenOffer) ...[
        const SizedBox(height: MTSpace.md),
        ScreenAction(canonicalUrl: canonicalUrl),
      ],
    ],
  );

  Widget _speech(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final queue = ref.watch(speechQueueProvider);
    final notifier = ref.read(speechQueueProvider.notifier);
    final task = queue.taskOf(canonicalUrl);
    if (task != null) {
      final failed = task.phase == SpeechTaskPhase.failed;
      return MTEmptyFrame(
        title: failed ? l.desktopSpeechFailedTitle : l.desktopSpeechBusy,
        message: switch (task.phase) {
          SpeechTaskPhase.running => speechRunningText(
            l,
            task,
            held: ref.watch(speechPlaybackProvider).valueOrNull ?? false,
          ),
          SpeechTaskPhase.waiting => l.desktopSpeechQueued,
          SpeechTaskPhase.failed => speechFailureText(
            l,
            task.failure ?? SpeechFailure.crashed,
          ),
        },
        actionLabel: failed ? l.retry : l.cancel,
        actionIcon: failed ? MTIcons.refresh : null,
        onAction: () => unawaited(
          failed ? notifier.retry(canonicalUrl) : notifier.cancel(canonicalUrl),
        ),
      );
    }
    if (queue.silent.contains(canonicalUrl)) {
      return MTEmptyFrame(
        title: l.desktopSpeechSilentTitle,
        message: l.desktopSpeechSilentMessage,
      );
    }
    final settings = ref.watch(speechSettingsProvider);
    final eta = switch (duration) {
      final d? => settings.paceOf(settings.model).estimate(d),
      null => null,
    };
    final p = MTThemeX.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MTEmptyFrame(
          title: l.desktopNoTranscriptTitle,
          message: l.desktopSpeechNoTranscriptMessage,
        ),
        const SizedBox(height: MTSpace.md),
        FilledButton.icon(
          icon: MTIcon(MTIcons.mic, size: 16, color: p.onAccent),
          label: Text(l.desktopSpeechGo),
          onPressed: () => unawaited(_go(context, ref)),
        ),
        if (eta != null) ...[
          const SizedBox(height: MTSpace.xs),
          Text(
            l.desktopSpeechEta(speechAbout(l, eta)),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: p.ink3),
          ),
        ],
      ],
    );
  }

  /// Queues the clip when transcription is ready; otherwise opens its
  /// settings page, where turning it on fetches the model.
  Future<void> _go(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(speechSettingsProvider);
    final ready =
        settings.on &&
        ref.read(speechModelsHereProvider).contains(settings.model);
    if (!ready) {
      context.go(EmberSettingsPane.speech.route);
      return;
    }
    final items = await ref.read(libraryItemsProvider.future);
    final item = items.where((i) => i.canonicalUrl == canonicalUrl).firstOrNull;
    if (item == null) return;
    await ref.read(speechQueueProvider.notifier).add(item);
  }
}

/// The line under a machine transcript: which model wrote it, and when;
/// for a translation, from which language too.
String? speechSourceLine(BuildContext context, Transcript t) {
  if (!t.machineMade) return null;
  final l = context.mtl;
  final local = t.fetchedAt.toLocal();
  final loc = MaterialLocalizations.of(context);
  final day = local.year == DateTime.now().year
      ? loc.formatShortMonthDay(local)
      : loc.formatShortDate(local);
  // Heard by a model on a phone and synced here: its times were asked for,
  // not measured, and the reader is told so.
  if (t.approxTiming) {
    final model = mtLtrRun(hearingModelName(t.model));
    final date = westernDigits(day);
    return mtMetaLine([
      t.source == Transcript.translation
          ? l.hearSourceTranslated(model, date)
          : l.hearSourceSaid(model, date),
      l.transcriptApproxTiming,
    ]);
  }
  if (t.source == Transcript.assistant) {
    return l.assistantTranslationSourceLine(
      mtLtrRun(t.model ?? ''),
      mtSpokenLanguageName(t.from ?? ''),
      westernDigits(day),
    );
  }
  if (t.source == Transcript.translation) {
    return l.translateSourceLine(
      mtSpokenLanguageName(t.from ?? ''),
      t.model ?? '',
      westernDigits(day),
    );
  }
  // A phone's model is a Latin name: kept left-to-right on its own, or in
  // Arabic it pulls the date's digits across it.
  final name = speechModelNameOf(l, t.model);
  return l.desktopSpeechSourceLine(
    isOwnSpeechModel(t.model) ? name : mtLtrRun(name),
    westernDigits(day),
  );
}
