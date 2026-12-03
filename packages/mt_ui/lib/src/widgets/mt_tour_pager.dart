import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/bidi.dart';
import '../l10n/l10n.dart';
import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';
import 'mt_polish.dart';
import 'mt_route_motion.dart';
import 'mt_system_bars.dart';
import 'mt_tour_card.dart';

/// How a tour was left, other than by skipping it.
enum MTTourChoice { primary, allChanges, secondary }

/// The tour in a bottom sheet, for the phones. Returns what the reader
/// chose on the last card, or null when they skipped or swiped it away;
/// the app acts once the sheet has closed.
///
/// On the root navigator, like the other sheets that open by themselves,
/// so whoever checks what stands above the shell sees it.
Future<MTTourChoice?> showMTTourSheet(
  BuildContext context, {
  required String version,
  required List<MTTourCard> cards,
  required String primaryLabel,
}) => showMTSheet<MTTourChoice>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheet) => LayoutBuilder(
    builder: (sheet, constraints) => SizedBox(
      // A fixed height, so turning a card never makes the sheet jump.
      height: math.min(
        constraints.maxHeight,
        MediaQuery.sizeOf(sheet).height * _sheetCeiling,
      ),
      child: Padding(
        // The sheet always reaches the screen's edge, under the three
        // navigation buttons where a phone has them.
        padding: EdgeInsets.fromLTRB(
          MTSpace.xl,
          MTSpace.lg,
          MTSpace.xl,
          mtSheetBottomPad(sheet, MTSpace.lg),
        ),
        child: MTTourPager(
          version: version,
          cards: cards,
          primaryLabel: primaryLabel,
          onSkip: () => Navigator.pop(sheet),
          onAllChanges: () => Navigator.pop(sheet, MTTourChoice.allChanges),
          onPrimary: () => Navigator.pop(sheet, MTTourChoice.primary),
        ),
      ),
    ),
  ),
);

/// The most of the screen's height the sheet takes, as the other sheets.
const double _sheetCeiling = 0.85;

/// **"What's new" as cards that turn**: a picture, a title and a line
/// each, the page dots, and Skip / Next; the last card offers the release
/// notes and the app's own action instead.
///
/// [wide] sets the picture beside the text, for a dialog on a computer;
/// otherwise it stands above the text, for a phone's sheet. The pages run
/// in the reading direction, so in Arabic the next card comes from the
/// left, and the arrow keys follow the same direction.
class MTTourPager extends StatefulWidget {
  const MTTourPager({
    super.key,
    required this.version,
    required this.cards,
    required this.primaryLabel,
    required this.onSkip,
    required this.onAllChanges,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.wide = false,
  }) : assert(cards.length > 0);

  final String version;
  final List<MTTourCard> cards;
  final String primaryLabel;
  final VoidCallback onSkip;
  final VoidCallback onAllChanges;
  final VoidCallback onPrimary;

  /// A second way out on the last card, beside "All changes".
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool wide;

  @override
  State<MTTourPager> createState() => _MTTourPagerState();
}

class _MTTourPagerState extends State<MTTourPager> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final target = (_index + delta).clamp(0, widget.cards.length - 1);
    if (target == _index || !_pages.hasClients) return;
    final duration = mtMotionDuration(context, MTMotion.page);
    if (duration == Duration.zero) {
      _pages.jumpToPage(target);
    } else {
      _pages.animateToPage(target, duration: duration, curve: MTMotion.ease);
    }
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final key = event.logicalKey;
    final forward = rtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;
    final back = rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    if (key == forward) {
      _go(1);
    } else if (key == back) {
      _go(-1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    final pages = PageView.builder(
      controller: _pages,
      itemCount: cards.length,
      onPageChanged: (i) => setState(() => _index = i),
      itemBuilder: (_, i) => widget.wide
          ? MTTourText(card: cards[i], wide: true)
          : _PhonePage(card: cards[i]),
    );
    final column = LayoutBuilder(
      builder: (context, c) {
        List<Widget> around(Widget pages) => [
          _Header(version: widget.version, index: _index, total: cards.length),
          SizedBox(height: widget.wide ? MTSpace.xl : MTSpace.sm),
          pages,
          const SizedBox(height: MTSpace.md),
          Align(
            alignment: widget.wide
                ? AlignmentDirectional.centerStart
                : Alignment.center,
            child: _Dots(count: cards.length, index: _index),
          ),
          const SizedBox(height: MTSpace.md),
          _buttons(context),
        ];
        final roomy =
            c.maxHeight >= MediaQuery.textScalerOf(context).scale(_roomyHeight);
        if (roomy) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: around(Expanded(child: pages)),
          );
        }
        // A short screen at a large text size: the cards keep part of the
        // height and the rest scrolls, so the buttons can always be
        // reached rather than pushed off the sheet.
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: around(
              SizedBox(height: c.maxHeight * _tightPageShare, child: pages),
            ),
          ),
        );
      },
    );
    return Focus(
      autofocus: widget.wide,
      onKeyEvent: _onKey,
      child: widget.wide ? _wide(column) : column,
    );
  }

  /// The picture on the start side at its full height, and the column of
  /// text and buttons beside it. The picture follows the page rather than
  /// turning with it, so it can fill the dialog's side from top to foot.
  Widget _wide(Widget column) => LayoutBuilder(
    builder: (context, c) {
      const pad = MTSpace.lg;
      var height = math.max(0.0, c.maxHeight - 2 * pad);
      var width = height * mtTourPictureAspect;
      final cap = c.maxWidth * _widePictureShare;
      if (width > cap) {
        width = cap;
        height = width / mtTourPictureAspect;
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(pad),
            child: SizedBox(
              width: width,
              child: Center(
                child: SizedBox(
                  height: height,
                  child: AnimatedSwitcher(
                    duration: mtMotionDuration(context, MTMotion.reveal),
                    child: MTTourPicture(
                      key: ValueKey(_index),
                      card: widget.cards[_index],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                MTSpace.sm,
                MTSpace.xl,
                MTSpace.xl,
                MTSpace.lg,
              ),
              child: column,
            ),
          ),
        ],
      );
    },
  );

  Widget _buttons(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final quiet = TextButton.styleFrom(foregroundColor: p.ink2);
    final last = _index == widget.cards.length - 1;
    final secondary = widget.secondaryLabel;
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: MTSpace.sm,
      overflowSpacing: MTSpace.xxs,
      children: last
          ? [
              // The two quiet ways out stay together, and wrap together
              // at a large text size.
              Wrap(
                spacing: MTSpace.xxs,
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    style: quiet,
                    onPressed: widget.onAllChanges,
                    child: Text(l.tourAllChanges),
                  ),
                  if (secondary != null)
                    TextButton(
                      style: quiet,
                      onPressed: widget.onSecondary,
                      child: Text(secondary),
                    ),
                ],
              ),
              FilledButton(
                onPressed: widget.onPrimary,
                child: Text(widget.primaryLabel),
              ),
            ]
          : [
              TextButton(
                style: quiet,
                onPressed: widget.onSkip,
                child: Text(l.tourSkip),
              ),
              FilledButton(onPressed: () => _go(1), child: Text(l.next)),
            ],
    );
  }
}

/// The height under which the header, the dots and the buttons, at the
/// normal text size, would leave the cards too little room; it grows with
/// the text.
const double _roomyHeight = MTSpace.xxl * 10;

/// The share of a short screen the cards keep while the rest scrolls.
const double _tightPageShare = 0.6;

/// The most of a wide tour's width the picture takes, so a narrow window
/// at a large text size still leaves the text its room.
const double _widePictureShare = 0.45;

/// The room kept under a phone's picture for the title and its line at
/// the normal text size; it grows with the text, and the picture shrinks
/// to make way before the text has to scroll.
const double _textReserve = MTSpace.xxl * 6;

/// Below this height a picture says nothing, and the text takes its room.
const double _smallestPicture = MTSpace.xxl * 3;

/// A phone's card: the picture above, as large as the room left by the
/// text allows, and the text under it.
class _PhonePage extends StatelessWidget {
  const _PhonePage({required this.card});

  final MTTourCard card;

  @override
  Widget build(BuildContext context) {
    final reserve = MediaQuery.textScalerOf(context).scale(_textReserve);
    return LayoutBuilder(
      builder: (context, c) {
        var height = c.maxHeight - reserve;
        var width = height * mtTourPictureAspect;
        if (width > c.maxWidth) {
          width = c.maxWidth;
          height = width / mtTourPictureAspect;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (height >= _smallestPicture) ...[
              Center(
                child: SizedBox(
                  width: width,
                  height: height,
                  child: MTTourPicture(card: card),
                ),
              ),
              const SizedBox(height: MTSpace.lg),
            ],
            Expanded(child: MTTourText(card: card)),
          ],
        );
      },
    );
  }
}

/// "What's new in 2.8.0" at the start, and where the reader is at the end,
/// its digits left to right in either language.
class _Header extends StatelessWidget {
  const _Header({
    required this.version,
    required this.index,
    required this.total,
  });

  final String version;
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            l.whatsNewTitle(version),
            style: text.labelLarge?.copyWith(
              color: p.ink2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: MTSpace.sm),
        Text(
          mtLtrRun(l.tourCount(index + 1, total)),
          style: text.labelMedium?.copyWith(color: p.ink3),
        ),
      ],
    );
  }
}

/// One dot a card, the current one drawn long.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final duration = mtMotionDuration(context, MTMotion.fast);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: duration,
              curve: MTMotion.ease,
              margin: const EdgeInsets.symmetric(horizontal: MTSpace.xxs / 2),
              width: i == index ? MTSpace.xl : MTSpace.xs,
              height: MTSpace.xs,
              decoration: BoxDecoration(
                color: i == index ? p.ink : p.line2,
                borderRadius: BorderRadius.circular(MTRadius.pill),
              ),
            ),
        ],
      ),
    );
  }
}
