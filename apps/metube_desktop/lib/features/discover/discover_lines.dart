import 'package:mt_ui/mt_ui.dart';

import '../../data/desktop_habits.dart';
import '../../router.dart';
import '../library/clip_keys.dart';

/// One feature: its name, a line on what it does, the keys that reach it,
/// and where "Try it" goes, when it can go somewhere with nothing chosen.
typedef DiscoverLine = ({
  String title,
  String line,
  List<String> keys,
  void Function()? tryIt,
});

/// Every feature worth finding, in groups. [go] opens a place;
/// [shortcuts] opens the shortcuts sheet.
///
/// The AI group leads: it is the part of the app nobody finds by looking
/// around, since it shows nothing until a key is set. Its first lines need
/// a provider; the three after the provider's own line do not.
List<(String, List<DiscoverLine>)> discoverGroups(
  MTLocalizations l, {
  required void Function(String route) go,
  required void Function() shortcuts,
}) => [
  (
    l.settingsGroupAi,
    [
      (
        title: l.aiTaskSummary,
        line: l.desktopDiscoverAiSummary,
        keys: const [],
        tryIt: null,
      ),
      (
        title: l.aiTaskQuestions,
        line: l.desktopDiscoverAiAsk,
        keys: const [],
        tryIt: null,
      ),
      (
        title: l.aiTaskTranslation,
        line: l.desktopDiscoverAiTranslation,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.translation.route),
      ),
      (
        title: l.aiTaskTags,
        line: l.desktopDiscoverAiTags,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.autoTags.route),
      ),
      (
        title: l.aiProviderTitle,
        line: l.desktopDiscoverAiKey,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.provider.route),
      ),
      (
        title: l.desktopSpeechTitle,
        line: l.desktopDiscoverAiSpeech,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.speech.route),
      ),
      (
        title: l.desktopScreenTitle,
        line: l.desktopDiscoverAiScreen,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.screen.route),
      ),
      (
        title: l.desktopAssistantTitle,
        line: l.desktopDiscoverAiAssistant,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.assistant.route),
      ),
    ],
  ),
  (
    l.desktopDiscoverWatching,
    [
      (
        title: l.subtitles,
        line: l.desktopDiscoverSubtitles,
        keys: ['C'],
        tryIt: null,
      ),
      (
        title: l.desktopTheater,
        line: l.desktopDiscoverTheater,
        keys: const [],
        tryIt: null,
      ),
      (
        title: l.desktopListeningRoom,
        line: l.desktopDiscoverListening,
        keys: ['F11'],
        tryIt: null,
      ),
      (
        title: l.desktopDiscoverMini,
        line: l.desktopDiscoverMiniLine,
        keys: ['Ctrl M'],
        tryIt: null,
      ),
      (
        title: l.desktopGlobalShortcut,
        line: l.desktopGlobalShortcutHint(GlobalPlayKey.label),
        keys: const [],
        tryIt: () => go(EmberSettingsPane.desktop.route),
      ),
    ],
  ),
  (
    l.desktopDiscoverSaid,
    [
      (
        title: l.desktopReadingRoom,
        line: l.desktopDiscoverReading,
        keys: [ClipKeys.reading],
        tryIt: null,
      ),
      (
        title: l.desktopDiscoverSearch,
        line: l.desktopDiscoverSearchLine,
        keys: ['Ctrl K'],
        tryIt: null,
      ),
      (
        title: l.desktopDiscoverChapters,
        line: l.desktopDiscoverChaptersLine,
        keys: const [],
        tryIt: null,
      ),
      (
        title: l.desktopDiscoverExport,
        line: l.desktopDiscoverExportLine,
        keys: const [],
        tryIt: null,
      ),
    ],
  ),
  (
    l.desktopDiscoverLibrary,
    [
      (
        title: l.desktopDiscoverChoose,
        line: l.desktopDiscoverChooseLine,
        keys: ['Ctrl', 'Shift'],
        tryIt: null,
      ),
      (
        title: l.desktopStats,
        line: l.desktopDiscoverStatsLine,
        keys: const [],
        tryIt: () => go(EmberRoutes.stats),
      ),
      (
        title: l.desktopChannels,
        line: l.desktopNotifyArrivalsHint,
        keys: const [],
        tryIt: () => go(EmberRoutes.channels),
      ),
      (
        title: l.desktopDiscoverPhone,
        line: l.desktopDiscoverPhoneLine,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.sync.route),
      ),
    ],
  ),
  (
    l.desktopDiscoverAdding,
    [
      (
        title: l.desktopDiscoverAddLink,
        line: l.desktopDiscoverAddLinkLine,
        keys: ['Ctrl V'],
        tryIt: null,
      ),
      (
        title: l.desktopDiscoverDragOut,
        line: l.desktopDiscoverDragOutLine,
        keys: const [],
        tryIt: null,
      ),
      (
        title: l.desktopDiscoverBrowser,
        line: l.desktopDiscoverBrowserLine,
        keys: const [],
        tryIt: () => go(EmberSettingsPane.desktop.route),
      ),
      (
        title: l.desktopShortcutsTitle,
        line: l.desktopDiscoverShortcutsLine,
        keys: ['?'],
        tryIt: shortcuts,
      ),
    ],
  ),
];
