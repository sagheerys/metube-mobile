import 'package:flutter/widgets.dart';
import 'package:mt_ui/mt_ui.dart';

/// **The versions whose "what's new" is a tour of pictures.** Any other
/// version keeps the text sheet of its release notes, so a release with
/// nothing to show in pictures needs no cards at all.
///
/// Each card's picture is `assets/whats_new/<version>/<id>_<ar|en>.webp`,
/// declared in the pubspec folder by folder.
final Map<String, List<MTTourCardSpec>> superTourCards = {
  '2.8.0': [
    // The opening and the closing cards are not features of their own,
    // so they carry no "New" tag.
    MTTourCardSpec(
      'ai',
      (l) => l.tourAiTitle,
      (l) => l.tourAiBody,
      isNew: false,
    ),
    MTTourCardSpec(
      'summary',
      (l) => l.tourSummaryTitle,
      (l) => l.tourSummaryBody,
    ),
    MTTourCardSpec('ask', (l) => l.tourAskTitle, (l) => l.tourAskBody),
    MTTourCardSpec(
      'translate',
      (l) => l.tourTranslateTitle,
      (l) => l.tourTranslateBody,
    ),
    MTTourCardSpec('screen', (l) => l.tourScreenTitle, (l) => l.tourScreenBody),
    MTTourCardSpec(
      'key',
      (l) => l.tourKeyTitle,
      (l) => l.tourKeyBody,
      isNew: false,
    ),
  ],
};

/// The cards of [version] in the reader's language, or null when that
/// version has none and the text sheet stands.
List<MTTourCard>? superTourFor(BuildContext context, String version) {
  final specs = superTourCards[version];
  if (specs == null) return null;
  return [
    for (final spec in specs)
      spec.resolve(context, 'assets/whats_new/$version'),
  ];
}
