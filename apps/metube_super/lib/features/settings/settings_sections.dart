import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../ai/privacy_data.dart';
import '../ai/privacy_screen.dart' show AiGroupSwitch;
import '../ai/provider_data.dart';
import '../library/library_providers.dart';
import '../subscriptions/subscriptions_providers.dart';
import '../transcripts/subtitles.dart';
import '../transcripts/transcripts_state.dart';
import '../update/update_state.dart';
import '../update/whats_new_prompt.dart';
import '../sync/phone_sync.dart';
import 'auto_backup.dart';
import 'cookies_screen.dart';
import 'settings_state.dart';

part 'settings_values.dart';

/// The settings sections, in the order both shapes list them.
enum SettingsPane {
  server,
  network,
  subscriptions,
  cookies,
  downloads,
  playback,
  appearance,
  transcripts,
  library,
  backup,
  sync,
  updates,
  logs,
  about,
  provider,
  privacy;

  /// **Each section has its own address**, so a message about a problem
  /// can open the very page that fixes it rather than the settings home.
  String get route => '/settings/$name';
}

/// One row of the settings home: what it opens, and what it says.
class SettingsEntry {
  const SettingsEntry(this.pane, this.icon, this.title, this.value);

  final SettingsPane pane;
  final MTIconData icon;
  final String title;

  /// The setting as it stands, not a description of the section.
  final String value;
}

/// One group of the settings home: its heading, its rows, and a control
/// beside the heading that acts on the whole group.
typedef SettingsGroupOf = (String, List<SettingsEntry>, {Widget? trailing});

/// The groups the phone's home page and the tablet's list share, so one
/// order is learnt once on either device. What the app does comes first,
/// its upkeep last: the AI group stands above backups, logs and About,
/// where it was read as an afterthought below them.
List<SettingsGroupOf> settingsGroups(BuildContext context, WidgetRef ref) {
  final l10n = context.mtl;
  final v = _Values(context, ref);
  return [
    (
      l10n.settingsGroupServer,
      [
        SettingsEntry(
          SettingsPane.server,
          MTIcons.cloud,
          l10n.serverConfiguration,
          v.server(),
        ),
        SettingsEntry(
          SettingsPane.network,
          MTIcons.globe,
          l10n.networkSettings,
          v.network(),
        ),
        SettingsEntry(
          SettingsPane.subscriptions,
          MTIcons.subscriptions,
          l10n.subscriptions,
          v.subscriptions(),
        ),
        SettingsEntry(
          SettingsPane.cookies,
          MTIcons.cookie,
          l10n.cookies,
          v.cookies(),
        ),
      ],
      trailing: null,
    ),
    (
      l10n.settingsGroupApp,
      [
        SettingsEntry(
          SettingsPane.downloads,
          MTIcons.download,
          l10n.settingsDownloads,
          v.downloads(),
        ),
        SettingsEntry(
          SettingsPane.playback,
          MTIcons.playback,
          l10n.settingsPlayback,
          v.playback(),
        ),
        SettingsEntry(
          SettingsPane.appearance,
          MTIcons.appearance,
          l10n.appearanceAndLanguage,
          v.appearance(),
        ),
        SettingsEntry(
          SettingsPane.transcripts,
          MTIcons.transcript,
          l10n.settingsTranscripts,
          v.transcripts(),
        ),
      ],
      trailing: null,
    ),
    (
      l10n.settingsGroupAi,
      [
        SettingsEntry(
          SettingsPane.provider,
          MTIcons.sparkle,
          l10n.aiProviderTitle,
          v.provider(),
        ),
        SettingsEntry(
          SettingsPane.privacy,
          MTIcons.lock,
          l10n.aiPrivacyTitle,
          v.privacy(),
        ),
      ],
      // One place stops it all.
      trailing: const MTSettingFlash(id: 'ai.stopAll', child: AiGroupSwitch()),
    ),
    (
      l10n.settingsGroupData,
      [
        SettingsEntry(
          SettingsPane.library,
          MTIcons.stats,
          l10n.yourLibrary,
          v.library(),
        ),
        SettingsEntry(
          SettingsPane.backup,
          MTIcons.backup,
          l10n.settingsBackup,
          v.backup(),
        ),
        SettingsEntry(
          SettingsPane.sync,
          MTIcons.swap,
          l10n.syncTitle,
          v.sync(),
        ),
        SettingsEntry(
          SettingsPane.updates,
          MTIcons.saveTo,
          l10n.updates,
          v.updates(),
        ),
        SettingsEntry(
          SettingsPane.logs,
          MTIcons.list,
          l10n.diagnosticLogs,
          l10n.diagnosticLogsSubtitle,
        ),
        SettingsEntry(
          SettingsPane.about,
          MTIcons.info,
          l10n.aboutApp,
          v.about(),
        ),
      ],
      trailing: null,
    ),
  ];
}
