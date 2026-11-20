import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'ai_failure_text.dart';
import 'privacy_screen.dart' show AiOffBanner;
import 'provider_data.dart';
import 'provider_dialogs.dart';
import 'provider_limits.dart';
import 'provider_parts.dart';
import 'provider_wizard.dart';

/// "Provider" on the phone: the service the app's own buttons send to,
/// set up once through the setup page. The key and the count are this
/// phone's own; what the computer writes reaches the phone by sync.
class ProviderScreen extends ConsumerStatefulWidget {
  const ProviderScreen({super.key});

  @override
  ConsumerState<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends ConsumerState<ProviderScreen> {
  bool _testing = false;
  AiFailure? _lastFailure;

  AiProviderController get _c => ref.read(aiProviderStateProvider.notifier);

  Future<void> _test() async {
    setState(() => _testing = true);
    final report = await _c.test();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _lastFailure = report?.failure;
    });
  }

  Future<void> _change() async {
    if (!await confirmChangeProvider(context) || !mounted) return;
    await _c.remove();
    if (mounted) await openProviderWizard(context);
  }

  Future<void> _replaceKey() async {
    final l = context.mtl;
    final typed = await askText(
      context,
      title: l.aiWizardKeyField,
      note: l.aiWizardKeyNotePhone,
      secret: true,
    );
    final key = AiSecret(typed ?? '');
    if (!key.isEmpty) await _c.replaceKey(key);
  }

  Future<void> _pickModel(AiTask task, String? current) async {
    final m = await pickModel(context, ref, current: current);
    if (m == null || m.isEmpty) return;
    await _c.change((s) => s.copyWith(models: {...s.models, task: m}));
  }

  Future<void> _editTokens({
    required String title,
    required String field,
    int? current,
    String? clearLabel,
    required Future<void> Function(int? value) save,
  }) async {
    final typed = await askText(
      context,
      title: title,
      label: field,
      initial: current?.toString(),
      digits: true,
      clearLabel: clearLabel,
    );
    if (typed == null) return;
    final n = int.tryParse(typed);
    await save(n == null || n <= 0 ? null : n);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final state = ref.watch(aiProviderStateProvider).valueOrNull;
    final s = state?.settings;
    return MTSettingsPage(
      title: l.aiProviderTitle,
      child: state == null
          ? const SizedBox.shrink()
          : s == null
          ? const _NoProvider()
          : _rows(context, state, s),
    );
  }

  Widget _rows(
    BuildContext context,
    AiProviderState state,
    AiProviderSettings s,
  ) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final t = s.template;
    final local = s.local;
    final check = s.check;
    final failure = _lastFailure;
    final added = MaterialLocalizations.of(context)
        .formatShortMonthDay(s.addedAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.aiProviderHintPhone,
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        const AiOffBanner(),
        ProviderCard(
          children: [
            ProviderRow(
              title: l.aiProviderRowProvider,
              value: mtMetaLine([
                t.custom ? s.endpoint.host : t.name,
                s.address,
              ]),
              actions: [
                MTLinkButton(
                  label: l.aiProviderChangeShort,
                  onPressed: () => unawaited(_change()),
                ),
              ],
            ),
            ProviderRow(
              title: l.aiProviderRowKey,
              value: state.keySaved
                  ? l.aiProviderKeySavedPhone(added)
                  : state.missingKey
                  ? l.aiProviderKeyMissing
                  : l.aiProviderKeyNone,
              hint: state.keySaved
                  ? l.aiProviderKeyHint
                  : state.missingKey
                  ? l.aiProviderKeyMissingHint
                  : l.aiProviderKeyNoneHint,
              actions: [
                MTLinkButton(
                  label: state.keySaved
                      ? l.aiProviderReplaceKey
                      : l.aiProviderAddKey,
                  onPressed: () => unawaited(_replaceKey()),
                ),
                if (state.keySaved)
                  MTLinkButton(
                    label: l.aiProviderDeleteKey,
                    onPressed: () => unawaited(() async {
                      if (await confirmDeleteKey(context, t)) {
                        await _c.deleteKey();
                      }
                    }()),
                  ),
              ],
            ),
            ProviderRow(
              title: l.aiProviderRowTest,
              value: _testing
                  ? l.aiProviderTesting
                  : check == null
                  ? l.aiProviderTestNever
                  : check.passed
                  ? l.aiProviderTestPassed(mtTimeAgo(context, check.at))
                  : l.aiProviderTestFailed(mtTimeAgo(context, check.at)),
              hint: _testing && local
                  ? l.aiProviderTestLoading
                  : failure != null
                  ? aiFailureTextFor(l, failure, local: local)
                  : check != null && check.passed
                  ? local
                        ? l.aiProviderCheckSummaryLocal(check.models)
                        : l.aiProviderCheckSummary(check.models)
                  : null,
              hintColor: failure != null ? p.err : null,
              trailing: _testing
                  ? const SizedBox.square(
                      dimension: 20,
                      child: MTSpinner(size: 18),
                    )
                  : null,
              actions: [
                if (!_testing)
                  MTLinkButton(
                    label: l.aiProviderTestShort,
                    icon: MTIcons.refresh,
                    onPressed: () =>
                        unawaited(state.missingKey ? _replaceKey() : _test()),
                  ),
              ],
            ),
            ProviderRow(
              title: l.aiProviderLocalOnly,
              hint: s.localOnly && local
                  ? l.aiProviderLocalOnlyOn
                  : l.aiProviderLocalOnlyHint,
              trailing: Switch(
                value: s.localOnly,
                onChanged: (on) =>
                    unawaited(_c.change((x) => x.copyWith(localOnly: on))),
              ),
            ),
          ],
        ),
        ProviderCard(
          title: l.aiProviderSectionTasks,
          children: [
            for (final task in AiTask.values)
              ProviderRow(
                title: taskName(l, task),
                value: s.models[task] ?? l.aiProviderNoModel,
                actions: [
                  MTLinkButton(
                    label: l.aiProviderEdit,
                    onPressed: () =>
                        unawaited(_pickModel(task, s.models[task])),
                  ),
                ],
              ),
            if (local)
              ProviderRow(
                title: l.aiProviderContext,
                value: l.aiProviderContextValue(
                  s.contextTokens ?? AiProviderSettings.localContextDefault,
                ),
                hint: l.aiProviderContextHint,
                actions: [
                  MTLinkButton(
                    label: l.aiProviderEdit,
                    onPressed: () => unawaited(
                      _editTokens(
                        title: l.aiContextTitle,
                        field: l.aiContextField,
                        current: s.contextTokens,
                        save: (n) async {
                          if (n != null) {
                            await _c.change(
                              (x) => x.copyWith(contextTokens: n),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        _Usage(
          state: state,
          onCap: (current) => _editTokens(
            title: l.aiCapTitle,
            field: l.aiCapField,
            current: current,
            clearLabel: l.aiCapRemove,
            save: _c.setBudget,
          ),
        ),
        const DailyCapCard(),
        Padding(
          padding: const EdgeInsets.only(top: MTSpace.md),
          child: Text(
            local
                ? l.aiProviderDisclosureLocal
                : '${l.aiProviderDisclosure} ${policyLine(l, t.policy)}',
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MTLinkButton(
            label: l.aiProviderSentLog,
            onPressed: () => unawaited(showSentLog(context)),
          ),
        ),
      ],
    );
  }
}

/// This month on this phone, and the cap.
class _Usage extends ConsumerWidget {
  const _Usage({required this.state, required this.onCap});

  final AiProviderState state;
  final Future<void> Function(int? current) onCap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final local = state.settings!.local;
    final month = ref.watch(aiUsageProvider).valueOrNull;
    final total = month?.total.tokens ?? 0;
    final cap = state.budget.tokens;
    final used = month == null
        ? null
        : AiLedger.used(month, state.budget, state.prices);
    final amount = month == null
        ? null
        : AiLedger.amountOf(month, state.prices);
    final hint = local
        ? l.aiProviderUsageLocal
        : amount != null && total > 0
        ? l.aiProviderUsageAmount(mtLtrRun('\$${amount.toStringAsFixed(2)}'))
        : null;
    return ProviderCard(
      title: l.aiProviderSectionUsage,
      children: [
        ProviderRow(
          title: l.aiProviderThisMonthPhone,
          value: cap != null && !local
              ? l.aiProviderUsedOfCap(groupedTokens(total), groupedTokens(cap))
              : l.aiProviderUsedTokens(groupedTokens(total)),
          hint: hint,
        ),
        if (used != null && !local)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MTSpace.md),
            child: MTProgressBar(value: used.clamp(0, 1).toDouble()),
          ),
        if (!local)
          ProviderRow(
            title: l.aiProviderCap,
            value: cap == null
                ? l.aiProviderCapNone
                : l.aiProviderUsedTokens(groupedTokens(cap)),
            hint: l.aiProviderCapHint,
            actions: [
              MTLinkButton(
                label: l.aiProviderEdit,
                onPressed: () => unawaited(onCap(cap)),
              ),
            ],
          ),
      ],
    );
  }
}

/// Before any provider on this phone.
class _NoProvider extends StatelessWidget {
  const _NoProvider();

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.aiProviderHintPhone,
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        ProviderCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(MTSpace.md),
              child: Column(
                children: [
                  Text(l.aiProviderNoneTitlePhone, style: text.titleMedium),
                  const SizedBox(height: MTSpace.xs),
                  Text(l.aiProviderNoneBodyPhone, textAlign: TextAlign.center),
                  const SizedBox(height: MTSpace.md),
                  FilledButton(
                    onPressed: () => unawaited(openProviderWizard(context)),
                    child: Text(l.aiProviderAdd),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: MTSpace.sm),
        Bullet(l.aiProviderNoneSync, icon: MTIcons.swap),
        Bullet(l.aiProviderNoneKey, icon: MTIcons.lock),
      ],
    );
  }
}
