import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../stats/stats_page.dart' show westernDigits;

/// The clip from start to end: a mark at each change, the bursts shaded.
/// Time runs the way the reading does, as the player's own bar.
class StyleTimeline extends StatelessWidget {
  const StyleTimeline({super.key, required this.card});

  final StyleCard card;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return LayoutBuilder(
      builder: (context, box) {
        double at(int ms) => box.maxWidth * (ms / card.lengthMs).clamp(0, 1);
        final burstWidth = at(StyleLimits.burstSpan.inMilliseconds);
        return SizedBox(
          height: MTSpace.lg,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.cardAlt,
                    borderRadius: BorderRadius.circular(MTRadius.badge),
                  ),
                ),
              ),
              for (final b in card.bursts)
                PositionedDirectional(
                  start: at(b.first),
                  top: 0,
                  bottom: 0,
                  // A second is a sliver of a long clip; shaded wider than
                  // that and in the action colour, or it does not show.
                  width: burstWidth < MTSpace.xs ? MTSpace.xs : burstWidth,
                  child: ColoredBox(color: p.accent.withValues(alpha: 0.4)),
                ),
              for (final ms in card.changes)
                PositionedDirectional(
                  start: at(ms),
                  top: 0,
                  bottom: 0,
                  width: 1.5,
                  child: ColoredBox(color: p.ink2),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The clip's main colours, each with its share.
class StyleSwatches extends StatelessWidget {
  const StyleSwatches({super.key, required this.colours});

  final List<StyleColour> colours;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: MTSpace.md,
      runSpacing: MTSpace.xs,
      children: [
        for (final c in colours)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: MTSpace.lg,
                height: MTSpace.lg,
                decoration: BoxDecoration(
                  // The clip's own colour, measured: not one of the app's.
                  color: Color(0xFF000000 | c.rgb),
                  borderRadius: BorderRadius.circular(MTRadius.badge),
                  border: Border.all(color: p.line),
                ),
              ),
              const SizedBox(width: MTSpace.xxs),
              Text(
                '${westernDigits('${c.percent}')}%',
                style: text.labelSmall?.copyWith(color: p.ink2),
              ),
            ],
          ),
      ],
    );
  }
}
