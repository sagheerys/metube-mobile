import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'card_data.dart';
import 'provider_data.dart';
import 'provider_dialogs.dart';
import 'provider_parts.dart';
import 'summary_length.dart';

/// "Summary" on the phone, opened from its line on the provider page: how
/// every summary is asked for, and nothing that starts work. A summary is
/// asked for on the clip, where its cost shows.
class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key, this.onBack});

  /// Back to the provider page beside the settings list on a tablet; on a
  /// phone the page was pushed, and the bar's own arrow goes back.
  final VoidCallback? onBack;

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  final _extra = TextEditingController();
  Timer? _save;
  bool _filled = false;

  @override
  void dispose() {
    // Words typed just before leaving are kept.
    if (_save?.isActive ?? false) {
      _save!.cancel();
      unawaited(ref.read(summaryWishesProvider.notifier).setExtra(_extra.text));
    }
    _extra.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _save?.cancel();
    _save = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(ref.read(summaryWishesProvider.notifier).setExtra(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final model = ref.watch(cardProviderProvider)?.model;
    final wishes = ref.watch(summaryWishesProvider).valueOrNull;
    if (wishes != null && !_filled) {
      _filled = true;
      _extra.text = wishes.extra ?? '';
    }
    final length = wishes?.length ?? CardLength.medium;
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        title: Text(l.aiTaskSummary),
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
                ProviderRow(
                  title: l.translateFactModel,
                  value: model,
                  hint: model == null ? l.aiSummaryNoModel : null,
                  actions: [
                    MTLinkButton(
                      label: l.aiProviderEdit,
                      onPressed: () => unawaited(_pickModel(model)),
                    ),
                  ],
                ),
                ProviderRow(
                  title: l.aiSummaryLength,
                  value: cardLengthName(l, length),
                  hint: cardLengthHint(l, length),
                  actions: [
                    MTLinkButton(
                      label: l.aiProviderEdit,
                      onPressed: () => unawaited(_pickLength(length)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: MTSpace.lg),
            Text(l.aiSummaryExtra, style: text.titleSmall),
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
            const SizedBox(height: MTSpace.lg),
            for (final note in [l.aiSummaryNoteEach, l.aiSummaryNoteKept])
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
        .change((s) => s.copyWith(models: {...s.models, AiTask.summary: m}));
  }

  Future<void> _pickLength(CardLength current) async {
    final length = await pickCardLength(context, current);
    if (length != null) {
      await ref.read(summaryWishesProvider.notifier).setLength(length);
    }
  }
}
