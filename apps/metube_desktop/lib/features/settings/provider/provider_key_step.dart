import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_dialogs.dart';
import 'provider_wizard_steps.dart' show WizardBullet;

/// The key field of step 2, with the hint that a key looks foreign.
class KeyStep extends StatelessWidget {
  const KeyStep({
    super.key,
    required this.template,
    required this.controller,
    required this.onChanged,
  });

  final AiTemplate template;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final page = template.keysPage;
    final foreign = template.looksForeign(AiSecret(controller.text).reveal());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.aiWizardKeyCreate, style: text.bodyMedium),
        if (page != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MTLinkButton(
              label: l.aiWizardOpenKeys,
              icon: MTIcons.external,
              onPressed: () => unawaited(openKeysPage(page)),
            ),
          ),
        const SizedBox(height: MTSpace.md),
        Text(l.aiWizardBeforePaste, style: text.titleSmall),
        for (final tip in [
          l.aiWizardTipOwnKey,
          l.aiWizardTipLimit,
          l.aiWizardTipScope,
        ])
          WizardBullet(tip),
        const SizedBox(height: MTSpace.md),
        Text(l.aiWizardKeyField, style: text.labelLarge),
        KeyField(
          controller: controller,
          autofocus: true,
          onChanged: (_) => onChanged(),
        ),
        if (foreign)
          Text(
            l.aiWizardKeyForeign,
            style: text.labelSmall?.copyWith(color: p.err),
          ),
        const SizedBox(height: MTSpace.xs),
        Text(
          '${l.aiWizardKeyNoteComputer} ${l.aiKeyClipboardNote}',
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}
