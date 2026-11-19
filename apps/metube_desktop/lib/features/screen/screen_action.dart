import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/library_data.dart';
import '../../data/screen/screen_data.dart';
import '../../router.dart';

/// The transcript tab's offer to read what a clip shows, under the offer
/// to write down what it says, and how that reading stands: under way with
/// its share, not finished and why, or done with nothing written there.
class ScreenAction extends ConsumerWidget {
  const ScreenAction({super.key, required this.canonicalUrl});

  final String canonicalUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final small = Theme.of(context).textTheme.labelSmall;
    final job = ref.watch(screenReaderProvider)[canonicalUrl];
    final reader = ref.read(screenReaderProvider.notifier);
    if (job != null && job.phase != ScreenPhase.failed) {
      return _Line(
        text: l.desktopScreenBusyPercent(job.percent),
        style: small?.copyWith(color: p.ink3),
        action: MTLinkButton(
          label: l.cancel,
          onPressed: () => reader.cancel(canonicalUrl),
        ),
      );
    }
    if (job?.phase == ScreenPhase.failed) {
      return _Line(
        text: mtMetaLine([
          l.desktopScreenFailedTitle,
          screenFailureText(l, job!.failure ?? ScreenFailure.reader),
        ]),
        style: small?.copyWith(color: p.err),
        action: MTLinkButton(
          label: l.retry,
          icon: MTIcons.refresh,
          onPressed: () => unawaited(_go(context, ref)),
        ),
      );
    }
    final read = ref.watch(screenTextForProvider(canonicalUrl)).valueOrNull;
    if (read != null && read.isEmpty) {
      return _Line(
        text: mtMetaLine([
          l.desktopScreenNoneTitle,
          l.desktopScreenNoneMessage,
        ]),
        style: small?.copyWith(color: p.ink3),
      );
    }
    return MTLinkButton(
      label: l.desktopScreenGo,
      icon: MTIcons.screenText,
      onPressed: () => unawaited(_go(context, ref)),
    );
  }

  /// Reads the clip when reading is on; otherwise opens its settings page,
  /// where turning it on is one switch.
  Future<void> _go(BuildContext context, WidgetRef ref) async {
    if (!ref.read(screenOnProvider)) {
      context.go(EmberSettingsPane.screen.route);
      return;
    }
    final items = await ref.read(libraryItemsProvider.future);
    final item = items.where((i) => i.canonicalUrl == canonicalUrl).firstOrNull;
    if (item == null) return;
    await ref.read(screenReaderProvider.notifier).read(item);
  }
}

String screenFailureText(MTLocalizations l, ScreenFailure f) => switch (f) {
  ScreenFailure.noSource => l.desktopSpeechFailedNoSource,
  ScreenFailure.frames => l.desktopScreenFailedFrames,
  ScreenFailure.reader => l.desktopScreenFailedReader,
  ScreenFailure.languages => l.desktopScreenFailedLanguages,
};

class _Line extends StatelessWidget {
  const _Line({required this.text, this.style, this.action});

  final String text;
  final TextStyle? style;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 360),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: style, textAlign: TextAlign.center),
        ?action,
      ],
    ),
  );
}
