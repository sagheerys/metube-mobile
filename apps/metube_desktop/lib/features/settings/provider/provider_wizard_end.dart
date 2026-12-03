import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_usage.dart' show policyLine, taskName;
import 'provider_wizard.dart';
import 'provider_wizard_steps.dart' show WizardBullet;

/// Step 4: a model for each job, from those the provider listed.
class ModelsStep extends StatelessWidget {
  const ModelsStep({super.key, required this.draft, required this.onChanged});

  final WizardDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final listed = [
      for (final m in draft.report?.models ?? const <AiModel>[]) m.id,
    ];
    String cost(AiTask t) => switch (t) {
      AiTask.summary => l.aiTaskSummaryCost,
      AiTask.tags => l.aiTaskTagsCost,
      AiTask.translation => l.aiTaskTranslationCost,
      AiTask.questions => l.aiTaskQuestionsCost,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final task in AiTask.chosenAtSetup) ...[
          const SizedBox(height: MTSpace.sm),
          Text(taskName(l, task), style: text.labelLarge),
          Text(cost(task), style: text.labelSmall?.copyWith(color: p.ink3)),
          if (listed.isEmpty)
            TextFormField(
              initialValue: draft.models[task],
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(hintText: l.aiWizardTypeModel),
              onChanged: (v) {
                draft.models[task] = v.trim();
                onChanged();
              },
            )
          else
            DropdownButton<String>(
              isExpanded: true,
              value: listed.contains(draft.models[task])
                  ? draft.models[task]
                  : null,
              items: [
                for (final id in listed)
                  DropdownMenuItem(
                    value: id,
                    child: Text(
                      id == draft.template?.models[task]
                          ? '$id · ${l.aiWizardRecommended}'
                          : id,
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v == null) return;
                draft.models[task] = v;
                onChanged();
              },
            ),
        ],
        const SizedBox(height: MTSpace.md),
        WizardBullet(l.aiWizardNoCharge),
      ],
    );
  }
}

/// Step 5: what leaves the device, and this provider's own policy.
class DisclosureStep extends StatelessWidget {
  const DisclosureStep({super.key, required this.settings});

  /// The provider as it would be saved: its address decides whether the
  /// text stays home, not the template alone.
  final AiProviderSettings settings;

  AiTemplate get template => settings.template;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    Widget part(String title, String body, MTIconData icon) => Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MTIcon(icon, size: 16, color: p.ink2),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.labelLarge),
                Text(body, style: text.bodySmall?.copyWith(color: p.ink2)),
              ],
            ),
          ),
        ],
      ),
    );
    if (settings.local) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          part(l.aiWizardSentTitle, l.aiProviderDisclosureLocal, MTIcons.lock),
          part(l.aiWizardYouSeeTitle, l.aiWizardYouSeeBody, MTIcons.list),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        part(l.aiWizardSentTitle, l.aiWizardSentBody, MTIcons.check),
        part(l.aiWizardNotSentTitle, l.aiWizardNotSentBody, MTIcons.close),
        part(
          l.aiWizardPolicyTitle(mtName(template.custom ? '' : template.name)),
          policyLine(l, settings.policy),
          MTIcons.shield,
        ),
        part(l.aiWizardYouSeeTitle, l.aiWizardYouSeeBody, MTIcons.list),
        const SizedBox(height: MTSpace.md),
        Text(
          l.aiWizardFeaturesOff,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}
