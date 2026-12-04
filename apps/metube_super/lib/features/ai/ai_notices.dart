import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../../router.dart';
import '../home/download_watcher.dart';
import '../home/notifications.dart';
import '../library/library_providers.dart';
import 'ai_ends.dart';
import 'ai_failure_text.dart';
import 'provider_data.dart';

/// Tells the user when AI work ends while they are away from the app: a
/// long translation, a listening, a summary, or a failure of any of them.
/// The rule of when is [aiNoticeWanted]; on this phone "looking" is the app
/// being in front, where the work says its end itself.
final aiNoticesProvider = Provider<void>((ref) {
  ref.listen(aiEndsProvider, (_, end) {
    if (end != null) unawaited(_notify(ref, end));
  });
});

Future<void> _notify(Ref ref, AiEnd end) async {
  try {
    final on = await ref.read(aiProviderStoreProvider).noticesOn();
    final looking =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (!aiNoticeWanted(
      on: on,
      looking: looking,
      automatic: false,
      failed: end.failure != null,
      took: end.took,
    )) {
      return;
    }
    final l = mtLocalizationsFor(ref.read(settingsProvider).localeCode);
    final text = aiNoticeText(l, end);
    await ref
        .read(notificationsProvider)
        .showResult(
          aiNoticeId(end),
          title: text.title,
          body: text.body,
          channelId: DownloadNotifications.aiChannelId,
          channelName: l.aiNoticesChannel,
          payload: aiNoticePayload(end),
          isError: end.failure != null,
        );
  } on Object catch (e) {
    // A phone without the notifications plugin, or a refused permission:
    // the work's result is in the app all the same.
    try {
      unawaited(
        ref.read(loggerProvider).error('ai notice failed', cause: e, tag: 'ai'),
      );
    } on Object {
      // No logger in this environment.
    }
  }
}

/// One notification per clip and kind of work, so a second try replaces
/// the first. Never below 2, so it cannot take id 1, which the foreground
/// service's own notification holds.
int aiNoticeId(AiEnd end) =>
    ('ai|${end.work.name}|${end.canonicalUrl}'.hashCode & 0x7ffffffe) + 2;

/// What a tap opens: the clip's summary, its text, or the clip itself.
String aiNoticePayload(AiEnd end) => switch (end.work) {
  AiWork.summary => 'ai:summary:${end.canonicalUrl}',
  AiWork.translate || AiWork.hear => 'ai:text:${end.canonicalUrl}',
  AiWork.tags => 'ai:clip:${end.canonicalUrl}',
};

/// The notification's words. The title is isolated, so an Arabic one in an
/// English line keeps the marks around it in place.
({String title, String body}) aiNoticeText(MTLocalizations l, AiEnd end) {
  final title = mtName(end.title);
  if (end.failure case final f?) {
    return (
      title: switch (end.work) {
        AiWork.translate => l.aiNoticeTranslateFailed(title),
        AiWork.hear => l.aiNoticeHearFailed(title),
        AiWork.summary => l.aiNoticeSummaryFailed(title),
        AiWork.tags => l.aiNoticeTagsFailed(title),
      },
      body: aiFailureText(l, f),
    );
  }
  return switch (end.work) {
    AiWork.translate => (
      title: l.aiNoticeTranslated(title),
      body: l.aiNoticeTranslatedBody(
        mtName(mtSpokenLanguageName(end.language ?? '')),
      ),
    ),
    AiWork.hear => (title: l.aiNoticeHeard(title), body: l.aiNoticeHeardBody),
    AiWork.summary => (
      title: l.aiNoticeSummarised(title),
      body: l.aiNoticeSummarisedBody,
    ),
    AiWork.tags => (title: l.aiNoticeTagged(title), body: l.aiNoticeTaggedBody),
  };
}

/// A tapped AI notification: false when [payload] is not one. The library
/// lights the clip, and opens its summary or its text over it.
bool openAiNotice(WidgetRef ref, String payload) {
  final parts = payload.split(':');
  if (parts.length < 3 || parts.first != 'ai') return false;
  final url = parts.sublist(2).join(':');
  router.go('/');
  ref.read(highlightedItemProvider.notifier).state = url;
  if (parts[1] != 'clip') {
    ref.read(aiOpenProvider.notifier).state = (
      canonicalUrl: url,
      summary: parts[1] == 'summary',
    );
  }
  return true;
}
