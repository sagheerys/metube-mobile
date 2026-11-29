import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/ask_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../shell/context_menu.dart';
import '../../stats/stats_page.dart' show westernDigits;
import '../simple_panes.dart';
import 'provider_pickers.dart';

/// "Questions", opened from its line on the provider page: whether the
/// question fields show, the model, how far one question may go, and
/// whether conversations are kept. Nothing here sends anything.
class QuestionsPane extends ConsumerWidget {
  const QuestionsPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final text = Theme.of(context).textTheme;
    final p = MTThemeX.of(context).palette;
    final s = ref.watch(askSettingsProvider).valueOrNull ?? const AskSettings();
    final model = ref.watch(askModelProvider);
    final state = ref.read(askSettingsProvider.notifier);
    String thousands(int tokens) => westernDigits('${tokens ~/ 1000}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          title: l.aiTaskQuestions,
          searchId: 'ask.on',
          hint: s.on ? l.askSwitchHint : l.askOffHint,
          value: s.on,
          onChanged: (v) => unawaited(state.change((s) => s.copyWith(on: v))),
        ),
        SettingLine(
          title: l.askModel,
          searchId: 'ask.model',
          value: model,
          hint: model == null ? l.askNoModel : null,
          trailing: MTLinkButton(
            label: l.aiProviderEdit,
            onPressed: () => unawaited(_pickModel(context, ref, model)),
          ),
        ),
        SettingLine(
          title: l.askSteps,
          searchId: 'ask.steps',
          value: l.askStepsValue(s.limits.steps),
          hint: l.askStepsHint,
          trailing: _Choose(
            values: AskSettings.stepChoices,
            current: s.limits.steps,
            label: l.askStepsValue,
            onChosen: (n) => state.change(
              (s) => s.copyWith(
                limits: AskLimits(steps: n, tokens: s.limits.tokens),
              ),
            ),
          ),
        ),
        SettingLine(
          title: l.askTokens,
          searchId: 'ask.tokens',
          value: l.askTokensValue(thousands(s.limits.tokens)),
          hint: l.askTokensHint,
          trailing: _Choose(
            values: AskSettings.tokenChoices,
            current: s.limits.tokens,
            label: (n) => l.askTokensValue(thousands(n)),
            onChosen: (n) => state.change(
              (s) => s.copyWith(
                limits: AskLimits(steps: s.limits.steps, tokens: n),
              ),
            ),
          ),
        ),
        SwitchLine(
          title: l.askKeep,
          searchId: 'ask.keep',
          hint: l.askKeepHint,
          value: s.keepConversations,
          onChanged: (v) => unawaited(state.change((s) => s.copyWith(keep: v))),
        ),
        const SizedBox(height: MTSpace.lg),
        for (final note in [l.askNoteCited, l.askNoteLocal, l.askNotePrivate])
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

  Future<void> _pickModel(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final m = await pickModel(context, current: current);
    if (m == null || m.isEmpty) return;
    await ref
        .read(aiProviderStateProvider.notifier)
        .change((s) => s.copyWith(models: {...s.models, AiTask.questions: m}));
  }
}

/// "Edit" beside a limit: a short menu of the values offered, at the
/// button.
class _Choose extends StatelessWidget {
  const _Choose({
    required this.values,
    required this.current,
    required this.label,
    required this.onChosen,
  });

  final List<int> values;
  final int current;
  final String Function(int value) label;
  final Future<void> Function(int value) onChosen;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    return Builder(
      builder: (context) => MTLinkButton(
        label: l.aiProviderEdit,
        onPressed: () async {
          final box = context.findRenderObject()! as RenderBox;
          final at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
          final chosen = await showEmberMenu<int>(context, at, [
            for (final v in values)
              EmberMenuEntry(v, v == current ? MTIcons.check : null, label(v)),
          ]);
          if (chosen != null) await onChosen(chosen);
        },
      ),
    );
  }
}
