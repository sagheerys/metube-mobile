import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/provider_data.dart';
import '../../router.dart';
import '../../shell/ember_dialog.dart';
import '../../shell/shell_metrics.dart';
import '../discover/discover_dialog.dart';
import 'whats_new.dart';

/// **The versions whose "what's new" is a tour of pictures.** Any other
/// version keeps the dialog of its release notes, so a release with
/// nothing to show in pictures needs no cards at all.
///
/// Each card's picture is `assets/whats_new/<version>/<id>_<ar|en>.webp`,
/// declared in the pubspec folder by folder.
final Map<String, List<MTTourCardSpec>> emberTourCards = {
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
    // The computer transcribes on its own processor, which the phone's
    // line does not say.
    MTTourCardSpec(
      'translate',
      (l) => l.tourTranslateTitle,
      (l) => l.tourTranslateBodyComputer,
    ),
    MTTourCardSpec('tags', (l) => l.tourTagsTitle, (l) => l.tourTagsBody),
    MTTourCardSpec(
      'assistant',
      (l) => l.tourAssistantTitle,
      (l) => l.tourAssistantBody,
    ),
    MTTourCardSpec(
      'key',
      (l) => l.tourKeyTitle,
      (l) => l.tourKeyBody,
      isNew: false,
    ),
  ],
};

/// The cards of [version] in the reader's language, or null when that
/// version has none and the notes dialog stands.
List<MTTourCard>? emberTourFor(BuildContext context, String version) {
  final specs = emberTourCards[version];
  if (specs == null) return null;
  return [
    for (final spec in specs)
      spec.resolve(context, 'assets/whats_new/$version'),
  ];
}

/// The tour in the middle of the window, then what its last card asked
/// for once it has closed: the notes, everything Ember can do, or the
/// provider's page for someone with no key yet. Someone with a provider
/// set up is simply left where they were, to try it on a clip.
Future<void> showWhatsNewTour(
  BuildContext context,
  WidgetRef ref,
  WhatsNew notes,
  List<MTTourCard> cards,
) async {
  final ready = await _aiReady(ref);
  if (!context.mounted) return;
  final router = GoRouter.maybeOf(context);
  final choice = await showEmberDialog<MTTourChoice>(
    context: context,
    builder: (dialog) => _TourDialog(
      version: notes.version,
      cards: cards,
      ready: ready,
      close: (choice) => Navigator.of(dialog).pop(choice),
    ),
  );
  if (!context.mounted) return;
  switch (choice) {
    case MTTourChoice.allChanges:
      await showWhatsNewDialog(context, notes);
    case MTTourChoice.secondary:
      await showDiscoverDialog(context);
    case MTTourChoice.primary when !ready:
      router?.go(EmberSettingsPane.provider.route);
    case _:
      break;
  }
}

/// Whether a provider is set up and has the key it needs. Any failure to
/// read it reads as "not yet": the tour then offers to add a key, which
/// is harmless for someone who has one.
Future<bool> _aiReady(WidgetRef ref) async {
  try {
    final state = await ref.read(aiProviderStateProvider.future);
    return state.settings != null && !state.missingKey;
  } on Object {
    return false;
  }
}

/// The share of the window's width the tour takes below its largest size,
/// so the smallest window keeps a margin of the library around it.
const double _windowShare = 0.7;

class _TourDialog extends StatelessWidget {
  const _TourDialog({
    required this.version,
    required this.cards,
    required this.ready,
    required this.close,
  });

  final String version;
  final List<MTTourCard> cards;
  final bool ready;
  final void Function(MTTourChoice? choice) close;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final window = MediaQuery.sizeOf(context);
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: math.min(
          EmberShellSize.tourDialogWidth,
          window.width * _windowShare,
        ),
        height: math.min(
          EmberShellSize.tourDialogHeight,
          window.height - 4 * MTSpace.xxl,
        ),
        child: MTTourPager(
          version: version,
          cards: cards,
          wide: true,
          primaryLabel: ready ? l.tourTryNow : l.aiProviderAddKey,
          secondaryLabel: l.desktopWhatsNewAllFeatures,
          onSkip: () => close(null),
          onAllChanges: () => close(MTTourChoice.allChanges),
          onSecondary: () => close(MTTourChoice.secondary),
          onPrimary: () => close(MTTourChoice.primary),
        ),
      ),
    );
  }
}
