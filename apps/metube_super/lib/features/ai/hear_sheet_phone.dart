import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import 'phone_speech_files.dart';
import 'provider_data.dart';
import 'translate_data.dart';

/// What the sheet was left with: the language, whether the phone's own
/// model hears the clip rather than Gemini, and whether what it heard is
/// sent to be translated.
final class HearChoice {
  const HearChoice(this.to, {this.phone = false, this.translate = true});

  final String to;
  final bool phone;
  final bool translate;
}

/// Who hears when both can: the phone's model or Gemini, as last chosen.
/// The phone first: nothing leaves it, and no one else's queue holds it up.
final hearByPhoneProvider = AsyncNotifierProvider<HearByPhone, bool>(
  HearByPhone.new,
);

class HearByPhone extends AsyncNotifier<bool> {
  static const key = 'super_hear_by_phone';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? true;

  Future<void> set(bool phone) async {
    await ref
        .read(prefsMutexProvider)
        .run(() => ref.read(keyValueStoreProvider).setBool(key, phone));
    state = AsyncData(phone);
  }
}

/// The provider that translates what the phone heard, by its own name;
/// null when none would: no provider, AI stopped, or no model for it.
final hearTranslatorNameProvider = Provider<String?>((ref) {
  if (ref.watch(translateModelProvider) == null) return null;
  final s = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
  if (s == null) return null;
  final t = AiTemplates.byId(s.templateId);
  return t == null || t.custom ? s.endpoint.host : t.name;
});

/// The sheet's plain lines for the phone: that the sound stays on it and
/// only English is understood, the pull first when the clip is on the
/// server, about how long, and who translates the written lines, or why
/// none will ([heldBack]).
List<String> phoneHearLines(
  MTLocalizations l,
  LibraryItem item, {
  required String to,
  required String? translator,
  String? heldBack,
}) {
  final minutes = switch (item.duration) {
    final d? => (d.inSeconds * phoneSpeechPace / 60).ceil().clamp(1, 999),
    null => null,
  };
  return [
    if (!item.isOffline)
      l.hearPhonePulled(
        item.sizeBytes == null ? '' : ' (${mtFormatSize(item.sizeBytes!)})',
      ),
    l.hearPhoneSends,
    if (minutes != null) l.hearPhoneTime(minutes),
    if (to != 'en')
      heldBack ??
          (translator == null
              ? l.hearPhoneNoTranslator
              : l.hearPhoneTranslates(mtLtrRun(translator))),
  ];
}

/// "Who hears", when the phone and Gemini both can: a row that opens the
/// choice of the two.
class HearWhoTile extends ConsumerWidget {
  const HearWhoTile({super.key, required this.phone});

  final bool phone;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final l = context.mtl;
    final picked = await showMTSheet<bool>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, title, hint) in [
              (true, l.hearByPhone, l.hearByPhoneHint),
              (false, 'Gemini', l.hearByGeminiHint),
            ])
              ListTile(
                leading: MTIcon(
                  value == phone ? MTIcons.check : MTIcons.translate,
                  color: value == phone
                      ? MTThemeX.of(sheet).palette.accentInk
                      : MTThemeX.of(sheet).palette.ink3,
                ),
                title: Text(title),
                subtitle: Text(hint),
                onTap: () => Navigator.of(sheet).pop(value),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      unawaited(ref.read(hearByPhoneProvider.notifier).set(picked));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: MTIcon(MTIcons.info, color: p.ink3),
      title: Text(l.hearWho, style: text.labelSmall?.copyWith(color: p.ink3)),
      subtitle: Text(phone ? l.hearByPhone : 'Gemini', style: text.bodyLarge),
      trailing: MTIcon(MTIcons.chevronDown, color: p.ink3),
      onTap: () => unawaited(_pick(context, ref)),
    );
  }
}
