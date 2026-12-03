import 'package:mt_ui/mt_ui.dart';

import 'settings_sections.dart';

/// One feature: its name, a line on what it does, and the page "Try it"
/// opens, when there is one to open with no clip chosen.
typedef DiscoverLine = ({String title, String line, String? route});

/// Every feature worth finding, in groups, for "Discover MeTube Super".
///
/// The AI group leads: it is the part of the app nobody finds by looking
/// around, since it shows nothing until a key is set.
List<(String, List<DiscoverLine>)> discoverGroups(MTLocalizations l) {
  final provider = SettingsPane.provider.route;
  return [
    (
      l.settingsGroupAi,
      [
        (title: l.aiTaskSummary, line: l.desktopDiscoverAiSummary, route: null),
        (title: l.aiTaskQuestions, line: l.desktopDiscoverAiAsk, route: null),
        (
          title: l.aiTaskTranslation,
          line: l.desktopDiscoverAiTranslation,
          route: '$provider/translation',
        ),
        (
          title: l.aiTaskTags,
          line: l.desktopDiscoverAiTags,
          route: '$provider/autoTags',
        ),
        (
          title: l.aiProviderTitle,
          line: l.mobileDiscoverAiKey,
          route: provider,
        ),
        (title: l.hearGroup, line: l.mobileDiscoverHearLine, route: provider),
        (
          title: l.desktopScreenTitle,
          line: l.desktopDiscoverAiScreen,
          route: SettingsPane.transcripts.route,
        ),
      ],
    ),
    (
      l.desktopDiscoverWatching,
      [
        (title: l.subtitles, line: l.mobileDiscoverSubtitlesLine, route: null),
        (
          title: l.mobileDiscoverReels,
          line: l.mobileDiscoverReelsLine,
          route: null,
        ),
        (
          title: l.pictureInPicture,
          line: l.mobileDiscoverPipLine,
          route: SettingsPane.playback.route,
        ),
        (
          title: l.mobileDiscoverReading,
          line: l.mobileDiscoverReadingLine,
          route: null,
        ),
      ],
    ),
    (
      l.desktopDiscoverLibrary,
      [
        (title: l.tags, line: l.mobileDiscoverTagsLine, route: null),
        (
          title: l.offlineSmartList,
          line: l.mobileDiscoverOfflineLine,
          route: null,
        ),
        (
          title: l.transcriptsSearch,
          line: l.mobileDiscoverSearchLine,
          route: SettingsPane.transcripts.route,
        ),
      ],
    ),
    (
      l.desktopDiscoverAdding,
      [
        (
          title: l.mobileDiscoverShare,
          line: l.mobileDiscoverShareLine,
          route: null,
        ),
        (
          title: l.quickDownload,
          line: l.mobileDiscoverQuickLine,
          route: SettingsPane.downloads.route,
        ),
        (
          title: l.subscriptions,
          line: l.mobileDiscoverSubscriptionsLine,
          route: SettingsPane.subscriptions.route,
        ),
        (title: l.batchTitle, line: l.mobileDiscoverBatchLine, route: null),
      ],
    ),
    (
      l.settingsGroupServer,
      [
        (
          title: l.networkSettings,
          line: l.mobileDiscoverNetworksLine,
          route: SettingsPane.network.route,
        ),
        (
          title: l.syncTitle,
          line: l.mobileDiscoverSyncLine,
          route: SettingsPane.sync.route,
        ),
      ],
    ),
  ];
}
