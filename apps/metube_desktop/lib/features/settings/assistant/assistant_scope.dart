import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import '../../../data/link/link_snapshot.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/pill.dart';
import '../../../shell/shell_metrics.dart';
import 'assistant_pane.dart';

/// "What the assistant sees": folders and tags the user picks (the
/// default, starting empty), or the whole library.
class LinkScopeSection extends ConsumerWidget {
  const LinkScopeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(linkSettingsProvider);
    final notifier = ref.read(linkSettingsProvider.notifier);
    final reach = ref.watch(linkReachProvider);
    final chosen = [
      for (final f in settings.folders) (MTIcons.folder, f),
      for (final t in settings.tags) (MTIcons.tags, t),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(l.desktopAssistantScope, searchId: 'link.scope'),
        const SizedBox(height: MTSpace.sm),
        Wrap(
          spacing: MTSpace.xs,
          runSpacing: MTSpace.xs,
          children: [
            EmberPill(
              label: l.desktopAssistantChosen,
              selected: !settings.whole,
              onTap: () => unawaited(notifier.setWhole(false)),
            ),
            EmberPill(
              label: l.desktopAssistantWhole,
              selected: settings.whole,
              onTap: () => unawaited(notifier.setWhole(true)),
            ),
          ],
        ),
        const SizedBox(height: MTSpace.sm),
        if (!settings.whole)
          if (chosen.isEmpty)
            _EmptyChoice(onPick: () => unawaited(showLinkScopeDialog(context)))
          else
            Wrap(
              spacing: MTSpace.xs,
              runSpacing: MTSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (icon, name) in chosen)
                  _Chip(icon: icon, label: name),
                MTLinkButton(
                  label: l.desktopAssistantChange,
                  icon: MTIcons.edit,
                  onPressed: () => unawaited(showLinkScopeDialog(context)),
                ),
              ],
            ),
        if (reach != null && !(settings.scope.isEmpty)) ...[
          const SizedBox(height: MTSpace.xs),
          Text(
            l.desktopAssistantReach(reach.shared, reach.total, reach.withText),
            style: text.bodySmall?.copyWith(color: p.ink2),
          ),
        ],
        const SizedBox(height: MTSpace.xs),
        Text(
          l.desktopAssistantScopeNote,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final MTIconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MTCorners.desktop.chip),
        border: Border.all(color: p.line2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.sm,
          vertical: MTSpace.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MTIcon(icon, size: 14, color: p.ink3),
            const SizedBox(width: MTSpace.xs),
            Text(
              label,
              textDirection: mtTextDirectionOf(
                label,
                Directionality.of(context),
              ),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: p.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChoice extends StatelessWidget {
  const _EmptyChoice({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MTCorners.desktop.card),
        border: Border.all(color: p.line2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(MTSpace.md),
        child: LinkRowLayout(
          action: MTLinkButton(
            label: l.desktopAssistantPick,
            icon: MTIcons.plus,
            onPressed: onPick,
          ),
          children: [
            Expanded(
              child: Text(
                l.desktopAssistantEmpty,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: p.ink2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The folders and tags to share, side by side; the count of clips
/// chosen follows every tick, and the choice applies at once.
Future<void> showLinkScopeDialog(BuildContext context) =>
    showEmberDialog<void>(context: context, builder: (_) => const _Picker());

class _Picker extends ConsumerWidget {
  const _Picker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(linkSettingsProvider);
    final notifier = ref.read(linkSettingsProvider.notifier);
    final entries = ref.watch(linkEntriesProvider).valueOrNull ?? const [];
    final folders = _counts(entries.map((e) => e.folder).nonNulls);
    final tags = _counts(entries.expand((e) => e.tags));
    final reach = ref.watch(linkReachProvider);

    Widget column(
      String title,
      String empty,
      MTIconData icon,
      List<(String, int)> items,
      Set<String> picked,
      void Function(Set<String>) save,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: text.labelMedium?.copyWith(color: p.ink3)),
        const SizedBox(height: MTSpace.xs),
        if (items.isEmpty)
          Text(empty, style: text.bodySmall?.copyWith(color: p.ink3))
        else
          for (final (name, count) in items)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: picked.contains(name),
              secondary: Text(
                '$count',
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
              title: Row(
                children: [
                  MTIcon(icon, size: 14, color: p.ink3),
                  const SizedBox(width: MTSpace.xs),
                  Flexible(
                    child: Text(
                      name,
                      overflow: TextOverflow.ellipsis,
                      textDirection: mtTextDirectionOf(
                        name,
                        Directionality.of(context),
                      ),
                      style: text.bodySmall?.copyWith(color: p.ink),
                    ),
                  ),
                ],
              ),
              onChanged: (on) => save(
                on == true ? {...picked, name} : ({...picked}..remove(name)),
              ),
            ),
      ],
    );

    return AlertDialog(
      title: Text(l.desktopAssistantScope),
      content: SizedBox(
        width: EmberShellSize.wideDialog * 0.75,
        child: SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: column(
                  l.desktopFolders,
                  l.desktopAssistantNoFolders,
                  MTIcons.folder,
                  folders,
                  settings.folders,
                  (f) => unawaited(
                    notifier.setChoice(folders: f, tags: settings.tags),
                  ),
                ),
              ),
              const SizedBox(width: MTSpace.lg),
              Expanded(
                child: column(
                  l.tags,
                  l.desktopAssistantNoTags,
                  MTIcons.tags,
                  tags,
                  settings.tags,
                  (t) => unawaited(
                    notifier.setChoice(folders: settings.folders, tags: t),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (reach != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: MTSpace.md),
            child: Text(
              l.desktopAssistantChosenCount(reach.shared),
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.done),
        ),
      ],
    );
  }
}

/// Each name with how many clips carry it, the largest first.
List<(String, int)> _counts(Iterable<String> names) {
  final counts = <String, int>{};
  for (final n in names) {
    counts[n] = (counts[n] ?? 0) + 1;
  }
  return [for (final e in counts.entries) (e.key, e.value)]
    ..sort((a, b) => b.$2.compareTo(a.$2));
}
