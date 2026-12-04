import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart' show MTPlayerAction;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/subtitles.dart';
import '../transcripts/transcripts_state.dart';
import 'ai_failure_text.dart';
import 'hear_data.dart';
import 'hear_jobs.dart';
import 'hear_phone.dart' show phoneHearMaxMinutes;
import 'hear_sheet.dart';
import 'hear_sheet_phone.dart' show HearChoice;
import 'phone_speech_files.dart';
import 'translate_data.dart';

/// "Translate" in the slot "Transcript" leaves empty on a clip with no
/// text: the player's row and the reels' rail. While the clip is heard it
/// shows how far, and a tap stops it. Null when it does not apply.
MTPlayerAction? hearAction(
  BuildContext context,
  WidgetRef ref,
  LibraryItem? item, {
  required bool hasText,
}) {
  if (item == null || hasText || !ref.watch(hearOfferedProvider)) return null;
  final l = context.mtl;
  final job = ref.watch(hearJobsProvider)[item.canonicalUrl];
  if (job != null && job.busy) {
    return MTPlayerAction(
      icon: MTIcons.close,
      label: job.waiting ? l.processingWaiting : l.percentValue(job.percent),
      highlighted: true,
      onTap: () =>
          ref.read(hearJobsProvider.notifier).cancel(item.canonicalUrl),
    );
  }
  return MTPlayerAction(
    icon: MTIcons.translate,
    label: l.hearAction,
    onTap: () => unawaited(openHearing(context, item)),
  );
}

/// Whether a transcript of [url] was heard on a phone: by Gemini, whose
/// times were asked for, not measured, or by the phone's own model.
bool heardOnPhone(WidgetRef ref, String url) =>
    ref
        .read(transcriptIndexProvider)
        .valueOrNull
        ?.shownFor(url)
        .any((t) => t.approxTiming || t.model == phoneSpeechModel.id) ??
    false;

/// The clip menu's row for the same, above where "Transcript" would be.
class HearMenuTile extends ConsumerWidget {
  const HearMenuTile({super.key, required this.item, required this.host});

  final LibraryItem item;

  /// The screen under the menu, which outlives it.
  final BuildContext host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(hearOfferedProvider)) return const SizedBox.shrink();
    final p = MTThemeX.of(context).palette;
    return ListTile(
      leading: MTIcon(MTIcons.translate, color: p.accentInk),
      title: Text(
        context.mtl.hearMenu,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: p.accentInk, fontWeight: FontWeight.w700),
      ),
      onTap: () {
        Navigator.pop(context);
        unawaited(openHearing(host, item));
      },
    );
  }
}

/// How the last attempt ended, when it did not: said first. Otherwise the
/// sheet, then the hearing itself, then a notice once the translation is
/// on the video.
///
/// Read through the app's container, not a widget's ref: opened from the
/// clip menu, the menu closes first and takes its own ref with it.
Future<void> openHearing(BuildContext context, LibraryItem item) async {
  final ref = ProviderScope.containerOf(context, listen: false);
  final url = item.canonicalUrl;
  final last = ref.read(hearJobsProvider)[url];
  if (last != null && !last.busy) {
    await _problem(context, ref, item, last);
    return;
  }
  // Loaded first: the language offered first is the user's saved choice,
  // and read before it loads it falls back to the interface's language.
  await ref.read(hearKeyProvider.future);
  await ref.read(phoneSpeechProvider.future);
  await ref.read(translateWishesProvider.future);
  if (!context.mounted) return;
  final choice = await showMTSheet<HearChoice>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => HearSheet(item: item),
  );
  if (choice == null) return;
  final shown = await ref
      .read(hearJobsProvider.notifier)
      .start(item, choice.to, phone: choice.phone, translate: choice.translate);
  if (!context.mounted) return;
  final l = context.mtl;
  if (shown != null) {
    // On the phone, what was said is kept when only its translation fails.
    final untranslated = ref.read(hearJobsProvider)[url]?.failure;
    if (untranslated != null) ref.read(hearJobsProvider.notifier).dismiss(url);
    showMTNotice(
      context,
      message: untranslated != null
          ? l.hearSaidOnly(aiFailureText(l, untranslated))
          : shown.source == Transcript.translation
          ? l.hearDone
          : l.hearDoneSaid,
      kind: MTNoticeKind.done,
      icon: MTIcons.translate,
      actionLabel: l.hearHide,
      onAction: () => ref.read(subtitlePrefsProvider).shown.value = false,
    );
    return;
  }
  final job = ref.read(hearJobsProvider)[url];
  if (job != null) await _problem(context, ref, item, job);
}

/// What stopped the hearing, in the words of its own case, with the one
/// thing to do about it. Shown once: the button then offers itself again.
Future<void> _problem(
  BuildContext context,
  ProviderContainer ref,
  LibraryItem item,
  HearJob job,
) async {
  final l = context.mtl;
  ref.read(hearJobsProvider.notifier).dismiss(item.canonicalUrl);
  final f = job.failure;
  final shared = ref.read(hearKeyProvider).valueOrNull?.shared ?? false;
  final (title, body, action) = switch (f?.kind) {
    null => (l.hearSilentTitle, l.hearSilentBody, null),
    _ when f?.code == 'phone_model' => (
      l.hearPhone,
      l.hearPhoneModelGone,
      null,
    ),
    _ when f?.code == 'phone_engine' => (l.hearPhone, l.hearPhoneEngine, null),
    _ when f?.code == 'phone_busy' => (
      l.hearPhone,
      l.hearPhoneBusy,
      _Next.retry,
    ),
    _ when f?.code == 'server' => (l.hearMenu, l.aiFailServer, _Next.retry),
    _ when f?.code == 'phone_audio' => (
      l.hearPhone,
      l.hearPhoneAudio,
      _Next.retry,
    ),
    _ when f?.code == 'phone_length' => (
      l.hearTooLargeTitle,
      l.hearTooLargeBody(phoneHearMaxMinutes),
      null,
    ),
    AiFailureKind.dailyQuota => (
      l.hearDailyTitle,
      l.hearDailyBody,
      shared ? null : _Next.changeKey,
    ),
    AiFailureKind.inputTooLong when f?.code == 'format' => (
      l.hearMenu,
      l.hearFormat,
      null,
    ),
    AiFailureKind.inputTooLong => (
      l.hearTooLargeTitle,
      l.hearTooLargeBody(hearMaxMinutes),
      null,
    ),
    // Busy at the provider, or held past the wait: each model in the
    // key's list was tried, and later it usually answers.
    AiFailureKind.providerDown || AiFailureKind.cutAfterSend => (
      l.hearBusyTitle,
      l.hearBusyBody,
      _Next.retry,
    ),
    AiFailureKind.unreachable => (
      l.hearUnreachableTitle,
      l.hearUnreachableBody,
      _Next.retry,
    ),
    AiFailureKind.keyRejected => (
      l.hearMenu,
      l.hearKeyRejected,
      shared ? null : _Next.changeKey,
    ),
    _ => (l.hearMenu, aiFailureText(l, f!), null),
  };
  final next = await showMTSheet<_Next>(
    context: context,
    useRootNavigator: true,
    builder: (sheet) => _ProblemSheet(title: title, body: body, action: action),
  );
  if (next == null || !context.mounted) return;
  if (next == _Next.changeKey) {
    await ref.read(hearKeyProvider.notifier).delete();
  }
  if (context.mounted) await openHearing(context, item);
}

enum _Next { retry, changeKey }

class _ProblemSheet extends StatelessWidget {
  const _ProblemSheet({
    required this.title,
    required this.body,
    required this.action,
  });

  final String title;
  final String body;
  final _Next? action;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: MTSpace.sm),
          Text(body, style: text.bodyMedium?.copyWith(color: p.ink2)),
          const SizedBox(height: MTSpace.lg),
          if (action case final next?)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(next),
              child: Text(next == _Next.retry ? l.tryAgain : l.hearChangeKey),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }
}
