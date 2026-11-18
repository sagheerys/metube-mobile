import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/speech/speech_catalog.dart';
import '../../data/speech/speech_files.dart';
import '../../data/speech/speech_settings.dart';
import '../../data/speech/speech_setup.dart';
import '../settings/assistant/assistant_pane.dart' show LinkRowLayout;
import 'speech_words.dart';

/// One model to choose: its name and size, what it is good for, and
/// whether it is on this computer. The row itself is the choice.
class SpeechModelRow extends StatelessWidget {
  const SpeechModelRow({
    super.key,
    required this.model,
    required this.chosen,
    required this.present,
    required this.onChoose,
  });

  final SpeechModel model;
  final bool chosen;
  final bool present;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MTCorners.desktop.field),
      side: BorderSide(color: chosen ? p.accent : p.line),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.xs),
      child: Semantics(
        selected: chosen,
        button: true,
        child: Material(
          color: chosen ? mtSelectedFill(p) : p.card,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onChoose,
            child: Padding(
              padding: const EdgeInsets.all(MTSpace.md),
              child: LinkRowLayout(
                action: present
                    ? Text(
                        l.desktopSpeechDownloaded,
                        style: text.labelMedium?.copyWith(color: p.ink2),
                      )
                    : MTLinkButton(
                        label: l.desktopSpeechDownload,
                        icon: MTIcons.download,
                        onPressed: onChoose,
                      ),
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mtMetaLine([
                            speechModelName(l, model),
                            mtFormatSize(model.file.size),
                          ]),
                          style: text.bodyLarge?.copyWith(color: p.ink),
                        ),
                        const SizedBox(height: MTSpace.xxs),
                        Text(
                          speechModelHint(l, model),
                          style: text.labelSmall?.copyWith(color: p.ink3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A model on its way: how much has come, and that a cut download picks
/// up where it stopped.
class SpeechFetchBox extends ConsumerWidget {
  const SpeechFetchBox({super.key, required this.fetching});

  final SpeechFetching fetching;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final total = fetching.total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.desktopSpeechFetching(
              speechModelName(l, fetching.model),
              mtFormatSize(fetching.received),
              mtFormatSize(total),
            ),
            style: text.bodyMedium?.copyWith(color: p.ink),
          ),
          const SizedBox(height: MTSpace.xs),
          MTProgressBar(value: total == 0 ? 0 : fetching.received / total),
          const SizedBox(height: MTSpace.xs),
          LinkRowLayout(
            action: MTLinkButton(
              label: l.cancel,
              onPressed: ref.read(speechSetupProvider.notifier).cancel,
            ),
            children: [
              Expanded(
                child: Text(
                  l.desktopSpeechFetchNote,
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The chosen model in place: its measured pace here, where it is kept,
/// its size, and deleting it.
class SpeechModelPlace extends ConsumerWidget {
  const SpeechModelPlace({super.key, required this.model});

  final SpeechModel model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final pace = ref.watch(speechSettingsProvider).paceOf(model);
    final files = ref.watch(speechFilesProvider);
    final small = text.labelSmall?.copyWith(color: p.ink3);
    final tenMinutes = pace.estimate(const Duration(minutes: 10));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tenMinutes == null
              ? l.desktopSpeechPaceNone
              : l.desktopSpeechPace(speechAbout(l, tenMinutes)),
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        if (files != null) ...[
          const SizedBox(height: MTSpace.sm),
          LinkRowLayout(
            action: MTLinkButton(
              label: l.desktopSpeechDeleteModel,
              icon: MTIcons.trash,
              danger: true,
              onPressed: () => unawaited(_delete(context, ref)),
            ),
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.desktopSpeechPlace, style: small),
                    Text(
                      mtMetaLine([
                        mtLtrRun(files.modelsDir.path),
                        mtFormatSize(files.sizeOnDisk()),
                      ]),
                      style: text.labelMedium?.copyWith(color: p.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = context.mtl;
    final sure = await showMTConfirm(
      context,
      title: l.desktopSpeechDeleteTitle(speechModelName(l, model)),
      message: l.desktopSpeechDeleteMessage(mtFormatSize(model.file.size)),
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!sure) return;
    await ref.read(speechSetupProvider.notifier).remove(model);
  }
}
