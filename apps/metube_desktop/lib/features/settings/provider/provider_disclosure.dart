import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/provider_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import 'provider_usage.dart';

/// What leaves the device, the provider's own policy, and the sent log.
class ProviderDisclosure extends ConsumerWidget {
  const ProviderDisclosure({super.key, required this.settings});

  final AiProviderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final t = settings.template;
    final words = t.local
        ? l.aiProviderDisclosureLocal
        : '${l.aiProviderDisclosure} ${policyLine(l, t.policy)}';
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(words, style: text.labelSmall?.copyWith(color: p.ink3)),
          MTLinkButton(
            label: l.aiProviderSentLog,
            onPressed: () => unawaited(_showSent(context)),
          ),
        ],
      ),
    );
  }

  Future<void> _showSent(BuildContext context) => showEmberDialog<void>(
    context: context,
    builder: (_) => const _SentDialog(),
  );
}

class _SentDialog extends ConsumerWidget {
  const _SentDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final sent = ref.watch(aiSentProvider).valueOrNull ?? const <AiSent>[];
    return AlertDialog(
      title: Text(l.aiProviderSentLog),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        height: sent.isEmpty ? null : 360,
        child: sent.isEmpty
            ? Text(l.aiProviderSentEmpty)
            : ListView(
                children: [
                  for (final s in sent)
                    ListTile(
                      dense: true,
                      title: Text(
                        l.aiProviderSentLine(
                          _taskLabel(l, s.task),
                          s.input + s.output,
                        ),
                      ),
                      subtitle: Text(
                        mtMetaLine([
                          s.host,
                          s.model,
                          mtTimeAgo(context, s.at.toLocal()),
                        ]),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.mtl.done),
        ),
      ],
    );
  }
}

String _taskLabel(MTLocalizations l, String task) =>
    switch (AiTask.values.asNameMap()[task]) {
      final t? => taskName(l, t),
      null => task,
    };
