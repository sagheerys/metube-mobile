import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'screen_data.dart';

/// "On-screen text" under the transcripts' settings: reading on this
/// phone, off until turned on, and what it reads and keeps to itself.
class ScreenSettings extends ConsumerWidget {
  const ScreenSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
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
        Text(l.screenPhoneNote, style: text.bodySmall?.copyWith(color: p.ink3)),
      ],
    );
  }
}
