import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/link/save_pending.dart';
import '../../data/link/save_waiting.dart';
import '../../router.dart';

/// The content of every page under a bar that says a linked assistant's
/// request waits for the user's approval: "A request from Claude Desktop
/// awaits your approval · Open".
///
/// **It stays** until the user opens the link page, sets it aside, or the
/// request is answered or withdrawn. A request waits for a person, and a
/// notice that left by itself after a few seconds would be missed by the
/// one who looked away. On the link page itself the requests are in view,
/// so there it is not shown, and being there counts as having opened it.
class WaitingFrame extends ConsumerWidget {
  const WaitingFrame(this.location, this.child, {super.key});

  final Uri location;
  final Widget child;

  static void _see(WidgetRef ref, List<PendingSave> saves) =>
      ref.read(seenSavesProvider.notifier).see([for (final s in saves) s.id]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(waitingSavesProvider);
    final here = location.path == EmberSettingsPane.assistant.route;
    if (here && waiting.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _see(ref, waiting);
      });
    }
    // The bar's place is always there, empty or not, so the page under it
    // keeps its state when the bar comes and goes.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (here || waiting.isEmpty)
          const SizedBox.shrink()
        else
          AssistantWaitingBar(
            waiting: waiting,
            onOpen: () {
              _see(ref, waiting);
              GoRouter.of(context).go(EmberSettingsPane.assistant.route);
            },
            onDismiss: () => _see(ref, waiting),
          ),
        Expanded(child: child),
      ],
    );
  }
}

/// The bar itself, in the accent's soft ground like the library's bar of
/// pointed clips.
class AssistantWaitingBar extends StatelessWidget {
  const AssistantWaitingBar({
    super.key,
    required this.waiting,
    required this.onOpen,
    required this.onDismiss,
  });

  final List<PendingSave> waiting;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final who = askedBy(waiting);
    final count = waiting.length;
    return ColoredBox(
      color: p.bg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MTSpace.xl,
          MTSpace.xs,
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
            padding: const EdgeInsetsDirectional.only(
              start: MTSpace.md,
              end: MTSpace.xxs,
              top: MTSpace.xxs,
              bottom: MTSpace.xxs,
            ),
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  MTIcon(MTIcons.link, size: 16, color: p.accentInk),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    // Read out when it comes, so a screen reader hears it.
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        who == null
                            ? l.desktopAssistantWaitingAny(count)
                            : l.desktopAssistantWaiting(count, who),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: p.ink),
                      ),
                    ),
                  ),
                  const SizedBox(width: MTSpace.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.3),
                    child: MTLinkButton(
                      label: l.desktopAssistantWaitingOpen,
                      icon: MTIcons.forward,
                      // The page opens the way the text reads.
                      matchTextDirection: true,
                      onPressed: onOpen,
                    ),
                  ),
                  MTShortcutTooltip(
                    message: l.dismiss,
                    child: IconButton(
                      onPressed: onDismiss,
                      visualDensity: VisualDensity.compact,
                      icon: MTIcon(
                        MTIcons.close,
                        size: MTDensity.desktop.icon,
                        color: p.ink2,
                        semanticLabel: l.dismiss,
                      ),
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
