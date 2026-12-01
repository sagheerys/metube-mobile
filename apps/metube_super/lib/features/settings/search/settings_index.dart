import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../settings_sections.dart';

/// A setting the search can find: its pane (none for one on the settings
/// home itself), and the page inside the pane it lives on (a feature of
/// the provider's, managing transcripts).
typedef SuperSetting = ({SettingEntry entry, SettingsPane? pane, String? page});

/// What decides whether a setting shows yet: a provider saved and where
/// it runs, and the transcripts switch that reveals the subtitles.
typedef SuperSettingsState = ({bool provider, bool local, bool transcripts});

/// A page inside a pane: its address under the pane's.
String settingRoute(SuperSetting s) => switch (s.pane) {
  null => '/settings',
  final pane => s.page == null ? pane.route : '${pane.route}/${s.page}',
};

/// The pane's name as its row on the settings home says it.
String paneTitle(MTLocalizations l, SettingsPane pane) => switch (pane) {
  SettingsPane.server => l.serverConfiguration,
  SettingsPane.network => l.networkSettings,
  SettingsPane.subscriptions => l.subscriptions,
  SettingsPane.cookies => l.cookies,
  SettingsPane.downloads => l.settingsDownloads,
  SettingsPane.playback => l.settingsPlayback,
  SettingsPane.appearance => l.appearanceAndLanguage,
  SettingsPane.transcripts => l.settingsTranscripts,
  SettingsPane.library => l.yourLibrary,
  SettingsPane.backup => l.settingsBackup,
  SettingsPane.sync => l.syncTitle,
  SettingsPane.updates => l.updates,
  SettingsPane.logs => l.diagnosticLogs,
  SettingsPane.about => l.aboutApp,
  SettingsPane.provider => l.aiProviderTitle,
  SettingsPane.privacy => l.aiPrivacyTitle,
};

String _group(MTLocalizations l, SettingsPane pane) => switch (pane) {
  SettingsPane.server ||
  SettingsPane.network ||
  SettingsPane.subscriptions ||
  SettingsPane.cookies => l.settingsGroupServer,
  SettingsPane.downloads ||
  SettingsPane.playback ||
  SettingsPane.appearance ||
  SettingsPane.transcripts => l.settingsGroupApp,
  SettingsPane.provider || SettingsPane.privacy => l.settingsGroupAi,
  _ => l.settingsGroupData,
};

String _pageTitle(MTLocalizations l, String page) => switch (page) {
  'autoTags' => l.aiTaskTags,
  'translation' => l.aiTaskTranslation,
  'summary' => l.aiTaskSummary,
  'questions' => l.aiTaskQuestions,
  _ => l.transcriptsManage,
};

/// **Every setting in Super's settings**, in the order of its pages. Each
/// entry's id marks its row there, and a test walks every page to keep the
/// two the same: a row added without an entry here fails it.
List<SuperSetting> superSettings(MTLocalizations l, SuperSettingsState s) {
  final all = <SuperSetting>[];
  void add(
    SettingsPane? pane,
    String id,
    String title,
    String words, {
    String? page,
    String? hidden,
    String? reveal,
  }) {
    final entry = SettingEntry(
      id: id,
      title: title,
      path: [
        if (pane == null)
          l.settingsGroupAi
        else ...[
          _group(l, pane),
          paneTitle(l, pane),
          if (page != null) _pageTitle(l, page),
        ],
      ],
      words: settingWords(words),
    );
    all.add((
      entry: hidden == null ? entry : entry.hiddenBy(hidden, reveal: reveal),
      pane: pane,
      page: page,
    ));
  }

  const server = SettingsPane.server;
  add(server, 'server.url', l.serverUrl, l.settingsWordsServer);
  add(server, 'server.lan', l.desktopSetupSearch, l.settingsWordsLan);
  add(server, 'server.user', l.username, l.settingsWordsLogin);
  add(server, 'server.password', l.password, l.settingsWordsLogin);
  add(
    server,
    'server.cloudflare',
    l.cloudflareAccess,
    l.settingsWordsCloudflare,
  );
  const net = SettingsPane.network;
  add(net, 'net.auto', l.autoUrlSwitching, l.settingsWordsAutoSwitch);
  add(net, 'net.local', l.localUrlLabel, l.settingsWordsAddresses);
  add(net, 'net.add', l.addEndpoint, l.settingsWordsAddresses);
  const subs = SettingsPane.subscriptions;
  add(subs, 'subs.notify', l.notifyArrivals, l.settingsWordsArrivals);
  const cookies = SettingsPane.cookies;
  add(cookies, 'cookies.main', l.cookies, l.settingsWordsCookies);
  add(cookies, 'cookies.delete', l.cookiesDelete, l.settingsWordsCookies);

  const dl = SettingsPane.downloads, play = SettingsPane.playback;
  add(dl, 'dl.quality', l.defaultQuality, l.settingsWordsQuality);
  add(dl, 'dl.quick', l.quickDownload, l.settingsWordsQuick);
  add(dl, 'dl.wifi', l.wifiOnly, l.settingsWordsWifi);
  add(dl, 'dl.retry', l.autoRetry, l.settingsWordsRetry);
  add(play, 'play.compat', l.compatiblePlayback, l.settingsWordsCompat);
  add(play, 'play.pip', l.pictureInPicture, l.settingsWordsPip);
  const look = SettingsPane.appearance;
  add(look, 'look.theme', l.theme, l.settingsWordsTheme);
  add(look, 'look.language', l.language, l.settingsWordsLanguage);
  const tr = SettingsPane.transcripts;
  add(tr, 'tr.search', l.transcriptsSearch, l.settingsWordsSearchInside);
  add(tr, 'tr.screen', l.screenPhoneSwitch, l.settingsWordsOcr);
  add(tr, 'tr.screenSend', l.screenSendSwitch, l.settingsWordsOcr);
  final afterText = s.transcripts
      ? null
      : l.settingsSearchHiddenAfter(l.transcriptsSearch);
  for (final (id, title, words) in [
    ('tr.manage', l.transcriptsManage, l.settingsWordsManageText),
    ('tr.show', l.subtitlesShow, l.settingsWordsSubtitles),
    ('tr.size', l.subtitlesSize, l.settingsWordsSubtitles),
    ('tr.background', l.subtitlesBackground, l.settingsWordsSubtitles),
    ('tr.shorts', l.subtitlesInShorts, l.settingsWordsShorts),
    ('tr.preferAi', l.textSourcePreferAi, l.settingsWordsHear),
  ]) {
    add(tr, id, title, words, hidden: afterText, reveal: 'tr.search');
  }
  add(
    tr,
    'trm.machine',
    l.transcriptsManageMachine,
    l.settingsWordsManageText,
    page: 'manage',
  );

  const backup = SettingsPane.backup;
  add(backup, 'bk.export', l.exportShare, l.settingsWordsBackup);
  add(backup, 'bk.file', l.pickAnotherFile, l.settingsWordsBackup);
  add(
    SettingsPane.sync,
    'sync.folder',
    l.desktopSyncFolder,
    l.settingsWordsSync,
  );
  const up = SettingsPane.updates;
  add(up, 'up.check', l.checkForUpdates, l.settingsWordsUpdates);
  add(up, 'up.auto', l.autoCheckUpdates, l.settingsWordsUpdates);
  add(SettingsPane.logs, 'logs.main', l.searchLogs, l.settingsWordsLogs);
  add(SettingsPane.about, 'about.licenses', l.licenses, l.settingsWordsAbout);

  _ai(l, s, add);
  return all;
}

typedef _Add = void Function(
  SettingsPane? pane,
  String id,
  String title,
  String words, {
  String? page,
  String? hidden,
  String? reveal,
});

void _ai(MTLocalizations l, SuperSettingsState s, _Add add) {
  const provider = SettingsPane.provider;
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
  needs('ai.month', l.aiProviderThisMonthPhone, l.settingsWordsCap);
  needs(
    'ai.cap',
    l.aiProviderCap,
    l.settingsWordsCap,
    only: s.local ? l.settingsSearchHiddenOnline : null,
  );
  needs('ai.notices', l.aiNoticesTitle, l.settingsWordsNotices);
  needs('ai.daily', l.aiAutoPerDay, l.settingsWordsDaily);
  needs('ai.sent', l.aiProviderSentLog, l.settingsWordsSent);
  // Hearing a clip with no text needs no provider of the app's own.
  add(provider, 'hear.on', l.hearSwitch, l.settingsWordsHear);
  add(provider, 'hear.who', l.hearWho, l.settingsWordsHear);
  add(provider, 'hear.phone', l.hearPhone, l.settingsWordsHear);

  add(
    provider,
    'tags.here',
    l.autoTagsHere,
    l.settingsWordsTags,
    page: 'autoTags',
  );
  add(
    provider,
    'tags.model',
    l.autoTagsModel,
    l.settingsWordsTags,
    page: 'autoTags',
  );
  for (final (id, title) in [
    ('tx.on', l.aiTaskTranslation),
    ('tx.model', l.translateFactModel),
    ('tx.first', l.translateFirst),
    ('tx.terms', l.translateTerms),
  ]) {
    add(provider, id, title, l.settingsWordsTranslate, page: 'translation');
  }
  for (final (id, title) in [
    ('sum.model', l.translateFactModel),
    ('sum.length', l.aiSummaryLength),
    ('sum.extra', l.aiSummaryExtra),
    ('sum.terms', l.aiSummaryTerms),
  ]) {
    add(provider, id, title, l.settingsWordsSummary, page: 'summary');
  }
  for (final (id, title) in [
    ('ask.on', l.aiTaskQuestions),
    ('ask.model', l.askModel),
    ('ask.steps', l.askSteps),
    ('ask.tokens', l.askTokens),
  ]) {
    add(provider, id, title, l.settingsWordsQuestions, page: 'questions');
  }

  const privacy = SettingsPane.privacy;
  // Its switch heads the AI group on the settings home.
  add(null, 'ai.stopAll', l.settingsGroupAi, l.settingsWordsStopAi);
  add(privacy, 'priv.private', l.aiPrivateTitle, l.settingsWordsPrivate);
  add(privacy, 'priv.sent', l.aiSentAll, l.settingsWordsSent);
  add(privacy, 'priv.erase', l.aiEraseRow, l.settingsWordsErase);
}
