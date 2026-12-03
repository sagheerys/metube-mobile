import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../shell/section_header.dart';
import 'stats_bars.dart';

/// A part of the page: its heading, with a link at its end when it has
/// one, over its card.
class StatsSection extends StatelessWidget {
  const StatsSection({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.card = true,
  });

  final String title;
  final Widget child;
  final Widget? action;

  /// False for a part that lays out cards of its own.
  final bool card;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: MTSpace.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmberSectionHeader(title: title, action: action),
        const SizedBox(height: MTSpace.md),
        if (card) StatsCard(child: child) else child,
      ],
    ),
  );
}

/// The page's card: the figures' frame, so every part reads as one
/// surface in day and night alike.
class StatsCard extends StatelessWidget {
  const StatsCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTCorners.desktop.card),
        border: Border.all(color: p.line, width: MTThemeX.of(context).hairline),
      ),
      child: Padding(
        padding:
            padding ??
            const EdgeInsets.symmetric(
              horizontal: MTSpace.lg,
              vertical: MTSpace.sm,
            ),
        child: child,
      ),
    );
  }
}

/// One line of "AI in your library": what, how much as words, the share
/// as a thin bar, and the way to do the rest when there is one.
class StatsAiRow extends StatelessWidget {
  const StatsAiRow({
    super.key,
    required this.title,
    required this.line,
    required this.share,
    this.action,
    this.first = false,
  });

  final String title;
  final String line;
  final double share;
  final Widget? action;

  /// The card's first row has no rule above it.
  final bool first;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final rule = BorderSide(
      color: p.line,
      width: MTThemeX.of(context).hairline,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: first ? BorderSide.none : rule),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
        child: LayoutBuilder(
          builder: (context, box) => _row(context, box.maxWidth),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, double width) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: text.bodyMedium?.copyWith(color: p.ink)),
              Text(line, style: text.bodySmall?.copyWith(color: p.ink3)),
              const SizedBox(height: MTSpace.xs),
              StatsMeter(share: share),
            ],
          ),
        ),
        if (action case final link?) ...[
          const SizedBox(width: MTSpace.md),
          // Its own width, up to half the row, where a large text
          // size ellipsizes it rather than pushing it out.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width / 2),
            child: link,
          ),
        ],
      ],
    );
  }
}

/// A card that says something and, at most, offers one step: AI before
/// it is set up, or while it is stopped.
class StatsNote extends StatelessWidget {
  const StatsNote({
    super.key,
    required this.title,
    required this.body,
    this.button,
  });

  final String title;
  final String body;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return StatsCard(
      padding: const EdgeInsets.all(MTSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleSmall?.copyWith(color: p.ink)),
          const SizedBox(height: MTSpace.xs),
          Text(body, style: text.bodySmall?.copyWith(color: p.ink2)),
          if (button case final b?) ...[const SizedBox(height: MTSpace.md), b],
        ],
      ),
    );
  }
}
