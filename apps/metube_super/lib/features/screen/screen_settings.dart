import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/hear_data.dart' show hearKeyProvider;
import 'screen_data.dart';
import 'screen_send.dart';

/// "On-screen text" under the transcripts' settings: reading on this
/// phone, and sending the frames to Gemini, each off until turned on and
/// saying what it reads and what it sends. Sending needs the Gemini key
/// "Hear and translate" uses, and says so while there is none.
class ScreenSettings extends ConsumerWidget {
  const ScreenSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final hasKey = ref.watch(hearKeyProvider).valueOrNull != null;
    final sending = ref.watch(screenSendOnProvider).valueOrNull ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: MTSpace.md),
        Text(l.screenSettingsGroup, style: text.titleSmall),
        MTSettingFlash(
          id: 'tr.screen',
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: MTIcon(MTIcons.phone, color: p.ink2),
            title: Text(l.screenPhoneSwitch, style: text.bodyMedium),
            subtitle: Text(l.screenPhoneHint, style: text.bodySmall),
            value: ref.watch(screenOnProvider).valueOrNull ?? false,
            onChanged: (on) =>
                unawaited(ref.read(screenOnProvider.notifier).set(on)),
          ),
        ),
        MTSettingFlash(
          id: 'tr.screenSend',
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: MTIcon(MTIcons.cloud, color: p.ink2),
            title: Text(l.screenSendSwitch, style: text.bodyMedium),
            subtitle: Text(
              hasKey
                  ? l.screenSendHint
                  : '${l.screenSendHint}\n${l.screenSendNoKey}',
              style: text.bodySmall,
            ),
            value: hasKey && sending,
            onChanged: hasKey
                ? (on) =>
                      unawaited(ref.read(screenSendOnProvider.notifier).set(on))
                : null,
          ),
        ),
        Text(l.screenPhoneNote, style: text.bodySmall?.copyWith(color: p.ink3)),
      ],
    );
  }
}
