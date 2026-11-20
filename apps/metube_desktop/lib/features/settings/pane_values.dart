import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show LinkState;
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/privacy_data.dart';
import '../../data/ai/provider_data.dart';
import '../../data/appearance_data.dart';
import '../../data/channels_data.dart';
import '../../data/choices_data.dart';
import '../../data/library_data.dart';
import '../../data/link/link_assistants.dart';
import '../../data/link/link_settings.dart';
import '../../data/link/link_snapshot.dart';
import '../../data/screen/screen_data.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_settings.dart';
import '../../data/update_data.dart';
import '../../router.dart';
import '../../shell/ui_zoom.dart';
import '../speech/speech_words.dart';
import 'assistant/assistant_rows.dart';
import 'simple_panes.dart';
import 'transcripts_pane.dart';

/// The line under a section's name in the list: the setting as it stands,
/// not a description. Null when there is nothing short and certain to say,
/// rather than a guess or a blank.
String? paneValue(BuildContext context, WidgetRef ref, EmberSettingsPane pane) {
  final l = context.mtl;
  switch (pane) {
    case EmberSettingsPane.server:
      final config = ref.watch(serverConfigProvider);
      if (config == null) return l.settingsValueNotSet;
      return ServerConfig.hostLabel(config.baseUrl);
    case EmberSettingsPane.subscriptions:
      final channels = ref.watch(channelsProvider).valueOrNull?.subscriptions;
      return channels == null ? null : l.settingsValueChannels(channels.length);
    case EmberSettingsPane.downloads:
      final quality = ref.watch(defaultQualityProvider);
      return qualityLabels(l).firstWhere((q) => q.$1 == quality).$2;
    case EmberSettingsPane.appearance:
      final look = ref.watch(appearanceProvider);
      return mtMetaLine([
        switch (look.theme) {
          ThemeMode.system => l.themeSystem,
          ThemeMode.light => l.themeLight,
          ThemeMode.dark => l.themeDark,
        },
        // Following Windows, it names the language in use: "System" twice
        // over would say nothing.
        mtLanguageName(
          look.locale ?? Localizations.localeOf(context).languageCode,
        ),
        ref.watch(uiZoomProvider).percent,
      ]);
    case EmberSettingsPane.transcripts:
      final summary = ref.watch(transcriptsSummaryProvider).valueOrNull;
      return summary == null ? null : l.transcriptsClips(summary.$1);
    case EmberSettingsPane.updates:
      if (ref.watch(updateProvider).release case final release?) {
        return l.updateVersionAvailable(release.version.toString());
      }
      return ref.watch(installedVersionProvider).valueOrNull;
    case EmberSettingsPane.assistant:
      if (!ref.watch(linkSettingsProvider.select((s) => s.on))) {
        return l.settingsValueOff;
      }
      final linked = [
        for (final a
            in ref.watch(assistantStatusProvider).valueOrNull ?? const [])
          if (a.state == LinkState.linked) assistantName(a.assistant),
      ];
      final reach = ref.watch(linkReachProvider);
      return mtMetaLine([
        ...linked,
        if (reach != null) l.transcriptsClips(reach.shared),
      ]);
    case EmberSettingsPane.speech:
      final speech = ref.watch(speechSettingsProvider);
      if (!speech.on) return l.settingsValueOff;
      final model = speechModelName(l, speech.model);
      final waiting = ref.watch(
        speechQueueProvider.select((q) => q.tasks.length),
      );
      return waiting == 0 ? model : l.desktopSpeechEntryQueued(model, waiting);
    case EmberSettingsPane.screen:
      if (!ref.watch(screenOnProvider)) return l.settingsValueOff;
      final installed = ref.watch(screenLanguagesProvider).valueOrNull;
      if (installed == null) return null;
      return mtMetaLine([
        for (final code in screenReadLanguages)
          if (installed.contains(code)) mtLanguageName(code),
      ]);
    case EmberSettingsPane.provider:
      final state = ref.watch(aiProviderStateProvider).valueOrNull;
      if (state == null) return null;
      final s = state.settings;
      if (s == null) return l.settingsValueNotSet;
      return mtMetaLine([
        if (s.template.custom) s.endpoint.host else s.template.name,
        if (state.missingKey) l.aiProviderKeyMissing,
      ]);
    case EmberSettingsPane.privacy:
      final list = ref.watch(aiPrivateProvider).valueOrNull;
      if (list == null) return null;
      return privacyValue(l, list);
    case EmberSettingsPane.about:
      final version = ref.watch(installedVersionProvider).valueOrNull;
      return version == null ? null : '${l.version} $version';
    default:
      return null;
  }
}

/// "2 folders and 1 tag", or that nothing is set aside.
String privacyValue(MTLocalizations l, PrivateList list) {
  final f = list.folders.length, t = list.tags.length;
  if (f == 0 && t == 0) return l.aiPrivateNoneShort;
  if (t == 0) return l.aiPrivacyFolders(f);
  if (f == 0) return l.aiPrivacyTags(t);
  return l.aiPrivacyBoth(l.aiPrivacyFolders(f), l.aiPrivacyTags(t));
}
