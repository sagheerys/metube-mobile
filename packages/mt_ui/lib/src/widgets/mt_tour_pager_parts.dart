part of 'mt_tour_pager.dart';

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
