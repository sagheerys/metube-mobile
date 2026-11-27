import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/transcripts_state.dart';
import 'ai_failure_text.dart';
import 'hear_data.dart';
import 'hear_phone_row.dart';
import 'phone_speech.dart';
import 'provider_dialogs.dart' show askText;
import 'provider_parts.dart';
import 'provider_sheets.dart' show KeyAction, pickKeyAction;

/// "Clips with no text" on the provider page: the switch for the
/// "Translate" button, and the key that hears, apart from the provider
/// above it. Shown with no provider set up too: hearing needs none.
class HearCard extends ConsumerWidget {
  const HearCard({super.key});

  Future<void> _enterKey(BuildContext context, WidgetRef ref) async {
    final l = context.mtl;
    final typed = await askText(
      context,
      title: l.hearWhoNone,
      note: l.hearKeyNote,
      secret: true,
    );
    final secret = AiSecret(typed ?? '');
    if (secret.isEmpty) return;
    try {
      await ref.read(hearKeyProvider.notifier).save(secret);
    } on AiFailure catch (f) {
      if (!context.mounted) return;
      showMTNotice(
        context,
        kind: MTNoticeKind.failed,
        message: f.kind == AiFailureKind.keyRejected
            ? l.hearKeyRejected
            : aiFailureText(l, f),
      );
    }
  }

  Future<void> _keyActions(BuildContext context, WidgetRef ref) async {
    final action = await pickKeyAction(context);
    if (!context.mounted) return;
    switch (action) {
      case KeyAction.replace:
        await _enterKey(context, ref);
      case KeyAction.delete:
        await ref.read(hearKeyProvider.notifier).delete();
      case null:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final on = ref.watch(hearOnProvider).valueOrNull ?? false;
    final key = ref.watch(hearKeyProvider).valueOrNull;
    final texts = ref.watch(transcriptsEnabledProvider).valueOrNull ?? false;
    void toggle(bool v) => unawaited(ref.read(hearOnProvider.notifier).set(v));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProviderCard(
          title: l.hearGroup,
          children: [
            MTSettingFlash(
              id: 'hear.on',
              child: ProviderRow(
                title: l.hearSwitch,
                hint: texts ? l.hearSwitchHint : l.hearNeedsTranscripts,
                hintColor: texts ? null : p.err,
                trailing: Switch(value: on, onChanged: toggle),
                onTap: () => toggle(!on),
              ),
            ),
            MTSettingFlash(
              id: 'hear.who',
              child: ProviderRow(
                title: l.hearWho,
                value: key == null
                    ? l.hearWhoNone
                    : key.shared
                    ? l.hearWhoShared
                    : l.hearWhoReady,
                hint: key == null ? null : mtLtrRun(key.model),
                onTap: () => unawaited(
                  key == null || key.shared
                      ? _enterKey(context, ref)
                      : _keyActions(context, ref),
                ),
              ),
            ),
            const HearPhoneRow(),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: MTSpace.md),
          child: Text(
            // The phone's sentence only where its row shows.
            [
              l.hearPrivacy,
              if (ref.watch(phoneSpeechSupportedProvider).valueOrNull ?? false)
                l.hearPrivacyPhone,
            ].join(' '),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: p.ink3),
          ),
        ),
      ],
    );
  }
}
