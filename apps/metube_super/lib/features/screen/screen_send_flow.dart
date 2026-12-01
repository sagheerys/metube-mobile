import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show ScreenSeeing, SeenFrame;
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/hear_data.dart' show hearKeyProvider, hearPrivateProvider;
import '../library/library_providers.dart';
import 'screen_data.dart';
import 'screen_send.dart';

/// Starts reading [item]'s screen the way the user allowed: on this phone,
/// by Gemini, or, both allowed, asked where. A private clip is never sent;
/// sending asks once more with the pictures in view, and [onSent] is
/// called once the user sends them. Returns once the way is decided, the
/// reading going on behind: true when it is read on this phone.
Future<bool> startScreen(
  BuildContext host,
  ProviderContainer app,
  LibraryItem item, {
  VoidCallback? onSent,
}) async {
  // Read from the settings, not from what happens to be loaded: opened
  // from a tab that never showed the switches, they may not be yet.
  final phone = await app.read(screenOnProvider.future);
  final send =
      await app.read(screenSendOnProvider.future) &&
      await app.read(hearKeyProvider.future) != null;
  var byGemini = send && !phone;
  if (phone && send) {
    if (!host.mounted) return false;
    final chosen = await showMTSheet<bool>(
      context: host,
      useRootNavigator: true,
      builder: (_) => const _Where(),
    );
    if (chosen == null) return false;
    byGemini = chosen;
  }
  final jobs = app.read(screenJobsProvider.notifier);
  if (!byGemini) {
    unawaited(jobs.read(item));
    return true;
  }
  if (app.read(hearPrivateProvider(item))) {
    if (host.mounted) await _private(host);
    return false;
  }
  unawaited(
    jobs.see(item, (frames) async {
      final yes = await _confirm(host, frames);
      if (yes) onSent?.call();
      return yes;
    }),
  );
  return false;
}

/// [startScreen] for the clip of [url], found in the library.
Future<void> startScreenFor(BuildContext host, String url) async {
  final app = ProviderScope.containerOf(host, listen: false);
  final items = await app.read(libraryItemsProvider.future);
  final item = items.where((i) => i.canonicalUrl == url).firstOrNull;
  if (item != null && host.mounted) await startScreen(host, app, item);
}

/// "Where should the screen be read?": true for Gemini.
class _Where extends StatelessWidget {
  const _Where();

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    Widget pick(MTIconData icon, String title, String hint, bool gemini) =>
        ListTile(
          leading: MTIcon(icon, color: p.ink2),
          title: Text(title),
          subtitle: Text(hint),
          onTap: () => Navigator.pop(context, gemini),
        );
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MTSpace.lg,
              MTSpace.lg,
              MTSpace.lg,
              MTSpace.sm,
            ),
            child: Text(
              l.screenWhere,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          pick(
            MTIcons.phone,
            l.screenWherePhone,
            l.screenWherePhoneHint,
            false,
          ),
          pick(
            MTIcons.cloud,
            l.screenWhereGemini,
            l.screenWhereGeminiHint,
            true,
          ),
          SizedBox(height: mtSheetBottomPad(context)),
        ],
      ),
    );
  }
}

Future<void> _private(BuildContext host) => showMTDialog<void>(
  context: host,
  builder: (dialog) => AlertDialog(
    title: Text(dialog.mtl.screenPrivateTitle),
    content: Text(dialog.mtl.screenPrivateBody),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialog),
        child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
      ),
    ],
  ),
);

/// The last word before the pictures leave: how many, the first of them,
/// and what they cost. False when the user does not send them.
Future<bool> _confirm(BuildContext host, List<SeenFrame> frames) async {
  if (!host.mounted) return false;
  final shown = frames.take(6).toList();
  final sent = frames.length.clamp(0, ScreenSeeing.maxFrames);
  final tokens = (ScreenSeeing.estimate(sent) / 100).round() * 100;
  final yes = await showMTDialog<bool>(
    context: host,
    builder: (dialog) {
      final l = dialog.mtl;
      final p = MTThemeX.of(dialog).palette;
      return AlertDialog(
        title: Text(l.screenSendTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(mtWesternDigits(l.screenSendBody(sent, '$tokens'))),
              const SizedBox(height: MTSpace.md),
              Wrap(
                spacing: MTSpace.xs,
                runSpacing: MTSpace.xs,
                children: [
                  for (final f in shown)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(MTRadius.chip),
                      child: Image.memory(
                        Uint8List.fromList(f.jpeg),
                        width: 40,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    ),
                ],
              ),
              if (sent > shown.length)
                Padding(
                  padding: const EdgeInsets.only(top: MTSpace.xs),
                  child: Text(
                    l.screenSendMore(mtWesternDigits('${sent - shown.length}')),
                    style: Theme.of(dialog).textTheme.labelSmall
                        ?.copyWith(color: p.ink3),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.screenSendGo),
          ),
        ],
      );
    },
  );
  return yes ?? false;
}
