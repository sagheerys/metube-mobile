import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/speech/speech_catalog.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_settings.dart';
import '../../data/speech/speech_setup.dart';
import '../../shell/pill.dart';
import '../settings/appearance_pane.dart' show ChoiceGroup;
import '../settings/assistant/assistant_pane.dart' show LinkBanner, LinkHeading;
import '../settings/simple_panes.dart';
import 'speech_models.dart';
import 'speech_queue_list.dart';

/// "Transcription": speech written down on this computer, for clips whose
/// platform gave no text. In order: what it does, the switch, the model,
/// when clips are done, the queue, and how accurate it is.
class SpeechPane extends ConsumerWidget {
  const SpeechPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(speechSettingsProvider);
    final setup = ref.watch(speechSetupProvider);
    final here = ref.watch(speechModelsHereProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (setup case SpeechSetupFailed(:final model, :final failure))
          LinkBanner(
            message: switch (failure) {
              PinnedDownloadFailure.mismatch => l.desktopSpeechBadFile,
              PinnedDownloadFailure.disk => l.desktopSpeechDiskFull,
              _ => l.desktopSpeechFetchFailed,
            },
            action: l.desktopSpeechAgain,
            icon: MTIcons.refresh,
            onAction: () =>
                unawaited(ref.read(speechSetupProvider.notifier).fetch(model)),
          ),
        Text(
          l.desktopSpeechHint,
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        SwitchLine(
          title: l.desktopSpeechSwitch,
          searchId: 'speech.on',
          hint: settings.on
              ? l.desktopSpeechSwitchOn
              : l.desktopSpeechSwitchOff,
          value: settings.on,
          onChanged: (on) => unawaited(_turn(ref, on)),
        ),
        if (settings.on) ...[
          const SizedBox(height: MTSpace.lg),
          LinkHeading(l.desktopSpeechModel, searchId: 'speech.model'),
          const SizedBox(height: MTSpace.xs),
          for (final m in SpeechModel.values)
            SpeechModelRow(
              model: m,
              chosen: settings.model == m,
              present: here.contains(m),
              onChoose: () => unawaited(_choose(ref, m)),
            ),
          if (setup case SpeechFetching() && final fetching)
            SpeechFetchBox(fetching: fetching),
          if (here.contains(settings.model)) ...[
            const SizedBox(height: MTSpace.sm),
            SpeechModelPlace(model: settings.model),
          ],
          const SizedBox(height: MTSpace.md),
          ChoiceGroup(
            title: l.desktopSpeechWhen,
            searchId: 'speech.when',
            hint: settings.when == SpeechWhen.newClips
                ? l.desktopSpeechWhenNewHint
                : null,
            children: [
              for (final (choice, label) in [
                (SpeechWhen.asked, l.desktopSpeechWhenAsked),
                (SpeechWhen.newClips, l.desktopSpeechWhenNew),
              ])
                EmberPill(
                  label: label,
                  selected: settings.when == choice,
                  onTap: () => unawaited(
                    ref.read(speechSettingsProvider.notifier).setWhen(choice),
                  ),
                ),
            ],
          ),
          const SizedBox(height: MTSpace.md),
          const SpeechQueueList(),
          const SizedBox(height: MTSpace.lg),
          Divider(height: 1, color: p.line),
          const SizedBox(height: MTSpace.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MTIcon(MTIcons.info, size: 14, color: p.ink3),
              const SizedBox(width: MTSpace.sm),
              Expanded(
                child: Text(
                  l.desktopSpeechHonest,
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Turning it on fetches the chosen model if it is not here yet.
  static Future<void> _turn(WidgetRef ref, bool on) async {
    final settings = ref.read(speechSettingsProvider.notifier);
    await settings.setOn(on);
    if (!on) {
      ref.read(speechSetupProvider.notifier).cancel();
      return;
    }
    final model = ref.read(speechSettingsProvider).model;
    if (!ref.read(speechModelsHereProvider).contains(model)) {
      await ref.read(speechSetupProvider.notifier).fetch(model);
    } else {
      unawaited(ref.read(speechQueueProvider.notifier).pump());
    }
  }

  /// A model is chosen by its row; one not here yet is fetched. The other
  /// stays on disk until deleted.
  static Future<void> _choose(WidgetRef ref, SpeechModel m) async {
    await ref.read(speechSettingsProvider.notifier).setModel(m);
    if (!ref.read(speechModelsHereProvider).contains(m)) {
      await ref.read(speechSetupProvider.notifier).fetch(m);
    }
  }
}
