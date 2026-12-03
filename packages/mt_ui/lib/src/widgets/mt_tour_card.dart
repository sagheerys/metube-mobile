import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';
import 'mt_desktop_app.dart';

/// One card of a "what's new" tour: a picture, a title and one line.
///
/// [image] is an asset path already chosen for the reader's language, so
/// the tour never decides which picture a language gets.
@immutable
class MTTourCard {
  const MTTourCard({
    required this.image,
    required this.title,
    required this.body,
    this.isNew = false,
  });

  final String image;
  final String title;
  final String body;

  /// Marks a feature this version brought, as against a card that only
  /// opens or closes the tour.
  final bool isNew;
}

/// A card as an app declares it for a version, before a language is
/// known: its picture's name and the getters of its two texts.
class MTTourCardSpec {
  const MTTourCardSpec(this.id, this.title, this.body, {this.isNew = true});

  /// The picture's file name without its language and extension.
  final String id;
  final String Function(MTLocalizations l) title;
  final String Function(MTLocalizations l) body;
  final bool isNew;

  /// The card in the reader's language. Every picture exists in Arabic
  /// and in English; any other language reads the English one, as it
  /// reads the English notes.
  MTTourCard resolve(BuildContext context, String folder) {
    final l = context.mtl;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return MTTourCard(
      image: '$folder/${id}_${arabic ? 'ar' : 'en'}.webp',
      title: title(l),
      body: body(l),
      isNew: isNew,
    );
  }
}

/// The width of a tour picture over its height. Fixed, so one set of
/// images fits the phone's sheet and the computer's dialog alike.
const double mtTourPictureAspect = 4 / 5;

/// A tour picture in its frame: the card's second colour behind it, a
/// hairline round it, and the "New" tag in the reading start's corner.
///
/// The images have transparent backgrounds, so the frame's colour shows
/// through by day and by night. One that fails to load leaves the frame
/// empty: a picture is decoration, never a reason for an error on screen.
class MTTourPicture extends StatelessWidget {
  const MTTourPicture({super.key, required this.card});

  final MTTourCard card;

  @override
  Widget build(BuildContext context) {
    final theme = MTThemeX.of(context);
    final p = theme.palette;
    final corners = MTDesktopApp.isDesktop(context)
        ? MTCorners.desktop
        : MTCorners.mobile;
    final radius = BorderRadius.circular(corners.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: radius,
        border: Border.all(color: p.line, width: theme.hairline),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              card.image,
              fit: BoxFit.contain,
              // The title says what the picture shows.
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            if (card.isNew)
              PositionedDirectional(
                top: MTSpace.sm,
                start: MTSpace.sm,
                child: _NewTag(label: context.mtl.tourNew),
              ),
          ],
        ),
      ),
    );
  }
}

class _NewTag extends StatelessWidget {
  const _NewTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.accent,
        borderRadius: BorderRadius.circular(MTRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.sm,
          vertical: MTSpace.xxs / 2,
        ),
        child: Text(
          label,
          style: text.labelSmall?.copyWith(
            color: p.onAccent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// A card's title and line, which scroll when a large text size leaves
/// them no room.
class MTTourText extends StatelessWidget {
  const MTTourText({super.key, required this.card, this.wide = false});

  final MTTourCard card;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(card.title, style: wide ? text.headlineSmall : text.titleLarge),
          const SizedBox(height: MTSpace.xs),
          Text(card.body, style: text.bodyLarge?.copyWith(color: p.ink2)),
        ],
      ),
    );
  }
}
