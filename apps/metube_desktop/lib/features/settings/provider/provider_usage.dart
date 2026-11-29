import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/provider_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../assistant/assistant_pane.dart' show LinkHeading;
import '../simple_panes.dart';
import 'notices_line.dart';
import 'provider_pickers.dart';

/// [n] with its thousands grouped, the way the ledger's counts are read.
String groupedTokens(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return mtLtrRun(out.toString());
}

String taskName(MTLocalizations l, AiTask t) => switch (t) {
  AiTask.summary => l.aiTaskSummary,
  AiTask.tags => l.aiTaskTags,
  AiTask.translation => l.aiTaskTranslation,
  AiTask.questions => l.aiTaskQuestions,
};

String policyLine(MTLocalizations l, AiPolicy p) => switch (p) {
  AiPolicy.noTraining30Days => l.aiPolicyNoTraining30Days,
  AiPolicy.noTrainingAbuseCheck => l.aiPolicyNoTrainingAbuse,
  AiPolicy.freeKeyTrains => l.aiPolicyFreeKeyTrains,
  AiPolicy.dependsOnRoute => l.aiPolicyDependsOnRoute,
  AiPolicy.unchecked => l.aiPolicyUnchecked,
  AiPolicy.local => l.aiProviderDisclosureLocal,
};

/// "Usage and limits": this month's tokens as the provider counted them, an
/// amount only when every model used has a price, and the monthly cap.
class ProviderUsage extends ConsumerWidget {
  const ProviderUsage({super.key, required this.state});

  final AiProviderState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final settings = state.settings!;
    final local = settings.local;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final total = month?.total.tokens ?? 0;
    final cap = state.budget.tokens;
    final used = AiLedger.used(
      month ?? const AiMonth({}, {}),
      state.budget,
      state.prices,
    );
    final amount = month == null
        ? null
        : AiLedger.amountOf(month, state.prices);
    final parts = [
      for (final e
          in (month?.byTask.entries ?? const <MapEntry<String, AiTally>>[]))
        if (AiTask.values.asNameMap()[e.key] case final t?)
          '${taskName(l, t)} ${groupedTokens(e.value.tokens)}',
    ];
    final hint = [
      if (parts.isNotEmpty) parts.join(' · '),
      if (local)
        l.aiProviderUsageLocal
      else if (amount != null && total > 0)
        l.aiProviderUsageAmount(mtLtrRun('\$${amount.toStringAsFixed(2)}'))
      else if (total > 0)
        l.aiProviderUsageNoPrice,
    ].join('. ');
    final value = cap != null && !local
        ? l.aiProviderUsedOfCap(groupedTokens(total), groupedTokens(cap))
        : l.aiProviderUsedTokens(groupedTokens(total));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: MTSpace.lg),
        LinkHeading(l.aiProviderSectionUsage),
        SettingLine(
          title: l.aiProviderThisMonth,
          searchId: 'ai.month',
          value: value,
          hint: hint.isEmpty ? null : hint,
          trailing: local
              ? null
              : MTLinkButton(
                  label: l.aiProviderPrices,
                  onPressed: () => unawaited(_editPrices(context, ref, state)),
                ),
        ),
        if (used != null && !local)
          Padding(
            padding: const EdgeInsets.only(top: MTSpace.xs),
            child: MTProgressBar(value: used.clamp(0, 1).toDouble()),
          ),
        CapWarning(state: state),
        if (!local)
          SettingLine(
            title: l.aiProviderCap,
            searchId: 'ai.cap',
            value: cap == null
                ? l.aiProviderCapNone
                : l.aiProviderUsedTokens(groupedTokens(cap)),
            hint: l.aiProviderCapHint,
            trailing: MTLinkButton(
              label: l.aiProviderEdit,
              onPressed: () => unawaited(editMonthlyCap(context, ref)),
            ),
          ),
        const AiNoticesLine(),
      ],
    );
  }
}

/// The monthly cap's dialog, from the usage section and from wherever the
/// cap stopped work. A raised cap lets a queue the cap stopped go on.
Future<void> editMonthlyCap(BuildContext context, WidgetRef ref) async {
  final l = context.mtl;
  final n = await askTokens(
    context,
    title: l.aiCapTitle,
    field: l.aiCapField,
    current: ref.read(aiProviderStateProvider).valueOrNull?.budget.tokens,
    clearLabel: l.aiCapRemove,
  );
  if (n == null) return;
  await ref.read(aiProviderStateProvider.notifier).setBudget(n == 0 ? null : n);
}

/// How near the month is to its cap: a line from 80%, and at the cap a
/// box that says nothing more is sent, with the way to raise it. Nothing
/// for a provider at home or with no cap.
class CapWarning extends ConsumerWidget {
  const CapWarning({super.key, required this.state});

  final AiProviderState state;

  /// Where the line starts, as a share of the cap.
  static const near = 0.8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    if (month == null || (state.settings?.local ?? true)) {
      return const SizedBox.shrink();
    }
    final used = AiLedger.used(month, state.budget, state.prices);
    if (used == null || used < near) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: used >= 1
          ? MTWarningBox(
              message: l.aiCapReached(
                groupedTokens(state.budget.tokens ?? month.total.tokens),
              ),
              actionLabel: l.aiCapRaise,
              onAction: () => unawaited(editMonthlyCap(context, ref)),
            )
          : Text(
              l.aiCapNear((used * 100).floor()),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: MTThemeX.of(context).palette.accent),
            ),
    );
  }
}

Future<void> _editPrices(
  BuildContext context,
  WidgetRef ref,
  AiProviderState state,
) async {
  final settings = state.settings!;
  final models = {for (final t in AiTask.values) ?settings.modelFor(t)}
      .toList();
  final edited = await showEmberDialog<Map<String, AiPrice>>(
    context: context,
    builder: (_) => _PricesDialog(models: models, prices: state.prices),
  );
  if (edited != null) {
    await ref.read(aiProviderStateProvider.notifier).setPrices(edited);
  }
}

/// The price of each model the provider is set to use, per million tokens.
class _PricesDialog extends StatefulWidget {
  const _PricesDialog({required this.models, required this.prices});

  final List<String> models;
  final Map<String, AiPrice> prices;

  @override
  State<_PricesDialog> createState() => _PricesDialogState();
}

class _PricesDialogState extends State<_PricesDialog> {
  late final _fields = {
    for (final m in widget.models)
      m: (
        TextEditingController(text: _show(widget.prices[m]?.input)),
        TextEditingController(text: _show(widget.prices[m]?.output)),
      ),
  };

  static String _show(double? v) => v == null ? '' : '$v';

  @override
  void dispose() {
    for (final (a, b) in _fields.values) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  Map<String, AiPrice> _read() => {
    ...widget.prices,
    for (final e in _fields.entries)
      if ((double.tryParse(e.value.$1.text), double.tryParse(e.value.$2.text))
          case (final i?, final o?))
        e.key: AiPrice(input: i, output: o),
  };

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final text = Theme.of(context).textTheme;
    final p = MTThemeX.of(context).palette;
    Widget field(TextEditingController c, String label) => Expanded(
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(labelText: label),
      ),
    );
    return AlertDialog(
      title: Text(l.aiPricesTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.aiPricesHint,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
            if (_fields.isEmpty) Text(l.aiPricesNone),
            for (final e in _fields.entries) ...[
              const SizedBox(height: MTSpace.md),
              Text(
                e.key,
                textDirection: TextDirection.ltr,
                style: text.labelLarge,
              ),
              Row(
                children: [
                  field(e.value.$1, l.aiPricesInput),
                  const SizedBox(width: MTSpace.md),
                  field(e.value.$2, l.aiPricesOutput),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_read()),
          child: Text(l.aiSave),
        ),
      ],
    );
  }
}
