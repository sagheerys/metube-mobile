import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../stats/stats_page.dart' show westernDigits;

/// "View the card": what the assistant got about a clip's style, exactly,
/// read from the card Ember wrote beside the clip's frames. Read only.
/// The card is read before the dialog opens, so it opens whole.
Future<void> showStyleCardDialog(
  BuildContext context,
  PrepareFiles? files,
  PrepareStatus job,
  String title,
) async {
  final card = await files?.readStyle(job.clip);
  if (!context.mounted) return;
  await showEmberDialog<void>(
    context: context,
    builder: (_) =>
        StyleCardDialog(job: job, title: title, card: card, files: files),
  );
}

/// The dialog itself, given the card read (null once it was erased).
class StyleCardDialog extends StatelessWidget {
  const StyleCardDialog({
    super.key,
    required this.job,
    required this.title,
    required this.card,
    required this.files,
  });

  final PrepareStatus job;
  final String title;
  final StyleCard? card;
  final PrepareFiles? files;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final card = this.card, files = this.files;
    final (direction, align) = mtForeignLine(context, title);
    return AlertDialog(
      title: Text(l.desktopStyleCardTitle),
      content: SizedBox(
        width: EmberShellSize.wideDialog * 0.75,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                textDirection: direction,
                textAlign: align,
                style: text.bodyMedium?.copyWith(
                  color: p.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: MTSpace.xxs),
              Text(
                card == null ? l.desktopStyleCardGone : l.desktopStyleCardLead,
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
              if (card != null && files != null) ..._rows(context, card, files),
            ],
          ),
        ),
      ),
      actions: [
        if (job.expiresAt case final end?)
          Text(
            l.desktopAssistantPreparedErasedIn(
              end.difference(DateTime.now().toUtc()).inHours,
            ),
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }

  List<Widget> _rows(BuildContext context, StyleCard card, PrepareFiles files) {
    final l = context.mtl;
    String sec(int ms) => westernDigits((ms / 1000).toStringAsFixed(1));
    final scenes = card.sceneLengths;
    return [
      _Row(
        label: l.desktopStyleCardScenesLabel,
        lines: [
          mtMetaLine([
            l.desktopStyleCardChanges(card.changes.length, sec(card.lengthMs)),
            if (scenes.isNotEmpty)
              l.desktopStyleCardScenes(
                sec(scenes.reduce((a, b) => a + b) ~/ scenes.length),
                sec(scenes.reduce((a, b) => a < b ? a : b)),
                sec(scenes.reduce((a, b) => a > b ? a : b)),
              ),
          ]),
        ],
        note: l.desktopStyleCardScenesNote,
        extra: _Timeline(card: card),
      ),
      _Row(
        label: l.desktopStyleCardMotionLabel,
        lines: [l.desktopStyleCardBursts(card.bursts.length)],
        note: l.desktopStyleCardBurstsNote,
        extra: Wrap(
          spacing: MTSpace.xs,
          runSpacing: MTSpace.xs,
          children: [
            for (var i = 0; i < card.bursts.length; i++)
              ClipRRect(
                borderRadius: BorderRadius.circular(MTRadius.thumb),
                child: Image.file(
                  files.burstOf(job.clip, i),
                  height: MTSpace.xxl * 3,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
          ],
        ),
      ),
      if (card.words case final w?)
        _Row(
          label: l.desktopStyleCardSpeechLabel,
          lines: [
            mtMetaLine([
              l.desktopStyleCardWordsRate(westernDigits('${w.perSecond}')),
              if (w.perWord)
                l.desktopStyleCardWordTimed
              else
                l.desktopStyleCardLineTimed,
            ]),
          ],
        ),
      if (card.screen case final s?)
        _Row(
          label: l.desktopStyleCardScreenLabel,
          lines: [
            if (s.lines == 0)
              l.desktopStyleCardScreenNone
            else
              l.desktopStyleCardScreenLines(
                s.lines,
                westernDigits(
                  '${(s.lines * 600000 / card.lengthMs).round() / 10}',
                ),
              ),
          ],
        ),
      if (card.colours.isNotEmpty)
        _Row(
          label: l.desktopStyleCardColoursLabel,
          lines: const [],
          extra: _Swatches(colours: card.colours),
        ),
      if (card.silencePercent != null || card.speechPercent != null)
        _Row(
          label: l.desktopStyleCardSoundLabel,
          lines: [
            mtMetaLine([
              if (card.silencePercent case final s?)
                l.desktopStyleCardSilence(s),
              if (card.speechPercent case final s?) l.desktopStyleCardSpeech(s),
            ]),
          ],
          note: l.desktopStyleCardSoundNote,
        ),
    ];
  }
}

/// One measurement: its name, its numbers, and what they leave out.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.lines, this.note, this.extra});

  final String label;
  final List<String> lines;
  final String? note;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: MTSpace.md),
      padding: const EdgeInsets.only(top: MTSpace.sm),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.labelMedium?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final line in lines)
            Text(line, style: text.bodySmall?.copyWith(color: p.ink2)),
          if (extra case final e?) ...[const SizedBox(height: MTSpace.xs), e],
          if (note case final n?)
            Padding(
              padding: const EdgeInsets.only(top: MTSpace.xxs),
              child: Text(n, style: text.labelSmall?.copyWith(color: p.ink3)),
            ),
        ],
      ),
    );
  }
}

/// The clip from start to end: a mark at each change, the bursts shaded.
/// Time runs the way the reading does, as the player's own bar.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.card});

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
                  width: burstWidth < 2 ? 2 : burstWidth,
                  child: ColoredBox(color: p.accentSoft),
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

class _Swatches extends StatelessWidget {
  const _Swatches({required this.colours});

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
