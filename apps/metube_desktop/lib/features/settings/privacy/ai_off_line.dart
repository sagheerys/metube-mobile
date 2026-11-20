import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/privacy_data.dart';

/// **"Stop all AI"**, at the head of the AI settings: on means AI works.
/// Read by a screen reader as the switch of the whole group, by the
/// group's name, so on and off mean what they say.
class AiGroupSwitch extends ConsumerWidget {
  const AiGroupSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final off = ref.watch(aiOffProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (off)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: MTSpace.xs),
            child: Text(
              l.aiAllStopped,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.err, fontWeight: FontWeight.w700),
            ),
          ),
        MTSwitch(
          value: !off,
          semanticLabel: l.settingsGroupAi,
          onChanged: (on) =>
              unawaited(ref.read(aiOffProvider.notifier).set(!on)),
        ),
      ],
    );
  }
}

/// The line at the top of an AI page while everything is stopped, so the
/// page never looks as if it works when it does not.
class AiOffBanner extends ConsumerWidget {
  const AiOffBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(aiOffProvider)) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.err.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(MTCorners.desktop.card),
          border: Border.all(color: p.err.withValues(alpha: 0.4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(MTSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MTIcon(MTIcons.pause, size: 16, color: p.err),
              const SizedBox(width: MTSpace.sm),
              Expanded(
                child: Text(
                  l.aiAllStoppedBody,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(width: MTSpace.sm),
              const AiGroupSwitch(),
            ],
          ),
        ),
      ),
    );
  }
}
