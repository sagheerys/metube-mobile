import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_settings.dart';
import '../simple_panes.dart';

/// "Let the assistant point at clips": on by default, since a pointing only
/// brings the window forward and marks clips in the library. Off, the
/// requests are dropped and the companion tells the assistant so.
///
/// Under it, what the link tells the assistant of the user's own choice:
/// the clips selected in the library, or the one playing, which follows
/// the link alone and has no switch of its own.
class PointSwitch extends ConsumerWidget {
  const PointSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final on = ref.watch(linkSettingsProvider.select((s) => s.point));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          title: l.desktopAssistantPoint,
          searchId: 'link.point',
          hint: on ? l.desktopAssistantPointOn : l.desktopAssistantPointOff,
          value: on,
          onChanged: (value) => unawaited(
            ref.read(linkSettingsProvider.notifier).setPoint(value),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: MTSpace.xs),
          child: Text(
            l.desktopAssistantChoiceShared,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: p.ink3),
          ),
        ),
      ],
    );
  }
}
