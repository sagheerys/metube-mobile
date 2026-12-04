import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/link/point_worker.dart';
import 'pointed.dart';

/// "Pointed out by Claude Desktop · 3 clips · 1 of 3 ‹ › · Clear", under
/// the library's heading while an assistant's marks are shown. The arrows
/// step through the clips as a find bar steps through matches; Clear lets
/// go of the marks and nothing else.
class PointedBar extends ConsumerWidget {
  const PointedBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pointed = ref.watch(pointWorkerProvider);
    if (pointed == null) return const SizedBox.shrink();
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final who = pointed.assistant;
    final line = mtMetaLine([
      who == null
          ? l.desktopAssistantPointedByAny
          : l.desktopAssistantPointedBy(who),
      l.transcriptsClips(pointed.urls.length),
    ]);
    final place = PointedScroll.placeOf(context);
    // Over the page's own ground: the night accent is see-through, and the
    // list scrolls under the pinned heading.
    return ColoredBox(
      color: p.bg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MTSpace.xl,
          0,
          MTSpace.xl,
          MTSpace.xs,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.accentSoft,
            borderRadius: BorderRadius.circular(MTCorners.desktop.card),
            border: Border.all(color: p.accent.withValues(alpha: 0.4)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MTSpace.md,
              vertical: MTSpace.xs,
            ),
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  MTIcon(MTIcons.sparkle, size: 16, color: p.accentInk),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    child: Text(
                      line,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: p.ink),
                    ),
                  ),
                  if (place != null) ...[
                    const SizedBox(width: MTSpace.sm),
                    _Steps(place: place),
                  ],
                  const SizedBox(width: MTSpace.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4),
                    child: MTLinkButton(
                      label: l.desktopAssistantPointedClear,
                      icon: MTIcons.close,
                      onPressed: ref.read(pointWorkerProvider.notifier).clear,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "1 of 3" between the arrow back and the arrow on. The arrows point
/// along the reading direction, so in Arabic "previous" points right.
class _Steps extends StatelessWidget {
  const _Steps({required this.place});

  final PointedPlace place;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    Widget arrow(MTIconData icon, String label, String keys, int by) =>
        MTShortcutTooltip(
          message: label,
          shortcut: keys,
          child: IconButton(
            onPressed: () => place.step(by),
            visualDensity: VisualDensity.compact,
            icon: MTIcon(
              icon,
              size: MTDensity.desktop.icon,
              color: p.accentInk,
              semanticLabel: label,
              matchTextDirection: true,
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Read out as it changes, so a screen reader hears where it went.
        Semantics(
          liveRegion: true,
          child: Text(
            l.desktopAssistantPointedPosition(place.at + 1, place.count),
            style: Theme.of(context).textTheme.labelMedium?.tabular
                .copyWith(color: p.ink2),
          ),
        ),
        arrow(MTIcons.back, l.desktopAssistantPointedPrevious, 'Shift+F3', -1),
        arrow(MTIcons.forward, l.desktopAssistantPointedNext, 'F3', 1),
      ],
    );
  }
}
