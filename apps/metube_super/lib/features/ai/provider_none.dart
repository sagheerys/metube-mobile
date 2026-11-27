import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_parts.dart';
import 'provider_wizard.dart';

/// Before any provider on this phone.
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
                  MTSettingFlash(
                    id: 'ai.add',
                    child: FilledButton(
                      onPressed: () => unawaited(openProviderWizard(context)),
                      child: Text(l.aiProviderAdd),
                    ),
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
