import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'phone_speech.dart';
import 'phone_speech_files.dart';
import 'provider_parts.dart';

/// "Hear on the phone" in "Clips with no text": its switch fetches the
/// speech model, and turning it off deletes it. Shown only on a phone that
/// runs the engine.
class HearPhoneRow extends ConsumerWidget {
  const HearPhoneRow({super.key});

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    PhoneSpeechState? state,
  ) async {
    final speech = ref.read(phoneSpeechProvider.notifier);
    switch (state) {
      case PhoneSpeechReady():
        final l = context.mtl;
        final yes = await showMTConfirm(
          context,
          title: l.hearPhoneOffTitle,
          message: l.hearPhoneOffBody(mtFormatSize(phoneSpeechBytes)),
          confirmLabel: l.delete,
          cancelLabel: l.cancel,
          destructive: true,
        );
        if (yes) await speech.turnOff();
      case PhoneSpeechFetching():
        await speech.turnOff();
      case PhoneSpeechOff() || null:
        await speech.turnOn();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(phoneSpeechSupportedProvider).valueOrNull ?? false)) {
      return const SizedBox.shrink();
    }
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final state = ref.watch(phoneSpeechProvider).valueOrNull;
    final size = mtFormatSize(phoneSpeechBytes);
    final (hint, failed) = switch (state) {
      PhoneSpeechReady() => (l.hearPhoneReady(size), false),
      PhoneSpeechFetching(:final percent) => (
        l.hearPhoneFetching(l.percentValue(percent)),
        false,
      ),
      PhoneSpeechOff(failed: _?) => (l.hearPhoneFetchFailed, true),
      _ => (l.hearPhoneHint(size), false),
    };
    final on = state is PhoneSpeechReady || state is PhoneSpeechFetching;
    void tap() => unawaited(_toggle(context, ref, state));
    return MTSettingFlash(
      id: 'hear.phone',
      child: ProviderRow(
        title: l.hearPhone,
        hint: hint,
        hintColor: failed ? p.err : null,
        trailing: Switch(value: on, onChanged: (_) => tap()),
        onTap: tap,
      ),
    );
  }
}
