import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/hints_data.dart';
import '../../shell/key_cap.dart';
import '../../shell/shell_metrics.dart';
import '../shortcuts/shortcuts_sheet.dart';
import '../../shell/ember_dialog.dart';
import 'discover_lines.dart';

/// **"Discover MeTube Ember"**: every feature a line each, opened only
/// when asked for (About, the command palette, the end of "what's new"),
/// so it can never get in anyone's way.
Future<void> showDiscoverDialog(BuildContext context) {
  final router = GoRouter.of(context);
  final container = ProviderScope.containerOf(context);
  return showEmberDialog<void>(
    context: context,
    builder: (dialog) {
      final l = dialog.mtl;
      final p = MTThemeX.of(dialog).palette;
      final text = Theme.of(dialog).textTheme;
      // "Try it" closes this first, then goes.
      void close(void Function() then) {
        Navigator.of(dialog).pop();
        then();
      }

      final groups = discoverGroups(
        l,
        go: router.go,
        shortcuts: () {
          unawaited(
            container.read(hintsProvider.notifier).learned(EmberHint.shortcuts),
          );
          if (context.mounted) unawaited(showShortcutsSheet(context));
        },
      );
      return AlertDialog(
        title: Text(l.desktopDiscover),
        content: SizedBox(
          width: EmberShellSize.addDialog,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (group, lines) in groups) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      top: MTSpace.md,
                      bottom: MTSpace.xs,
                    ),
                    child: Text(
                      group,
                      style: text.labelMedium?.copyWith(color: p.ink3),
                    ),
                  ),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.title, style: text.titleSmall),
                                Text(
                                  line.line,
                                  style: text.bodySmall?.copyWith(
                                    color: p.ink2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (line.keys.isNotEmpty) ...[
                            const SizedBox(width: MTSpace.md),
                            Wrap(
                              spacing: MTSpace.xxs,
                              children: [
                                for (final key in line.keys) KeyCap(label: key),
                              ],
                            ),
                          ],
                          if (line.tryIt case final run?) ...[
                            const SizedBox(width: MTSpace.md),
                            MTLinkButton(
                              label: l.desktopDiscoverTry,
                              onPressed: () => close(run),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(l.done),
          ),
        ],
      );
    },
  );
}
