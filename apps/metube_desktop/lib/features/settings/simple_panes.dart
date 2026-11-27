import 'dart:async';

import 'setting_line.dart';

export 'setting_line.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/choices_data.dart';
import '../../data/desktop_habits.dart';
import '../../data/downloads_data.dart';
import '../../data/hints_data.dart';
import '../../data/library_data.dart';
import '../../shell/pill.dart';
import '../setup/setup_dialog.dart';
import 'appearance_pane.dart';
import 'browser_button.dart';
import 'server_version_line.dart';

/// The server: where it is and who signs in. The account is set up by the
/// first-run setup; the address is chosen in Addresses.
class ServerPane extends ConsumerWidget {
  const ServerPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final config = ref.watch(serverConfigProvider);
    final again = MTLinkButton(
      label: config == null ? l.desktopSetupConnect : l.desktopSetupAgain,
      onPressed: () => unawaited(showSetupDialog(context)),
    );
    if (config == null) {
      return SettingLine(
        title: l.serverStatusUnconfigured,
        searchId: 'server.url',
        trailing: again,
      );
    }
    final history = ref.watch(historyProvider);
    final status = switch (history) {
      AsyncData() => l.serverStatusConnected,
      AsyncError() => l.serverStatusOffline,
      _ => l.serverStatusChecking,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingLine(
          title: l.serverUrl,
          searchId: 'server.url',
          value: config.baseUrl,
          hint: status,
          trailing: again,
        ),
        if (config.username case final user? when user.isNotEmpty)
          SettingLine(title: l.username, value: user, searchId: 'server.user'),
        // Without it, a server locked by a token alone looks unprotected.
        if (config.access?.isComplete ?? false)
          SettingLine(
            title: l.settingsValueCloudflare,
            searchId: 'server.cloudflare',
            value: l.cloudflareTokenSaved,
          ),
        const ServerVersionLine(),
      ],
    );
  }
}

/// How links are added: the quality an add starts with, and the
/// transcript first.
class DownloadsPane extends ConsumerWidget {
  const DownloadsPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final quality = ref.watch(defaultQualityProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceGroup(
          title: l.defaultQuality,
          searchId: 'dl.quality',
          hint: l.desktopDefaultQualityHint,
          children: [
            for (final (choice, label) in qualityLabels(l))
              EmberPill(
                label: label,
                selected: quality == choice,
                onTap: () => unawaited(
                  ref.read(defaultQualityProvider.notifier).set(choice),
                ),
              ),
          ],
        ),
        SwitchLine(
          title: l.desktopTranscriptFirst,
          searchId: 'dl.text',
          hint: l.transcriptsSearchHelp,
          value: ref.watch(transcriptsFirstProvider),
          onChanged: (on) =>
              unawaited(ref.read(transcriptsFirstProvider.notifier).set(on)),
        ),
      ],
    );
  }
}

/// The qualities in the order offered, with their names.
List<(Quality, String)> qualityLabels(MTLocalizations l) => [
  (Quality.best, l.qualityBest),
  (Quality.q1080, l.quality1080),
  (Quality.q720, l.quality720),
  (Quality.q480, l.quality480),
  (Quality.audio, l.qualityAudio),
];

/// The computer's own habits, all off until chosen: the tray, starting
/// with Windows, and the play key from any app.
class DesktopPane extends ConsumerWidget {
  const DesktopPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final hints = ref.watch(hintsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          title: l.desktopTrayOnClose,
          searchId: 'desk.tray',
          hint: l.desktopTrayOnCloseHint,
          value: ref.watch(closeToTrayProvider),
          onChanged: (on) =>
              unawaited(ref.read(closeToTrayProvider.notifier).set(on)),
        ),
        SwitchLine(
          title: l.desktopStartWithWindows,
          searchId: 'desk.startup',
          hint: l.desktopStartWithWindowsHint,
          value: ref.watch(startWithWindowsProvider),
          onChanged: (on) => unawaited(
            _ask(
              context,
              ref.read(startWithWindowsProvider.notifier).set(on),
              l.desktopStartWithWindowsRefused,
            ),
          ),
        ),
        SwitchLine(
          title: l.desktopGlobalShortcut,
          searchId: 'desk.hotkey',
          hint: l.desktopGlobalShortcutHint(GlobalPlayKey.label),
          value: ref.watch(globalPlayKeyProvider),
          onChanged: (on) => unawaited(
            _ask(
              context,
              ref.read(globalPlayKeyProvider.notifier).set(on),
              l.desktopGlobalShortcutTaken(GlobalPlayKey.label),
            ),
          ),
        ),
        SwitchLine(
          title: l.desktopOfferCopiedLinks,
          searchId: 'desk.links',
          hint: l.desktopOfferCopiedLinksHint,
          value: ref.watch(offerCopiedLinksProvider),
          onChanged: (on) =>
              unawaited(ref.read(offerCopiedLinksProvider.notifier).set(on)),
        ),
        const BrowserButtonLine(),
        SwitchLine(
          title: l.desktopHints,
          searchId: 'desk.tips',
          hint: l.desktopHintsHint,
          value: hints.on,
          onChanged: (on) =>
              unawaited(ref.read(hintsProvider.notifier).setOn(on)),
        ),
        if (hints.on && hints.seen.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: MTLinkButton(
              label: l.desktopHintsAgain,
              onPressed: () =>
                  unawaited(ref.read(hintsProvider.notifier).showAgain()),
            ),
          ),
      ],
    );
  }
}

/// Says so when Windows refused what a switch asked.
Future<void> _ask(
  BuildContext context,
  Future<bool> asked,
  String refused,
) async {
  if (await asked || !context.mounted) return;
  showMTNotice(context, message: refused, kind: MTNoticeKind.failed);
}
