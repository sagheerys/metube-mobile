import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'ai_failure_text.dart';
import 'provider_dialogs.dart';
import 'provider_parts.dart';
import 'provider_wizard.dart';

/// Step 1: the provider, cloud ones first, then those on the network.
class ChooseStep extends StatelessWidget {
  const ChooseStep({super.key, required this.chosen, required this.onChoose});

  final AiTemplate? chosen;
  final ValueChanged<AiTemplate> onChoose;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    Widget option(AiTemplate t) => RadioListTile<String>(
      value: t.id,
      contentPadding: EdgeInsets.zero,
      title: Text(t.custom ? l.aiTemplateOther : t.name),
      // The one a newcomer is pointed to says so before its line, in the
      // accent: the name itself stays the provider's own.
      subtitle: Text.rich(
        TextSpan(
          children: [
            if (t == AiTemplates.recommended)
              TextSpan(
                text: '${l.aiWizardRecommended} · ',
                style: TextStyle(color: p.accent, fontWeight: FontWeight.w700),
              ),
            TextSpan(text: templateHint(l, t)),
          ],
        ),
        style: text.labelSmall?.copyWith(
          color: t.policy == AiPolicy.freeKeyTrains ? p.err : p.ink3,
        ),
      ),
    );
    return RadioGroup<String>(
      groupValue: chosen?.id,
      onChanged: (id) {
        if (AiTemplates.byId(id ?? '') case final t?) onChoose(t);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Bullet(l.aiWizardSubscription, icon: MTIcons.alert),
          const SizedBox(height: MTSpace.md),
          Text(l.aiWizardCloudGroup, style: text.titleSmall),
          for (final t in AiTemplates.cloud) option(t),
          const SizedBox(height: MTSpace.sm),
          Text(l.aiWizardLocalGroup, style: text.titleSmall),
          for (final t in AiTemplates.onNetwork) option(t),
          option(AiTemplates.other),
        ],
      ),
    );
  }
}

/// Step 2 with a key: where to make one, three things to do first, the
/// field.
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
        Text(l.aiWizardKeyCreate),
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
          Bullet(tip),
        const SizedBox(height: MTSpace.md),
        Text(l.aiWizardKeyField, style: text.labelLarge),
        KeyField(controller: controller, onChanged: (_) => onChanged()),
        if (foreign)
          Text(
            l.aiWizardKeyForeign,
            style: text.labelSmall?.copyWith(color: p.err),
          ),
        const SizedBox(height: MTSpace.xs),
        Text(
          '${l.aiWizardKeyNotePhone} ${l.aiKeyClipboardNote}',
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

/// Step 2 for a program on the network: its address in the home, never
/// localhost, which on the phone is the phone itself.
class AddressStep extends StatelessWidget {
  const AddressStep({
    super.key,
    required this.address,
    required this.proxyKey,
    required this.local,
    required this.onChanged,
    this.problem,
  });

  final TextEditingController address;
  final TextEditingController proxyKey;
  final bool local;
  final String? problem;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: address,
          textDirection: TextDirection.ltr,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l.aiWizardAddressFieldPhone,
            hintText: 'http://192.168.1.20:11434',
            errorText: problem,
          ),
          onChanged: (_) => onChanged(),
        ),
        if (local)
          for (final note in [
            l.aiWizardLocalPhoneAddress,
            l.aiWizardLocalListens,
            l.aiWizardLocalOpen,
          ])
            Bullet(note),
        const SizedBox(height: MTSpace.md),
        Text(l.aiWizardProxyKey, style: text.labelLarge),
        KeyField(
          controller: proxyKey,
          hint: l.aiWizardProxyKeyHint,
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}

/// Step 3: what the test found, line by line, and the cure where it
/// stopped.
class TestStep extends StatelessWidget {
  const TestStep({super.key, required this.draft, required this.onRetest});

  final WizardDraft draft;
  final VoidCallback onRetest;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final report = draft.report;
    if (draft.testing || report == null) {
      return Column(
        children: [
          const MTSpinner(size: 24),
          const SizedBox(height: MTSpace.sm),
          Text(draft.local ? l.aiProviderTestLoading : l.aiProviderTesting),
        ],
      );
    }
    final host = mtName(draft.settings().endpoint.host);
    String label(AiCheckLine line) => switch ((line.step, line.ok)) {
      (AiCheckStep.reach, true) => l.aiCheckReach(host),
      (AiCheckStep.reach, false) => l.aiCheckReachFailed(host),
      (AiCheckStep.key, true) => draft.local ? l.aiCheckKeyLocal : l.aiCheckKey,
      (AiCheckStep.key, false) => l.aiCheckKeyFailed,
      (AiCheckStep.models, true) => l.aiCheckModels,
      (AiCheckStep.models, false) => l.aiCheckModelsFailed,
      (AiCheckStep.structured, true) => l.aiCheckStructured,
      (AiCheckStep.structured, false) => l.aiCheckStructuredFailed,
    };
    final failure = report.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in report.lines)
          Bullet(label(line), icon: line.ok ? MTIcons.check : MTIcons.close),
        if (failure != null) ...[
          const SizedBox(height: MTSpace.sm),
          Text(
            aiFailureTextFor(l, failure, local: draft.local),
            style: text.bodySmall?.copyWith(color: p.err),
          ),
          Wrap(
            spacing: MTSpace.md,
            children: [
              MTLinkButton(
                label: l.aiWizardRetest,
                icon: MTIcons.refresh,
                onPressed: onRetest,
              ),
              MTLinkButton(
                label: l.aiCopyErrorDetails,
                icon: MTIcons.copy,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: failure.details));
                  if (context.mounted) {
                    showMTSnack(context, l.aiErrorDetailsCopied);
                  }
                },
              ),
            ],
          ),
        ],
      ],
    );
  }
}
