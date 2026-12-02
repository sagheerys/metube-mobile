import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'ask_data.dart';
import 'provider_data.dart';
import 'provider_parts.dart';
import 'provider_sheets.dart';

/// "Questions" on the phone, opened from its line on the provider page:
/// whether the "Ask" tab shows, the model, and how far one question may
/// go. Nothing here sends anything. A conversation is not kept: the
/// switch to keep one waits for its storage, and is not shown before.
class QuestionsScreen extends ConsumerWidget {
  const QuestionsScreen({super.key, this.onBack});

  /// Back to the provider page beside the settings list on a tablet; on a
  /// phone the page was pushed, and the bar's own arrow goes back.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final s = ref.watch(askSettingsProvider).valueOrNull ?? const AskSettings();
    final model = ref.watch(askModelProvider);
    final state = ref.read(askSettingsProvider.notifier);
    String thousands(int tokens) => mtWesternDigits('${tokens ~/ 1000}');
    void set(AskSettings Function(AskSettings s) edit) =>
        unawaited(state.change(edit));
    return Scaffold(
      appBar: AppBar(
        leading: onBack == null ? null : BackButton(onPressed: onBack),
        title: Text(l.aiTaskQuestions),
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
                  id: 'ask.on',
                  child: ProviderRow(
                    title: l.aiTaskQuestions,
                    hint: s.on ? l.askSwitchHintPhone : l.askOffHint,
                    trailing: Switch(
                      value: s.on,
                      onChanged: (v) => set((s) => s.copyWith(on: v)),
                    ),
                    onTap: () => set((s) => s.copyWith(on: !s.on)),
                  ),
                ),
                MTSettingFlash(
                  id: 'ask.model',
                  child: ProviderRow(
                    title: l.askModel,
                    value: modelValue(l, model),
                    hint: model == null ? l.askNoModel : null,
                    onTap: () => unawaited(_pickModel(context, ref, model)),
                  ),
                ),
                MTSettingFlash(
                  id: 'ask.steps',
                  child: ProviderRow(
                    title: l.askSteps,
                    value: l.askStepsValue(s.limits.steps),
                    hint: l.askStepsHint,
                    onTap: () async {
                      final n = await _choose(
                        context,
                        l.askSteps,
                        AskSettings.stepChoices,
                        s.limits.steps,
                        l.askStepsValue,
                      );
                      if (n == null) return;
                      set(
                        (s) => s.copyWith(
                          limits: AskLimits(steps: n, tokens: s.limits.tokens),
                        ),
                      );
                    },
                  ),
                ),
                MTSettingFlash(
                  id: 'ask.tokens',
                  child: ProviderRow(
                    title: l.askTokens,
                    value: l.askTokensValue(thousands(s.limits.tokens)),
                    hint: l.askTokensHint,
                    onTap: () async {
                      final n = await _choose(
                        context,
                        l.askTokens,
                        AskSettings.tokenChoices,
                        s.limits.tokens,
                        (n) => l.askTokensValue(thousands(n)),
                      );
                      if (n == null) return;
                      set(
                        (s) => s.copyWith(
                          limits: AskLimits(steps: s.limits.steps, tokens: n),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: MTSpace.lg),
            for (final note in [
              l.askNoteCited,
              l.askNoteLocalPhone,
              l.askNotePrivate,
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

  Future<void> _pickModel(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final m = await pickModel(context, ref, current: current);
    if (m == null || m.isEmpty) return;
    await ref
        .read(aiProviderStateProvider.notifier)
        .change((s) => s.copyWith(models: {...s.models, AiTask.questions: m}));
  }
}

/// A limit's values in a sheet, [current] ticked. Null when closed.
Future<int?> _choose(
  BuildContext context,
  String title,
  List<int> values,
  int current,
  String Function(int value) label,
) => showMTSheet<int>(
  context: context,
  useRootNavigator: true,
  builder: (sheet) {
    final p = MTThemeX.of(sheet).palette;
    final text = Theme.of(sheet).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(sheet),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          for (final v in values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(label(v)),
              trailing: v == current
                  ? MTIcon(MTIcons.check, color: p.accent)
                  : null,
              onTap: () => Navigator.of(sheet).pop(v),
            ),
        ],
      ),
    );
  },
);
