import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show ScreenFinding, ScreenFindings;
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/screen/screen_data.dart';
import '../../shell/open_web_link.dart';

/// "On screen" above a clip's screen lines in the side panel: the
/// repositories, links, commands, prompts and skills it shows, each with a
/// copy, a link with open too, then the heading over every line written.
/// Nothing when the screen holds none of them.
class ScreenFindingsBlock extends StatelessWidget {
  const ScreenFindingsBlock({super.key, required this.screen});

  final ScreenText screen;

  @override
  Widget build(BuildContext context) {
    final found = ScreenFindings.of(screen);
    if (found.isEmpty) return const SizedBox.shrink();
    final l = context.mtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l.screenFound, icon: MTIcons.screenText),
        _Group(l.screenRepos, found.repos),
        _Group(l.screenLinks, found.links, link: true),
        _Group(l.screenCommands, found.commands),
        if (found.prompts.isNotEmpty)
          _Heading(
            mtMetaLine([
              l.screenPrompts,
              mtWesternDigits('${found.prompts.length}'),
            ]),
          ),
        for (final p in found.prompts) _Prompt(prompt: p),
        _Group(l.screenSkills, found.skills, code: false),
        const SizedBox(height: MTSpace.md),
        const Divider(height: 1),
        _Heading(l.screenAll),
      ],
    );
  }
}

/// Under a clip's screen lines: reads its screen again, replacing a
/// reading that came out poor.
class ScreenReadAgainLink extends ConsumerWidget {
  const ScreenReadAgainLink({super.key, required this.canonicalUrl});

  final String canonicalUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) => MTLinkButton(
    label: context.mtl.screenReadAgain,
    icon: MTIcons.refresh,
    onPressed: () => unawaited(_again(ref)),
  );

  Future<void> _again(WidgetRef ref) async {
    final items = await ref.read(libraryItemsProvider.future);
    final item = items.where((i) => i.canonicalUrl == canonicalUrl).firstOrNull;
    if (item != null) await ref.read(screenReaderProvider.notifier).read(item);
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.icon});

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
            MTIcon(i, size: 16, color: p.ink2),
            const SizedBox(width: MTSpace.xs),
          ],
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: p.ink2, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.items, {this.link = false, this.code = true});

  final String title;
  final List<ScreenFinding> items;
  final bool link;
  final bool code;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final p = MTThemeX.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(mtMetaLine([title, mtWesternDigits('${items.length}')])),
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(MTCorners.desktop.card),
          ),
          child: Column(
            children: [
              for (final (i, f) in items.indexed) ...[
                if (i > 0) Divider(height: 1, color: p.line),
                _Finding(finding: f, link: link, code: code),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Finding extends StatelessWidget {
  const _Finding({
    required this.finding,
    required this.link,
    required this.code,
  });

  final ScreenFinding finding;
  final bool link;
  final bool code;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      // A row without buttons keeps the height of one with them.
      padding: EdgeInsetsDirectional.only(
        start: MTSpace.sm,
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
                      fontFamily: 'Consolas',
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
          if (link)
            IconButton(
              tooltip: l.screenOpenLink,
              iconSize: 16,
              icon: MTIcon(MTIcons.external, size: 16, color: p.ink2),
              onPressed: () => unawaited(openWebLink(_webOf(finding.text))),
            ),
          if (code)
            IconButton(
              tooltip: l.aiSummaryCopy,
              iconSize: 16,
              icon: MTIcon(MTIcons.copy, size: 16, color: p.ink2),
              onPressed: () => _copy(context, finding.text),
            )
          else
            const SizedBox(width: MTSpace.sm),
        ],
      ),
    );
  }
}

/// A link read without its scheme, as a page address the browser opens.
String _webOf(String link) =>
    RegExp('^https?://', caseSensitive: false).hasMatch(link)
    ? link
    : 'https://$link';

void _copy(BuildContext context, String text) {
  unawaited(Clipboard.setData(ClipboardData(text: text)));
  showMTNotice(context, message: context.mtl.copiedToClipboard);
}

/// A passage long enough to be a prompt: three lines of it, and the whole
/// of it copied.
class _Prompt extends StatelessWidget {
  const _Prompt({required this.prompt});

  final ScreenFinding prompt;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.line),
        borderRadius: BorderRadius.circular(MTCorners.desktop.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(MTSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              prompt.text,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: p.ink),
            ),
            // A wrap: in a narrow panel the link goes under the time.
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
                MTLinkButton(
                  label: l.screenCopyPrompt,
                  icon: MTIcons.copy,
                  onPressed: () => _copy(context, prompt.text),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
