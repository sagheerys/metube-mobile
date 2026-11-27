import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/card_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../data/ai/translate_data.dart';
import '../../clip/translate_dialogs.dart';
import '../simple_panes.dart';
import 'provider_pickers.dart';

/// "Translation", opened from its line on the provider page: a few
/// settings and nothing that starts work. A translation is asked for in
/// the player, clip by clip, where its cost shows.
class TranslatePane extends ConsumerStatefulWidget {
  const TranslatePane({super.key});

  @override
  ConsumerState<TranslatePane> createState() => _TranslatePaneState();
}

class _TranslatePaneState extends ConsumerState<TranslatePane> {
  final _terms = TextEditingController();
  Timer? _save;
  bool _filled = false;

  @override
  void dispose() {
    // A word typed just before leaving is kept.
    if (_save?.isActive ?? false) {
      _save!.cancel();
      unawaited(
        ref.read(translateWishesProvider.notifier).setTerms(_terms.text),
      );
    }
    _terms.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _save?.cancel();
    _save = Timer(
      const Duration(milliseconds: 600),
      () =>
          unawaited(ref.read(translateWishesProvider.notifier).setTerms(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final on = ref.watch(translateOnProvider).valueOrNull ?? true;
    final model = ref.watch(translateModelProvider);
    final wishes = ref.watch(translateWishesProvider).valueOrNull;
    if (wishes != null && !_filled) {
      _filled = true;
      _terms.text = wishes.terms.join(', ');
    }
    final first = ref.watch(translateFirstLanguageProvider);
    final interface = ref.watch(cardLanguageProvider);
    final text = Theme.of(context).textTheme;
    final p = MTThemeX.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          title: l.aiTaskTranslation,
          searchId: 'tx.on',
          hint: on ? l.translateSwitchHint : l.translateOffHint,
          value: on,
          onChanged: (v) =>
              unawaited(ref.read(translateOnProvider.notifier).set(v)),
        ),
        SettingLine(
          title: l.translateFactModel,
          searchId: 'tx.model',
          value: model,
          hint: model == null ? l.translateNoModel : null,
          trailing: MTLinkButton(
            label: l.aiProviderEdit,
            onPressed: () => unawaited(_pickModel(model)),
          ),
        ),
        SettingLine(
          title: l.translateFirst,
          searchId: 'tx.first',
          value: first == interface && wishes?.first == null
              ? l.translateFirstValue(mtSpokenLanguageName(first))
              : mtSpokenLanguageName(first),
          hint: l.translateFirstHint,
          trailing: MTLinkButton(
            label: l.aiProviderEdit,
            onPressed: () => unawaited(_pickFirst()),
          ),
        ),
        const SizedBox(height: MTSpace.md),
        MTSettingFlash(
          id: 'tx.terms',
          child: Text(l.translateTerms, style: text.titleSmall),
        ),
        const SizedBox(height: MTSpace.sm),
        TextField(
          controller: _terms,
          onChanged: _typed,
          decoration: InputDecoration(hintText: l.translateTermsExample),
        ),
        const SizedBox(height: MTSpace.xs),
        Text(
          l.translateTermsHint,
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        const SizedBox(height: MTSpace.lg),
        for (final note in [
          l.translateNoteEach,
          l.translateNoteMarked,
          l.translateNoteNoText,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: MTSpace.sm),
            child: Text(
              '• $note',
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
      ],
    );
  }

  Future<void> _pickModel(String? current) async {
    final m = await pickModel(context, current: current);
    if (m == null || m.isEmpty) return;
    await ref
        .read(aiProviderStateProvider.notifier)
        .change(
          (s) => s.copyWith(models: {...s.models, AiTask.translation: m}),
        );
  }

  Future<void> _pickFirst() async {
    final code = await pickTranslationLanguage(context, translationLanguages);
    if (code != null) {
      await ref.read(translateWishesProvider.notifier).setFirst(code);
    }
  }
}
