import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../router.dart';
import '../settings_place.dart' show paneTitle;

/// A setting the palette can find, and the pane it lives on.
typedef EmberSetting = ({SettingEntry entry, EmberSettingsPane pane});

/// What decides whether a setting shows yet: a provider saved and where it
/// runs, and the switches that reveal the rest of their page.
typedef EmberSettingsState = ({
  bool provider,
  bool local,
  bool link,
  bool speech,
  bool screen,
  bool tags,
});

/// The group a pane is listed under, for a setting's path.
String paneGroup(MTLocalizations l, EmberSettingsPane pane) =>
    switch (pane.parent ?? pane) {
      EmberSettingsPane.server ||
      EmberSettingsPane.network ||
      EmberSettingsPane.subscriptions ||
      EmberSettingsPane.cookies => l.settingsGroupServer,
      EmberSettingsPane.downloads ||
      EmberSettingsPane.folders ||
      EmberSettingsPane.appearance ||
      EmberSettingsPane.desktop ||
      EmberSettingsPane.transcripts => l.settingsGroupApp,
      EmberSettingsPane.backup ||
      EmberSettingsPane.sync ||
      EmberSettingsPane.updates ||
      EmberSettingsPane.logs ||
      EmberSettingsPane.about => l.settingsGroupData,
      _ => l.settingsGroupAi,
    };

/// **Every setting in Ember's settings**, in the order of its panes. Each
/// [EmberSetting.entry]'s id is the `searchId` of its row, and a test walks
/// every pane to keep the two the same: a row added without an entry here
/// fails it.
List<EmberSetting> emberSettings(MTLocalizations l, EmberSettingsState s) {
  final all = <EmberSetting>[];
  void add(
    EmberSettingsPane pane,
    String id,
    String title,
    String words, {
    String? hidden,
    String? reveal,
  }) {
    final entry = SettingEntry(
      id: id,
      title: title,
      // A pane named as its group (Server) is said once, not twice.
      path: {
        paneGroup(l, pane),
        if (pane.parent case final parent?) paneTitle(l, parent),
        paneTitle(l, pane),
      }.toList(),
      words: settingWords(words),
    );
    all.add((
      entry: hidden == null ? entry : entry.hiddenBy(hidden, reveal: reveal),
      pane: pane,
    ));
  }

  const server = EmberSettingsPane.server;
  const network = EmberSettingsPane.network;
  add(server, 'server.url', l.serverUrl, l.settingsWordsServer);
  add(server, 'server.user', l.username, l.settingsWordsLogin);
  add(
    server,
    'server.cloudflare',
    l.settingsValueCloudflare,
    l.settingsWordsCloudflare,
  );
  add(server, 'server.version', l.desktopServerVersion, l.settingsWordsServer);
  add(network, 'network.add', l.desktopAddresses, l.settingsWordsAddresses);
  final subs = EmberSettingsPane.subscriptions;
  add(subs, 'subs.notify', l.notifyArrivals, l.settingsWordsArrivals);
  add(subs, 'subs.channels', l.subscriptions, l.settingsWordsChannels);
  final cookies = EmberSettingsPane.cookies;
  add(cookies, 'cookies.main', l.cookies, l.settingsWordsCookies);
  add(cookies, 'cookies.delete', l.cookiesDelete, l.settingsWordsCookies);

  final dl = EmberSettingsPane.downloads, folders = EmberSettingsPane.folders;
  add(dl, 'dl.quality', l.defaultQuality, l.settingsWordsQuality);
  add(dl, 'dl.text', l.desktopTranscriptFirst, l.settingsWordsFetchText);
  for (final (id, title) in [
    ('folders.offline', l.desktopOfflineFolder),
    ('folders.download', l.desktopDownloadFolder),
    ('folders.ask', l.desktopAskEachTime),
    ('folders.server', l.desktopServerFolders),
    ('folders.reveal', l.desktopRevealAfterDownload),
  ]) {
    add(folders, id, title, l.settingsWordsFolders);
  }
  final look = EmberSettingsPane.appearance;
  add(look, 'look.theme', l.theme, l.settingsWordsTheme);
  add(look, 'look.language', l.language, l.settingsWordsLanguage);
  add(look, 'look.size', l.desktopUiSize, l.settingsWordsUiSize);
  final desk = EmberSettingsPane.desktop;
  add(desk, 'desk.tray', l.desktopTrayOnClose, l.settingsWordsTray);
  add(desk, 'desk.startup', l.desktopStartWithWindows, l.settingsWordsStartup);
  add(desk, 'desk.hotkey', l.desktopGlobalShortcut, l.settingsWordsHotkey);
  add(desk, 'desk.links', l.desktopOfferCopiedLinks, l.settingsWordsClipboard);
  add(desk, 'desk.browser', l.desktopBrowserButton, l.settingsWordsBrowser);
  add(desk, 'desk.tips', l.desktopHints, l.settingsWordsTips);
  final tr = EmberSettingsPane.transcripts;
  add(tr, 'tr.show', l.subtitlesShow, l.settingsWordsSubtitles);
  add(tr, 'tr.size', l.subtitlesSize, l.settingsWordsSubtitles);
  add(tr, 'tr.background', l.subtitlesBackground, l.settingsWordsSubtitles);
  add(tr, 'tr.preferAi', l.textSourcePreferAi, l.settingsWordsHear);
  add(tr, 'tr.data', l.transcriptsExport, l.settingsWordsBackup);
  add(tr, 'tr.data', l.transcriptsImport, l.settingsWordsBackup);
  add(tr, 'tr.data', l.transcriptsDeleteAll, l.settingsWordsManageText);
  add(tr, 'tr.manage', l.transcriptsManage, l.settingsWordsManageText);
  add(
    EmberSettingsPane.transcriptsManage,
    'trm.machine',
    l.transcriptsManageMachine,
    l.settingsWordsManageText,
  );

  final backup = EmberSettingsPane.backup, sync = EmberSettingsPane.sync;
  add(backup, 'bk.import', l.desktopImportFromPhone, l.settingsWordsBackup);
  add(backup, 'bk.export', l.desktopExportForPhone, l.settingsWordsBackup);
  add(backup, 'bk.now', l.settingsBackup, l.settingsWordsBackup);
  add(backup, 'bk.now', l.desktopRestore, l.settingsWordsBackup);
  add(sync, 'sync.folder', l.desktopSyncFolder, l.settingsWordsSync);
  add(sync, 'sync.folder', l.desktopSyncForget, l.settingsWordsSync);
  final up = EmberSettingsPane.updates;
  add(up, 'up.version', l.version, l.settingsWordsUpdates);
  add(up, 'up.auto', l.autoCheckUpdates, l.settingsWordsUpdates);
  add(
    EmberSettingsPane.logs,
    'logs.main',
    l.diagnosticLogs,
    l.settingsWordsLogs,
  );
  final about = EmberSettingsPane.about;
  add(about, 'about.main', l.whatsNewThisVersion, l.settingsWordsAbout);
  add(about, 'about.discover', l.desktopDiscover, l.settingsWordsAbout);
  add(about, 'about.licenses', l.licenses, l.settingsWordsAbout);

  _ai(l, s, add);
  return all;
}

typedef _Add = void Function(
  EmberSettingsPane pane,
  String id,
  String title,
  String words, {
  String? hidden,
  String? reveal,
});

void _ai(MTLocalizations l, EmberSettingsState s, _Add add) {
  final link = EmberSettingsPane.assistant;
  final afterLink = s.link
      ? null
      : l.settingsSearchHiddenAfter(l.desktopAssistantAllow);
  add(link, 'link.allow', l.desktopAssistantAllow, l.settingsWordsMcp);
  for (final (id, title, words) in [
    ('link.prepare', l.desktopAssistantPrepare, l.settingsWordsFrames),
    ('link.save', l.desktopAssistantSave, l.settingsWordsSave),
    ('link.point', l.desktopAssistantPoint, l.settingsWordsMcp),
    ('link.scope', l.desktopAssistantScope, l.settingsWordsMcp),
    ('link.assistants', l.desktopAssistants, l.settingsWordsMcp),
    ('link.prompts', l.desktopAssistantUses, l.settingsWordsMcp),
    ('link.read', l.desktopAssistantRead, l.settingsWordsSent),
  ]) {
    add(link, id, title, words, hidden: afterLink, reveal: 'link.allow');
  }

  final provider = EmberSettingsPane.provider;
  final none = s.provider ? null : l.settingsSearchHiddenProvider;
  if (!s.provider) {
    add(provider, 'ai.add', l.aiProviderAdd, l.settingsWordsProvider);
  }
  void needs(String id, String title, String words, {String? only}) => add(
    provider,
    id,
    title,
    words,
    hidden: none ?? only,
    reveal: none != null ? 'ai.add' : 'ai.local',
  );
  needs('ai.provider', l.aiProviderRowProvider, l.settingsWordsProvider);
  needs('ai.key', l.aiProviderRowKey, l.settingsWordsKey);
  needs('ai.test', l.aiProviderRowTest, l.settingsWordsTest);
  needs('ai.local', l.aiProviderLocalOnly, l.settingsWordsLocal);
  needs(
    'ai.context',
    l.aiProviderContext,
    l.settingsWordsLocal,
    only: s.local ? null : l.settingsSearchHiddenLocal,
  );
  needs('ai.month', l.aiProviderThisMonth, l.settingsWordsCap);
  needs(
    'ai.cap',
    l.aiProviderCap,
    l.settingsWordsCap,
    only: s.local ? l.settingsSearchHiddenOnline : null,
  );
  needs('ai.notices', l.aiNoticesTitle, l.settingsWordsNotices);
  needs('ai.daily', l.aiAutoPerDay, l.settingsWordsDaily);
  needs('ai.sent', l.aiProviderSentLog, l.settingsWordsSent);

  final tags = EmberSettingsPane.autoTags;
  add(tags, 'tags.on', l.aiTaskTags, l.settingsWordsTags);
  add(tags, 'tags.model', l.autoTagsModel, l.settingsWordsTags);
  add(
    tags,
    'tags.list',
    l.autoTagsListTitle,
    l.settingsWordsTags,
    hidden: s.tags ? null : l.settingsSearchHiddenAfter(l.aiTaskTags),
    reveal: 'tags.on',
  );
  final tx = EmberSettingsPane.translation;
  add(tx, 'tx.on', l.aiTaskTranslation, l.settingsWordsTranslate);
  add(tx, 'tx.model', l.translateFactModel, l.settingsWordsTranslate);
  add(tx, 'tx.first', l.translateFirst, l.settingsWordsTranslate);
  add(tx, 'tx.terms', l.translateTerms, l.settingsWordsTranslate);
  final sum = EmberSettingsPane.summary;
  add(sum, 'sum.model', l.translateFactModel, l.settingsWordsSummary);
  add(sum, 'sum.length', l.aiSummaryLength, l.settingsWordsSummary);
  add(sum, 'sum.screen', l.aiSummaryScreenSetting, l.settingsWordsSummary);
  add(sum, 'sum.extra', l.aiSummaryExtra, l.settingsWordsSummary);
  add(sum, 'sum.terms', l.aiSummaryTerms, l.settingsWordsSummary);
  final ask = EmberSettingsPane.questions;
  add(ask, 'ask.on', l.aiTaskQuestions, l.settingsWordsQuestions);
  add(ask, 'ask.model', l.askModel, l.settingsWordsQuestions);
  add(ask, 'ask.steps', l.askSteps, l.settingsWordsQuestions);
  add(ask, 'ask.tokens', l.askTokens, l.settingsWordsQuestions);

  final speech = EmberSettingsPane.speech;
  final afterSpeech = s.speech
      ? null
      : l.settingsSearchHiddenAfter(l.desktopSpeechSwitch);
  add(speech, 'speech.on', l.desktopSpeechSwitch, l.settingsWordsSpeech);
  for (final (id, title) in [
    ('speech.model', l.desktopSpeechModel),
    ('speech.when', l.desktopSpeechWhen),
    ('speech.queue', l.desktopSpeechQueue),
  ]) {
    add(
      speech,
      id,
      title,
      l.settingsWordsSpeech,
      hidden: afterSpeech,
      reveal: 'speech.on',
    );
  }
  final screen = EmberSettingsPane.screen;
  add(screen, 'screen.on', l.desktopScreenSwitch, l.settingsWordsOcr);
  add(
    screen,
    'screen.langs',
    l.desktopScreenLanguages,
    l.settingsWordsOcr,
    hidden: s.screen
        ? null
        : l.settingsSearchHiddenAfter(l.desktopScreenSwitch),
    reveal: 'screen.on',
  );

  final privacy = EmberSettingsPane.privacy;
  add(privacy, 'ai.stopAll', l.settingsGroupAi, l.settingsWordsStopAi);
  add(privacy, 'priv.private', l.aiPrivateTitle, l.settingsWordsPrivate);
  add(privacy, 'priv.sent', l.aiProviderSentLog, l.settingsWordsSent);
  add(privacy, 'priv.erase', l.aiEraseRow, l.settingsWordsErase);
  add(
    privacy,
    'priv.unprotected',
    l.aiUnprotectedTitle,
    l.settingsWordsPrivate,
  );
}
