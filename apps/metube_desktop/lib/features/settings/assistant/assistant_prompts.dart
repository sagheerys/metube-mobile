import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import 'assistant_pane.dart';

/// "What you can do with the link": the real uses of a linked assistant,
/// each with a ready prompt to paste into it, in the interface's language.
/// The prompts work on the clips the user selected in the library, with a
/// blank between brackets for when none is; they only ask for what the
/// companion's tools can do, and the card says plainly what the assistant
/// cannot (hear the sound, watch the whole video, make the video itself).
/// Tidying, which asks to save, shows only while saving is allowed.
class LinkPromptsSection extends ConsumerWidget {
  const LinkPromptsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final type = Theme.of(context).textTheme;
    final save = ref.watch(linkSettingsProvider.select((s) => s.save));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(l.desktopAssistantUses, searchId: 'link.prompts'),
        const SizedBox(height: MTSpace.xs),
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(MTCorners.desktop.card),
            border: Border.all(
              color: p.line,
              width: MTThemeX.of(context).hairline,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MTSpace.lg,
              MTSpace.md,
              MTSpace.lg,
              MTSpace.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.desktopAssistantUsesLimits,
                  style: type.bodySmall?.copyWith(color: p.ink2),
                ),
                const SizedBox(height: MTSpace.sm),
                Text(
                  l.desktopAssistantPrompts,
                  style: type.labelMedium?.copyWith(color: p.ink),
                ),
                Text(
                  l.desktopAssistantPromptsHint,
                  style: type.labelSmall?.copyWith(color: p.ink3),
                ),
                const SizedBox(height: MTSpace.xs),
                _UseRow(
                  icon: MTIcons.list,
                  title: l.desktopAssistantPromptSteps,
                  use: l.desktopAssistantUseSteps,
                  prompt: l.desktopAssistantPromptStepsText,
                ),
                _UseRow(
                  icon: MTIcons.video,
                  title: l.desktopAssistantPromptStyle,
                  use: l.desktopAssistantUseStyle,
                  prompt: l.desktopAssistantPromptStyleText,
                ),
                _UseRow(
                  icon: MTIcons.sparkle,
                  title: l.desktopAssistantPromptMake,
                  use: l.desktopAssistantUseMake,
                  prompt: l.desktopAssistantPromptMakeText,
                ),
                _UseRow(
                  icon: MTIcons.search,
                  title: l.desktopAssistantPromptFind,
                  use: l.desktopAssistantUseFind,
                  prompt: l.desktopAssistantPromptFindText,
                ),
                _UseRow(
                  icon: MTIcons.reading,
                  title: l.desktopAssistantPromptStudy,
                  use: l.desktopAssistantUseStudy,
                  prompt: l.desktopAssistantPromptStudyText,
                  last: !save,
                ),
                if (save)
                  _UseRow(
                    icon: MTIcons.summary,
                    title: l.desktopAssistantPromptSummary,
                    use: l.desktopAssistantUseTidy,
                    prompt: l.desktopAssistantPromptSummaryText,
                    last: true,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One use: its prompt's name, what it gives, and "Copy", which copies the
/// whole prompt.
class _UseRow extends StatelessWidget {
  const _UseRow({
    required this.icon,
    required this.title,
    required this.use,
    required this.prompt,
    this.last = false,
  });

  final MTIconData icon;
  final String title;
  final String use;
  final String prompt;

  /// The card's own edge closes the last row; no hairline under it.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final type = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(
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
                    Text(use, style: type.labelSmall?.copyWith(color: p.ink3)),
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
    await Clipboard.setData(ClipboardData(text: prompt));
    if (context.mounted) {
      showMTNotice(
        context,
        message: context.mtl.desktopAssistantPromptCopied,
        icon: MTIcons.copy,
      );
    }
  }
}
