import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart' show ScreenFinding;
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_ui/mt_ui.dart';

/// A small heading over a part of what the screen holds.
class ScreenHeading extends StatelessWidget {
  const ScreenHeading(this.text, {super.key, this.icon});

  final String text;
  final MTIconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.md, bottom: MTSpace.xs),
      child: Row(
        children: [
          if (icon case final i?) ...[
            MTIcon(i, size: 18, color: p.ink2),
            const SizedBox(width: MTSpace.xs),
          ],
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: p.ink2, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// One kind of finding with its count, each with copy. Nothing when there
/// is none of that kind.
///
/// A link is copied, never opened: it was read off someone else's video
/// and may be a lure, and copying puts the user's eye on the whole address
/// before any browser does.
class ScreenFindingGroup extends StatelessWidget {
  const ScreenFindingGroup(
    this.title,
    this.items, {
    super.key,
    this.code = true,
  });

  final String title;
  final List<ScreenFinding> items;
  final bool code;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final p = MTThemeX.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeading(mtMetaLine([title, mtWesternDigits('${items.length}')])),
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.bg,
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(MTRadius.card),
          ),
          child: Column(
            children: [
              for (final (i, f) in items.indexed) ...[
                if (i > 0) Divider(height: 1, color: p.line),
                _Finding(finding: f, code: code),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Finding extends StatelessWidget {
  const _Finding({required this.finding, required this.code});

  final ScreenFinding finding;
  final bool code;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      // A row without buttons keeps the height of one with them.
      padding: EdgeInsetsDirectional.only(
        start: MTSpace.md,
        top: code ? 0 : MTSpace.sm,
        bottom: code ? 0 : MTSpace.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              finding.text,
              // Addresses and commands read left to right in any language.
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              maxLines: code ? 1 : 3,
              overflow: TextOverflow.ellipsis,
              style: code
                  ? text.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: p.ink,
                    )
                  : text.bodyMedium?.copyWith(color: p.ink),
            ),
          ),
          const SizedBox(width: MTSpace.xs),
          Text(
            mtFormatDuration(finding.at),
            textDirection: TextDirection.ltr,
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
          if (code)
            IconButton(
              tooltip: l.aiSummaryCopy,
              icon: MTIcon(MTIcons.copy, size: 18, color: p.ink2),
              onPressed: () => _copy(context, finding.text),
            )
          else
            const SizedBox(width: MTSpace.md),
        ],
      ),
    );
  }
}

void _copy(BuildContext context, String text) {
  unawaited(Clipboard.setData(ClipboardData(text: text)));
  showMTNotice(context, message: context.mtl.copiedToClipboard);
}

/// A passage long enough to be a prompt: four lines of it, and the whole
/// of it copied.
class ScreenPrompt extends StatelessWidget {
  const ScreenPrompt({super.key, required this.prompt});

  final ScreenFinding prompt;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.bg,
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(MTRadius.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(MTSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  prompt.text,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
                const SizedBox(height: MTSpace.xs),
                // A wrap, not a row: on a narrow phone the button goes
                // under the time rather than past the card's edge.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: MTSpace.sm,
                  children: [
                    Text(
                      mtFormatDuration(prompt.at),
                      textDirection: TextDirection.ltr,
                      style: text.labelSmall?.copyWith(color: p.ink3),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copy(context, prompt.text),
                      icon: const MTIcon(MTIcons.copy, size: 16),
                      label: Text(l.screenCopyPrompt),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
