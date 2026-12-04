import 'package:flutter/material.dart';

import '../icons/mt_icon.dart';
import '../icons/mt_icon_data.dart';
import '../icons/mt_icons.dart';
import '../l10n/l10n.dart';
import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';
import '../wahaj/mt_shortcut_tooltip.dart';
import 'mt_route_motion.dart';
import 'mt_system_bars.dart';

/// What was answered to the star question. Swiped away or "Maybe later"
/// is no answer at all, so the sheet returns null for it.
enum MTStarAnswer { star, ideas, never }

/// The star question in a bottom sheet, for the phones. It only asks: the
/// app keeps the count, opens the pages and decides when it is due.
///
/// On the root navigator, like the other sheets that open by themselves,
/// so whoever checks what stands above the shell sees it.
Future<MTStarAnswer?> showMTStarAskSheet(
  BuildContext context, {
  required String appName,
}) => showMTSheet<MTStarAnswer>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => ConstrainedBox(
    // A fraction of the screen, and the question scrolls under it: on the
    // smallest phone at the largest text it does not fit whole.
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * _sheetCeiling,
    ),
    child: SingleChildScrollView(
      // The sheet always reaches the screen's edge, under the three
      // navigation buttons where a phone has them.
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        0,
        MTSpace.xl,
        mtSheetBottomPad(context, MTSpace.lg),
      ),
      child: MTStarAsk(
        appName: appName,
        onStar: () => Navigator.pop(context, MTStarAnswer.star),
        onIdeas: () => Navigator.pop(context, MTStarAnswer.ideas),
        onLater: () => Navigator.pop(context),
        onNever: () => Navigator.pop(context, MTStarAnswer.never),
      ),
    ),
  ),
);

/// The most of the screen's height the sheet takes, as the other sheets.
const double _sheetCeiling = 0.85;

/// **The question for a star on GitHub**, put once a user has seen the app
/// work: what the app is, a star, a place for ideas and problems, and two
/// ways to say no. Each choice is its own callback; the app keeps the
/// count, opens the pages and dismisses the sheet or card.
///
/// The phone shows it in a sheet, centred. The computer shows it as a
/// small [card] in a corner, over nothing being used: aligned to the start,
/// with a cross that closes it as "later", and the two answers on a line.
class MTStarAsk extends StatelessWidget {
  const MTStarAsk({
    super.key,
    required this.appName,
    required this.onStar,
    required this.onIdeas,
    required this.onLater,
    required this.onNever,
    this.card = false,
  });

  /// The app as the title names it: each of the three asks for itself.
  final String appName;
  final VoidCallback onStar;
  final VoidCallback onIdeas;
  final VoidCallback onLater;
  final VoidCallback onNever;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final theme = MTThemeX.of(context);
    final p = theme.palette;
    final l = context.mtl;
    final text = Theme.of(context).textTheme;
    final align = card ? TextAlign.start : TextAlign.center;
    final title = Text(
      l.starAskTitle(appName),
      textAlign: align,
      style: card ? text.titleLarge : text.headlineMedium,
    );
    final later = OutlinedButton(
      onPressed: onLater,
      style: OutlinedButton.styleFrom(
        // The shape of each app's own buttons: a pill on the computer, the
        // field's corner on a phone.
        shape: card
            ? const StadiumBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MTRadius.field),
              ),
        side: BorderSide(color: p.line2, width: theme.hairline),
        foregroundColor: p.ink,
        // Wide and tall enough for a thumb in the sheet; the computer's
        // button height in the card.
        minimumSize: card
            ? Size(0, MTDensity.desktop.iconButton)
            : const Size(MTSpace.xxl * 8, kMinInteractiveDimension),
        textStyle: text.labelLarge,
      ),
      child: Text(l.starAskLater),
    );
    final never = TextButton(
      onPressed: onNever,
      style: TextButton.styleFrom(
        foregroundColor: p.ink3,
        textStyle: text.labelMedium,
      ),
      child: Text(l.starAskNever, textAlign: TextAlign.center),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: card
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      children: [
        if (card)
          Row(
            children: [
              Expanded(child: title),
              // Not Material's own tooltip: it builds an overlay portal, which
              // Windows' screen reader bridge cannot take, so the computer's
              // screens build none.
              MTShortcutTooltip(
                message: l.starAskLater,
                child: IconButton(
                  onPressed: onLater,
                  visualDensity: VisualDensity.compact,
                  icon: MTIcon(
                    MTIcons.close,
                    size: MTSpace.lg,
                    color: p.ink3,
                    semanticLabel: l.starAskLater,
                  ),
                ),
              ),
            ],
          )
        else
          title,
        const SizedBox(height: MTSpace.xs),
        Text(
          l.starAskBody,
          textAlign: align,
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        SizedBox(height: card ? MTSpace.md : MTSpace.xl),
        Material(
          color: p.cardAlt,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(
            card ? MTRadius.field : MTRadius.card,
          ),
          child: Column(
            children: [
              _Link(
                icon: MTIcons.star,
                color: p.accentInk,
                label: l.starAskStar,
                card: card,
                onTap: onStar,
              ),
              Divider(
                height: theme.hairline,
                indent: MTSpace.lg,
                endIndent: MTSpace.lg,
              ),
              _Link(
                icon: MTIcons.bug,
                color: p.ink2,
                label: l.starAskIdeas,
                card: card,
                onTap: onIdeas,
              ),
            ],
          ),
        ),
        SizedBox(height: card ? MTSpace.md : MTSpace.xl),
        if (card)
          // They wrap rather than squeeze: at the largest text the two
          // answers no longer share a line.
          Wrap(
            spacing: MTSpace.sm,
            runSpacing: MTSpace.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [later, never],
          )
        else ...[
          later,
          const SizedBox(height: MTSpace.xs),
          never,
        ],
      ],
    );
  }
}

/// One way out to GitHub: its glyph, what it does, and the mark of a page
/// that opens in the browser.
class _Link extends StatelessWidget {
  const _Link({
    required this.icon,
    required this.color,
    required this.label,
    required this.card,
    required this.onTap,
  });

  final MTIconData icon;
  final Color color;
  final String label;
  final bool card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          // A row tall enough for a thumb on the phone, a little above
          // the computer's own rows in the card.
          constraints: BoxConstraints(
            minHeight: card
                ? MTDensity.desktop.row + MTSpace.xs
                : kMinInteractiveDimension + MTSpace.xs,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: card ? MTSpace.md : MTSpace.lg,
              vertical: MTSpace.xs,
            ),
            child: Row(
              children: [
                MTIcon(
                  icon,
                  size: card ? MTDensity.desktop.icon : MTSpace.xl,
                  color: color,
                ),
                SizedBox(width: card ? MTSpace.sm : MTSpace.md),
                Expanded(
                  child: Text(
                    label,
                    style: (card ? text.bodyMedium : text.bodyLarge)?.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: MTSpace.sm),
                MTIcon(
                  MTIcons.external,
                  size: MTDensity.desktop.icon,
                  color: p.ink3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
