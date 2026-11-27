import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import 'assistant_pane.dart';

/// "Ready prompts": requests to paste into a linked assistant, in the
/// interface's language, with blanks between quotes for the clip, tag or
/// topic. They only ask for what the companion's tools can do, and the one
/// that saves a summary shows only while saving is allowed.
class LinkPromptsSection extends ConsumerWidget {
  const LinkPromptsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final save = ref.watch(linkSettingsProvider.select((s) => s.save));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(l.desktopAssistantPrompts, searchId: 'link.prompts'),
        const SizedBox(height: MTSpace.xs),
        Text(
          l.desktopAssistantPromptsHint,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: p.ink3),
        ),
        const SizedBox(height: MTSpace.xs),
        _PromptRow(
          icon: MTIcons.video,
          title: l.desktopAssistantPromptStyle,
          text: l.desktopAssistantPromptStyleText,
        ),
        _PromptRow(
          icon: MTIcons.sparkle,
          title: l.desktopAssistantPromptMake,
          text: l.desktopAssistantPromptMakeText,
        ),
        if (save)
          _PromptRow(
            icon: MTIcons.summary,
            title: l.desktopAssistantPromptSummary,
            text: l.desktopAssistantPromptSummaryText,
          ),
        _PromptRow(
          icon: MTIcons.search,
          title: l.desktopAssistantPromptFind,
          text: l.desktopAssistantPromptFindText,
        ),
      ],
    );
  }
}

/// One prompt: its name, the start of its text, and "Copy".
class _PromptRow extends StatelessWidget {
  const _PromptRow({
    required this.icon,
    required this.title,
    required this.text,
  });

  final MTIconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final type = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: p.line,
            width: MTThemeX.of(context).hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
        child: LinkRowLayout(
          action: MTLinkButton(
            label: l.desktopAssistantPromptCopy,
            icon: MTIcons.copy,
            onPressed: () => unawaited(_copy(context)),
          ),
          children: [
            MTIcon(icon, color: p.ink2),
            const SizedBox(width: MTSpace.md),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: type.bodyMedium?.copyWith(color: p.ink)),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.labelSmall?.copyWith(color: p.ink3),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      showMTNotice(
        context,
        message: context.mtl.desktopAssistantPromptCopied,
        icon: MTIcons.copy,
      );
    }
  }
}
