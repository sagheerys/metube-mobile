import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../router.dart';
import '../assistant/assistant_pane.dart' show LinkHeading;
import 'provider_wizard.dart';

/// Before any provider: what one is for, the setup, and the way for
/// someone with only a subscription.
class NoProvider extends StatelessWidget {
  const NoProvider({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.aiProviderHint, style: text.bodyMedium?.copyWith(color: p.ink2)),
        const SizedBox(height: MTSpace.lg),
        LinkHeading(l.aiProviderNoneTitle, searchId: 'ai.add'),
        const SizedBox(height: MTSpace.xs),
        Text(l.aiProviderNoneBody, style: text.bodyMedium),
        const SizedBox(height: MTSpace.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            icon: const MTIcon(MTIcons.plus, size: 16),
            label: Text(l.aiProviderAdd),
            onPressed: () => unawaited(openProviderWizard(context)),
          ),
        ),
        const SizedBox(height: MTSpace.lg),
        Divider(height: 1, color: p.line),
        const SizedBox(height: MTSpace.md),
        Text(
          l.aiProviderSubscriptionNote,
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: MTLinkButton(
            label: l.desktopAssistantTitle,
            icon: MTIcons.link,
            onPressed: () => context.go(EmberSettingsPane.assistant.route),
          ),
        ),
      ],
    );
  }
}
