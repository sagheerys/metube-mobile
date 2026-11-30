import '../../features/ai/other_model.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/card_data.dart';
import '../../di.dart';
import '../../data/ai/privacy_data.dart';
import '../../data/library_data.dart';
import '../../data/screen/screen_data.dart';
import '../../data/transcripts_data.dart';
import '../../features/ai/ai_failure_text.dart';
import '../../router.dart';
import '../right_panel.dart';
import 'summary_card.dart';
import 'summary_offer.dart';
import 'summary_states.dart';

export 'summary_offer.dart' show costLine;

/// The side panel's summary of the playing clip: its card when there is
/// one, otherwise what is missing and the way to it. A card being made
/// goes on when the panel shows something else; it is held by the clip.
class SummaryView extends ConsumerWidget {
  const SummaryView({
    super.key,
    required this.item,
    required this.player,
    required this.onTranscript,
  });

  final PlaylistItem item;
  final MTPlayer player;

  /// Shows the transcript tab, where a clip with no text is transcribed.
  final VoidCallback onTranscript;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final url = item.canonicalUrl;
    final key = (canonicalUrl: url, serverFilename: item.serverFilename);
    final saved = ref.watch(clipCardProvider(url));
    final job = ref.watch(cardJobsProvider)[url];
    final transcript = ref.watch(transcriptForProvider(key)).valueOrNull;
    // The reading as it is, whatever the setting: a card made with it is
    // stale once it is read again or deleted.
    final screenRead = ref.watch(screenTextForProvider(url)).valueOrNull;
    final screenUsed = ref.watch(summaryScreenForProvider(url)).valueOrNull;
    final jobs = ref.read(cardJobsProvider.notifier);

    Future<void> make({bool overEdit = false}) async {
      final t = ref.read(transcriptForProvider(key)).valueOrNull;
      final said = t == null || t.isEmpty ? null : t;
      final screen = await ref.read(summaryScreenForProvider(url).future);
      if (said == null && screen == null) return;
      if (!context.mounted) return;
      if (overEdit &&
          !await showMTConfirm(
            context,
            title: l.aiSummaryReplaceTitle,
            message: l.aiSummaryReplaceMessage,
            confirmLabel: l.aiSummaryReplace,
            cancelLabel: l.cancel,
          )) {
        return;
      }
      final items = await ref.read(libraryItemsProvider.future);
      final entry = items.where((i) => i.canonicalUrl == url).firstOrNull;
      await jobs.start(
        cardClipOf(item, entry),
        said,
        screen: screen,
        replaceEdited: overEdit,
      );
    }

    if (job != null) {
      final failure = job.failure;
      if (failure == null) {
        return SummaryFrame(
          title: l.aiSummaryBusy,
          message: job.steps > 1 ? l.aiSummaryPart(job.step, job.steps) : '',
          busy: true,
          progress: job.steps > 1 ? (job.step - 1) / job.steps : null,
          actions: [
            SummaryLink(
              label: l.cancel,
              dim: true,
              onTap: () => jobs.cancel(url),
            ),
          ],
        );
      }
      return _failed(context, ref, failure, () {
        jobs.dismiss(url);
        unawaited(make());
      });
    }
    if (saved is AsyncLoading) return const Center(child: MTSpinner());
    final artifact = saved.valueOrNull;
    if (artifact != null) {
      if (ClipCard.fromJson(artifact.data) case final card?) {
        final stale = cardIsStale(
          artifact,
          card,
          transcript: transcript,
          screen: screenRead == null || screenRead.isEmpty ? null : screenRead,
        );
        return SummaryCard(
          key: ValueKey(url),
          title: item.title,
          artifact: artifact,
          card: card,
          player: player,
          stale: stale,
          // Read after a card made from speech alone: it shows what was
          // not said. Not for an assistant's card, which was not asked.
          screenAfter:
              !stale &&
              screenUsed != null &&
              card.basis.spoken &&
              !card.basis.screen &&
              artifact.assistant == null,
          onRegenerate: () => unawaited(make(overEdit: artifact.edited)),
          onEdit: () => unawaited(_edit(context, ref, artifact, card)),
          onDelete: () => unawaited(_delete(context, ref, url)),
        );
      }
    }
    return SingleChildScrollView(
      child: SummaryOffer(
        textKey: key,
        onTranscript: onTranscript,
        onMake: () => unawaited(make()),
      ),
    );
  }

  Widget _failed(
    BuildContext context,
    WidgetRef ref,
    AiFailure failure,
    VoidCallback retry,
  ) {
    final l = context.mtl;
    final local = ref.read(cardProviderProvider)?.settings.local ?? false;
    return SingleChildScrollView(
      child: SummaryFrame(
        icon: MTIcons.alert,
        warn: true,
        title: l.aiSummaryFailed,
        message: aiFailureTextFor(l, failure, local: local),
        actions: [
          SummaryLink(
            label: l.aiSummaryProviderPage,
            icon: MTIcons.settings,
            onTap: () => context.go(EmberSettingsPane.provider.route),
          ),
          // Asking the same model again would be refused the same way.
          if (failure.kind == AiFailureKind.refused)
            SummaryLink(
              label: l.aiChooseOtherModel,
              icon: MTIcons.swap,
              onTap: () async {
                if (await chooseOtherModel(context, ref, AiTask.summary)) {
                  retry();
                }
              },
            ),
          SummaryLink(label: l.retry, icon: MTIcons.refresh, onTap: retry),
          SummaryLink(
            label: l.aiCopyErrorDetails,
            icon: MTIcons.copy,
            dim: true,
            onTap: () {
              unawaited(
                Clipboard.setData(ClipboardData(text: failure.details)),
              );
              showMTSnack(context, l.aiErrorDetailsCopied);
            },
          ),
          // The answer itself, kept on this device when it could not be
          // read: "did not match" cannot be looked into without it.
          if (failure.keptReply case final id?)
            SummaryLink(
              label: l.aiCopyAnswer,
              icon: MTIcons.copy,
              dim: true,
              onTap: () => unawaited(_copyAnswer(context, ref, id)),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Artifact artifact,
    ClipCard card,
  ) async {
    final l = context.mtl;
    final field = TextEditingController(text: card.summary);
    final next = await showMTDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.aiSummaryEditTitle),
        content: SizedBox(
          width: MTSpace.xxl * 14,
          child: TextField(
            controller: field,
            autofocus: true,
            minLines: 4,
            maxLines: 10,
            maxLength: 2000,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(field.text),
            child: Text(l.aiSave),
          ),
        ],
      ),
    );
    field.dispose();
    final summary = next?.trim();
    if (summary == null || summary.isEmpty || summary == card.summary) return;
    await saveEditedCard(ref, artifact, card.copyWith(summary: summary));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String url) async {
    final l = context.mtl;
    final yes = await showMTConfirm(
      context,
      title: l.aiSummaryDeleteTitle,
      message: l.aiSummaryDeleteMessage,
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (yes) await removeCard(ref, url);
  }
}

/// What the model is told about the clip besides its text. The library's
/// entry adds the folder and tags, which only decide whether it may be
/// sent at all.
CardClip cardClipOf(PlaylistItem item, LibraryItem? entry) => CardClip(
  canonicalUrl: item.canonicalUrl,
  title: entry?.title ?? item.title,
  channel: entry?.uploader ?? item.uploader,
  duration: entry?.duration ?? item.duration ?? Duration.zero,
  folder: entry?.topFolder,
  tags: entry?.tags ?? const [],
);

/// Opens [item]'s summary in the side panel, which follows the playing
/// clip: one not playing starts, as a transcript opened from a notice does.
Future<void> showSummary(WidgetRef ref, PlaylistItem item) async {
  ref.read(panelTabRequestProvider.notifier).state = PanelTabRequest(
    PanelTab.summary,
  );
  final player = ref.read(playerProvider);
  if (player.state.current?.canonicalUrl == item.canonicalUrl) return;
  await player.playItems([item]);
}

Future<void> _copyAnswer(BuildContext context, WidgetRef ref, String id) async {
  final text = await ref.read(aiBadRepliesProvider)?.read(id);
  if (text == null) return;
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMTSnack(context, context.mtl.aiAnswerCopied);
}
