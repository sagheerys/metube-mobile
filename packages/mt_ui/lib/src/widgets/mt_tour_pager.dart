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

part 'mt_tour_pager_parts.dart';

/// How a tour was left, other than by skipping it.
enum MTTourChoice { primary, allChanges, secondary }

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
