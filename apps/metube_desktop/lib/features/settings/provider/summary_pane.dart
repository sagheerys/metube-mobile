import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/card_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../ai/summary_dialogs.dart';
import '../simple_panes.dart';
import 'provider_pickers.dart';

/// "Summary", opened from its line on the provider page: how every summary
/// is asked for, and nothing that starts work. A summary is asked for in
/// the clip's panel, where its cost shows.
class SummaryPane extends ConsumerStatefulWidget {
  const SummaryPane({super.key});

  @override
  ConsumerState<SummaryPane> createState() => _SummaryPaneState();
}

class _SummaryPaneState extends ConsumerState<SummaryPane> {
  final _extra = TextEditingController();
  final _terms = TextEditingController();
  Timer? _save;
  Timer? _saveTerms;
  bool _filled = false;

  @override
  void dispose() {
    // Words typed just before leaving are kept.
    if (_save?.isActive ?? false) {
      _save!.cancel();
      unawaited(ref.read(summaryWishesProvider.notifier).setExtra(_extra.text));
    }
    if (_saveTerms?.isActive ?? false) {
      _saveTerms!.cancel();
      unawaited(ref.read(summaryWishesProvider.notifier).setTerms(_terms.text));
    }
    _extra.dispose();
    _terms.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _save?.cancel();
    _save = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(ref.read(summaryWishesProvider.notifier).setExtra(text)),
    );
  }

  void _typedTerms(String text) {
    _saveTerms?.cancel();
    _saveTerms = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(ref.read(summaryWishesProvider.notifier).setTerms(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final model = ref.watch(cardProviderProvider)?.model;
    final wishes = ref.watch(summaryWishesProvider).valueOrNull;
    if (wishes != null && !_filled) {
      _filled = true;
      _extra.text = wishes.extra ?? '';
      _terms.text = wishes.terms ?? '';
    }
    final length = wishes?.length ?? CardLength.medium;
    final text = Theme.of(context).textTheme;
    final p = MTThemeX.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingLine(
          title: l.translateFactModel,
          searchId: 'sum.model',
          value: model,
          hint: model == null ? l.aiSummaryNoModel : null,
          trailing: MTLinkButton(
            label: l.aiProviderEdit,
            onPressed: () => unawaited(_pickModel(model)),
          ),
        ),
        SettingLine(
          title: l.aiSummaryLength,
          searchId: 'sum.length',
          value: cardLengthName(l, length),
          hint: cardLengthHint(l, length),
          trailing: MTLinkButton(
            label: l.aiProviderEdit,
            onPressed: () => unawaited(_pickLength(length)),
          ),
        ),
        SwitchLine(
          title: l.aiSummaryScreenSetting,
          searchId: 'sum.screen',
          hint: l.aiSummaryScreenSettingHint,
          value: ref.watch(summaryScreenOnProvider).valueOrNull ?? true,
          onChanged: (on) =>
              unawaited(ref.read(summaryScreenOnProvider.notifier).set(on)),
        ),
        const SizedBox(height: MTSpace.md),
        MTSettingFlash(
          id: 'sum.extra',
          child: Text(l.aiSummaryExtra, style: text.titleSmall),
        ),
        const SizedBox(height: MTSpace.sm),
        TextField(
          controller: _extra,
          onChanged: _typed,
          minLines: 2,
          maxLines: 4,
          maxLength: CardWishes.extraLimit,
          decoration: InputDecoration(hintText: l.aiSummaryExtraExample),
        ),
        Text(
          l.aiSummaryExtraHint,
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        const SizedBox(height: MTSpace.md),
        MTSettingFlash(
          id: 'sum.terms',
          child: Text(l.aiSummaryTerms, style: text.titleSmall),
        ),
        const SizedBox(height: MTSpace.sm),
        TextField(
          controller: _terms,
          onChanged: _typedTerms,
          maxLength: CardWishes.termsLimit,
          decoration: InputDecoration(hintText: l.aiSummaryTermsExample),
        ),
        Text(
          l.aiSummaryTermsHint,
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        const SizedBox(height: MTSpace.lg),
        for (final note in [l.aiSummaryNoteEach, l.aiSummaryNoteKept])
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
        .change((s) => s.copyWith(models: {...s.models, AiTask.summary: m}));
  }

  Future<void> _pickLength(CardLength current) async {
    final length = await pickCardLength(context, current);
    if (length != null) {
      await ref.read(summaryWishesProvider.notifier).setLength(length);
    }
  }
}
