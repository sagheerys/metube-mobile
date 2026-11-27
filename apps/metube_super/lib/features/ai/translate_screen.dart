import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'card_data.dart';
import 'provider_data.dart';
import 'provider_parts.dart';
import 'provider_sheets.dart';
import 'translate_data.dart';
import 'translate_sheet.dart';

/// "Translation" on the phone, opened from its line on the provider page:
/// a few settings and nothing that starts work. A translation is asked for
/// from a clip's transcript sheet, where its cost shows.
class TranslateScreen extends ConsumerStatefulWidget {
  const TranslateScreen({super.key, this.onBack});

  /// Back to the provider page beside the settings list on a tablet; on a
  /// phone the page was pushed, and the bar's own arrow goes back.
  final VoidCallback? onBack;

  @override
  ConsumerState<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends ConsumerState<TranslateScreen> {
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
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final on = ref.watch(translateOnProvider).valueOrNull ?? true;
    final model = ref.watch(translateModelProvider);
    final wishes = ref.watch(translateWishesProvider).valueOrNull;
    if (wishes != null && !_filled) {
      _filled = true;
      _terms.text = wishes.terms.join(', ');
    }
    final first = ref.watch(translateFirstLanguageProvider);
    final interface = ref.watch(cardLanguageProvider);
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        title: Text(l.aiTaskTranslation),
      ),
      body: MTReadableWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            MTSpace.pagePad,
            0,
            MTSpace.pagePad,
            MTSpace.xl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ProviderCard(
              children: [
                MTSettingFlash(
                  id: 'tx.on',
                  child: ProviderRow(
                    title: l.aiTaskTranslation,
                    hint: on
                        ? l.translateSwitchHintPhone
                        : l.translateOffHintPhone,
                    trailing: Switch(
                      value: on,
                      onChanged: (v) => unawaited(
                        ref.read(translateOnProvider.notifier).set(v),
                      ),
                    ),
                    onTap: () => unawaited(
                      ref.read(translateOnProvider.notifier).set(!on),
                    ),
                  ),
                ),
                MTSettingFlash(
                  id: 'tx.model',
                  child: ProviderRow(
                    title: l.translateFactModel,
                    value: modelValue(l, model),
                    onTap: () => unawaited(_pickModel(model)),
                  ),
                ),
                MTSettingFlash(
                  id: 'tx.first',
                  child: ProviderRow(
                    title: l.translateFirst,
                    value: first == interface && wishes?.first == null
                        ? l.translateFirstValue(mtSpokenLanguageName(first))
                        : mtSpokenLanguageName(first),
                    hint: l.translateFirstHint,
                    onTap: () => unawaited(_pickFirst()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MTSpace.lg),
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
                  style: text.bodySmall?.copyWith(color: p.ink3),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickModel(String? current) async {
    final m = await pickModel(context, ref, current: current);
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
