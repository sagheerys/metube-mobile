import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import '../../../data/speech/speech_settings.dart';
import '../../../data/speech/speech_setup.dart';
import '../simple_panes.dart';
import 'assistant_pane.dart' show LinkRowLayout;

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
          searchId: 'link.prepare',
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
          (l.desktopAssistantPrepareKnows, l.desktopAssistantPrepareKnowsText),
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

/// The dialog's rows: what it does, sees, knows of the sound, does not
/// see, costs, when it works, and where the frames go.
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
