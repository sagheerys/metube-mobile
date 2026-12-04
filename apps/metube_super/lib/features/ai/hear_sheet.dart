import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../shared/open_web_link.dart';
import 'ai_failure_text.dart';
import 'hear_data.dart';
import 'hear_sheet_phone.dart';
import 'phone_speech_files.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'translate_data.dart';
import 'translate_sheet.dart' show pickTranslationLanguage;

/// Where a Gemini key is made.
const hearKeysPage = 'https://aistudio.google.com/apikey';

/// "Translate this clip": into which language, who hears it when both the
/// phone and Gemini can, and plain lines saying where the clip goes; or,
/// with neither, how to get Gemini's free key. Pops with a [HearChoice],
/// or null.
class HearSheet extends ConsumerStatefulWidget {
  const HearSheet({super.key, required this.item});

  final LibraryItem item;

  @override
  ConsumerState<HearSheet> createState() => HearSheetState();
}

class HearSheetState extends ConsumerState<HearSheet> {
  late String _to = ref.read(translateFirstLanguageProvider);
  final _key = TextEditingController();
  var _saving = false;
  String? _keyProblem;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.mtl;
    setState(() {
      _saving = true;
      _keyProblem = null;
    });
    try {
      await ref.read(hearKeyProvider.notifier).save(AiSecret(_key.text));
    } on AiFailure catch (f) {
      _keyProblem = f.kind == AiFailureKind.keyRejected
          ? l.hearKeyRejected
          : aiFailureText(l, f);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _other() async {
    final code = await pickTranslationLanguage(context, translationLanguages);
    if (code != null && mounted) setState(() => _to = code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final text = Theme.of(context).textTheme;
    final key = ref.watch(hearKeyProvider);
    final onPhone =
        ref.watch(phoneSpeechProvider).valueOrNull is PhoneSpeechReady;
    final byPhone = ref.watch(hearByPhoneProvider).valueOrNull ?? true;
    // With all AI stopped, the phone alone hears, and nothing is sent.
    final off = ref.watch(aiOffProvider);
    final hasKey = key.valueOrNull != null && !off;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.hearMenu, style: text.titleMedium),
          const SizedBox(height: MTSpace.sm),
          ...switch (key) {
            _ when off && onPhone => _ask(context, phone: true, both: false),
            AsyncData() when onPhone => _ask(
              context,
              phone: !hasKey || byPhone,
              both: hasKey,
            ),
            AsyncData(value: _?) => _ask(context, phone: false, both: false),
            AsyncData() => _setUp(context),
            _ => [const Center(child: MTSpinner())],
          },
        ],
      ),
    );
  }

  List<Widget> _ask(
    BuildContext context, {
    required bool phone,
    required bool both,
  }) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final item = widget.item;
    String around(int? bytes) => bytes == null
        ? ''
        // One unbroken run: a line never ends between the sign and the size.
        : ' (${mtLtrRun('≈ ${mtFormatSize(bytes)}'.replaceAll(' ', '\u00A0'))})';
    final sound = around(hearSoundEstimate(item.duration));
    final download = item.sizeBytes == null
        ? ''
        : ' (${mtFormatSize(item.sizeBytes!)})';
    final interface = _to == ref.read(translateFirstLanguageProvider);
    final private = ref.watch(hearPrivateProvider(item));
    final home =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.looksHome ??
        false;
    // Said before the tap, not after the wait: what was said is still
    // written down on the phone, and only its translation stays.
    final heldBack = !phone || _to == 'en'
        ? null
        : ref.watch(aiOffProvider)
        ? l.hearAiOffSaidOnly
        : private && !home
        ? l.hearPrivateSaidOnly
        : null;
    // Gemini is on the internet: a private clip's sound never goes to it.
    final refused = !phone && private;
    return [
      Text(
        phone ? l.hearPhoneBody : l.hearBody,
        style: text.bodyMedium?.copyWith(color: p.ink2),
      ),
      const SizedBox(height: MTSpace.md),
      if (both) HearWhoTile(phone: phone),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: MTIcon(MTIcons.translate, color: p.ink3),
        title: Text(
          l.hearInto,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        subtitle: Text(
          mtMetaLine([
            mtSpokenLanguageName(_to),
            if (interface) l.translateInterface,
          ]),
          style: text.bodyLarge,
        ),
        trailing: MTIcon(MTIcons.chevronDown, color: p.ink3),
        onTap: _other,
      ),
      const SizedBox(height: MTSpace.sm),
      _Disclosure(
        lines: phone
            ? phoneHearLines(
                l,
                item,
                to: _to,
                translator: ref.watch(hearTranslatorNameProvider),
                heldBack: heldBack,
              )
            : [
                if (refused)
                  l.aiFailPrivateClip
                else ...[
                  item.isOffline
                      ? l.hearSends(sound)
                      : l.hearSendsPulled(download, sound),
                  l.hearFreeKeyNote,
                ],
              ],
      ),
      const SizedBox(height: MTSpace.lg),
      FilledButton.icon(
        onPressed: refused
            ? null
            : () => Navigator.of(
                context,
              ).pop(HearChoice(_to, phone: phone, translate: heldBack == null)),
        icon: const MTIcon(MTIcons.translate, size: 18),
        label: Text(heldBack == null ? l.hearGo : l.hearSaidOnlyGo),
      ),
      const SizedBox(height: MTSpace.sm),
      Text(
        phone ? l.hearPhoneCost : l.hearCost,
        textAlign: TextAlign.center,
        style: text.bodySmall?.copyWith(color: p.ink3),
      ),
    ];
  }

  List<Widget> _setUp(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    Widget step(int n, String line) => Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: p.cardAlt,
            child: Text('$n', style: text.labelSmall?.copyWith(color: p.ink)),
          ),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Text(line, style: text.bodyMedium?.copyWith(color: p.ink2)),
          ),
        ],
      ),
    );
    return [
      Text(l.hearKeyNeeded, style: text.bodyMedium?.copyWith(color: p.ink2)),
      const SizedBox(height: MTSpace.md),
      step(1, l.hearKeyStep1),
      step(2, l.hearKeyStep2),
      step(3, l.hearKeyStep3),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => unawaited(openWebLink(hearKeysPage)),
          icon: const MTIcon(MTIcons.external, size: 16),
          label: Text(l.hearKeyOpen),
        ),
      ),
      TextField(
        controller: _key,
        autocorrect: false,
        enableSuggestions: false,
        obscureText: true,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(
          hintText: 'AQ.…',
          // The key is Latin: its hint reads left to right in Arabic too.
          hintTextDirection: TextDirection.ltr,
          errorText: _keyProblem,
          errorMaxLines: 3,
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: MTSpace.lg),
      FilledButton(
        onPressed: _saving || _key.text.trim().isEmpty ? null : _save,
        child: _saving
            ? const SizedBox.square(dimension: 18, child: MTSpinner())
            : Text(l.hearKeySave),
      ),
      const SizedBox(height: MTSpace.sm),
      Text(
        l.hearKeyNote,
        textAlign: TextAlign.center,
        style: text.bodySmall?.copyWith(color: p.ink3),
      ),
    ];
  }
}

/// Where the clip goes, in plain lines beside an info mark: not a warning,
/// since nothing is wrong, and not a second dialog, which would add a tap
/// before every translation (owner's decision 2026-11-24).
class _Disclosure extends StatelessWidget {
  const _Disclosure({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: p.ink2, height: 1.6);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: MTIcon(MTIcons.info, size: 16, color: p.ink3),
        ),
        const SizedBox(width: MTSpace.sm),
        Expanded(child: Text(lines.join(' '), style: style)),
      ],
    );
  }
}
