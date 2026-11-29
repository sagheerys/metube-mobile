import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../stats/stats_page.dart' show westernDigits;

/// The table itself: a row for each number, the shared column first.
class SharedTable extends StatelessWidget {
  const SharedTable({super.key, required this.numbers, required this.shared});

  final List<StyleNumbers?> numbers;
  final SharedStyle? shared;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final s = shared;
    String n(num v) => westernDigits('$v');
    String sec(int ms) =>
        l.desktopSharedCardSeconds(n((ms / 100).round() / 10));
    String range<T extends num>(StyleRange<T>? r, String Function(T) show) =>
        r == null
        ? ''
        : r.least == r.most
        ? show(r.least)
        : l.desktopSharedCardRange(show(r.least), show(r.most));
    String inMost(int count, int of) => l.desktopSharedCardInMost(count, of);

    final rows = <(String, String, List<String?>)>[
      (
        l.desktopSharedCardScene,
        s == null ? '' : range(s.averageSceneMs, sec),
        [for (final c in numbers) c == null ? null : sec(c.averageSceneMs)],
      ),
      (
        l.desktopSharedCardFirstChange,
        // When most never change scene, that is what they share: one
        // clip's second would read as the rule.
        s == null
            ? ''
            : s.noChange * 2 > s.studied
            ? mtMetaLine([
                l.desktopSharedCardNoChange,
                inMost(s.noChange, s.studied),
              ])
            : range(s.firstChangeMs, sec),
        [
          for (final c in numbers)
            c == null
                ? null
                : c.firstChangeMs == null
                ? l.desktopSharedCardNoChange
                : sec(c.firstChangeMs!),
        ],
      ),
      (
        l.desktopSharedCardWords,
        s == null ? '' : range(s.wordsPerSecond, n),
        [
          for (final c in numbers)
            c?.wordsPerSecond == null ? null : n(c!.wordsPerSecond!),
        ],
      ),
      (
        l.desktopSharedCardTiming,
        s == null || s.timed == 0
            ? ''
            : mtMetaLine([
                s.perWord * 2 > s.timed
                    ? l.desktopSharedCardEachWord
                    : l.desktopSharedCardLinesOnly,
                inMost(
                  s.perWord * 2 > s.timed ? s.perWord : s.timed - s.perWord,
                  s.timed,
                ),
              ]),
        [
          for (final c in numbers)
            c?.perWord == null
                ? null
                : c!.perWord!
                ? l.desktopSharedCardEachWord
                : l.desktopSharedCardLinesOnly,
        ],
      ),
      (
        l.desktopSharedCardScreen,
        s == null ? '' : range(s.screenPerMinute, n),
        [
          for (final c in numbers)
            c?.screenPerMinute == null ? null : n(c!.screenPerMinute!),
        ],
      ),
      (
        l.desktopSharedCardSpeech,
        s == null
            ? ''
            : range(s.speechPercent, (v) => l.desktopSharedCardPercent(n(v))),
        [
          for (final c in numbers)
            c?.speechPercent == null
                ? null
                : l.desktopSharedCardPercent(n(c!.speechPercent!)),
        ],
      ),
    ];
    final head = text.labelSmall?.copyWith(
      color: p.ink3,
      fontWeight: FontWeight.w700,
    );
    final body = text.bodySmall?.copyWith(color: p.ink2);
    final sharedStyle = text.bodySmall?.copyWith(
      color: p.ink,
      fontWeight: FontWeight.w700,
    );
    Widget cell(String value, TextStyle? style) => Padding(
      padding: const EdgeInsetsDirectional.only(
        end: MTSpace.sm,
        top: MTSpace.xxs,
        bottom: MTSpace.xxs,
      ),
      child: Text(value, style: style),
    );
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(horizontalInside: BorderSide(color: p.line)),
      children: [
        TableRow(
          children: [
            cell('', head),
            cell(l.desktopSharedCardShared, head),
            for (var i = 0; i < numbers.length; i++)
              cell(westernDigits('${i + 1}'), head),
          ],
        ),
        for (final (label, together, each) in rows)
          TableRow(
            children: [
              cell(label, head),
              cell(together, sharedStyle),
              for (final v in each) cell(v ?? '—', body),
            ],
          ),
        TableRow(
          children: [
            cell(l.desktopSharedCardColours, head),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
              child: SharedSwatches(
                colours: s?.colours ?? const [],
                of: s?.studied ?? 0,
              ),
            ),
            for (final c in numbers)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
                child: c == null
                    ? cell('—', body)
                    : SharedSwatches(
                        colours: [
                          for (final k in c.colours.take(3))
                            (rgb: k.rgb, clips: 0),
                        ],
                        of: 0,
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Colour squares; with [of], each says in how many of the clips it is.
class SharedSwatches extends StatelessWidget {
  const SharedSwatches({super.key, required this.colours, required this.of});

  final List<SharedColour> colours;
  final int of;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    Widget swatch(SharedColour c) => Container(
      width: MTSpace.md,
      height: MTSpace.md,
      decoration: BoxDecoration(
        // The clips' own colour, measured: not one of the app's.
        color: Color(0xFF000000 | c.rgb),
        borderRadius: BorderRadius.circular(MTRadius.badge),
        border: Border.all(color: p.line),
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: MTSpace.md),
      // With their counts the colours stand one under another: side by
      // side they widened the shared column until the last clip's column
      // left the dialog.
      child: of > 0
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in colours)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        swatch(c),
                        const SizedBox(width: MTSpace.xxs),
                        Text(
                          l.desktopSharedCardInMost(c.clips, of),
                          style: text.labelSmall?.copyWith(color: p.ink3),
                        ),
                      ],
                    ),
                  ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in colours) ...[
                  swatch(c),
                  const SizedBox(width: MTSpace.xs),
                ],
              ],
            ),
    );
  }
}
