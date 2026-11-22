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
import '../../data/transcripts_data.dart';
import '../../features/ai/ai_failure_text.dart';
import '../../router.dart';
import '../right_panel.dart';
import 'summary_card.dart';
import 'summary_states.dart';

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
    final jobs = ref.read(cardJobsProvider.notifier);

    Future<void> make({bool overEdit = false}) async {
      final t = ref.read(transcriptForProvider(key)).valueOrNull;
      if (t == null || t.isEmpty) return;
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
      await jobs.start(cardClipOf(item, entry), t, replaceEdited: overEdit);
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
        return SummaryCard(
          key: ValueKey(url),
          artifact: artifact,
          card: card,
          player: player,
          stale: transcript != null && cardIsStale(artifact, transcript),
          onRegenerate: () => unawaited(make(overEdit: artifact.edited)),
          onEdit: () => unawaited(_edit(context, ref, artifact, card)),
          onDelete: () => unawaited(_delete(context, ref, url)),
        );
      }
    }
    return SingleChildScrollView(child: _offer(context, ref, key, make));
  }

  /// No card yet: what stands in the way, or the offer with its cost.
  Widget _offer(
    BuildContext context,
    WidgetRef ref,
    TranscriptKey key,
    Future<void> Function() make,
  ) {
    final l = context.mtl;
    final transcript = ref.watch(transcriptForProvider(key));
    if (transcript is AsyncLoading) return const Center(child: MTSpinner());
    final text = transcript.valueOrNull;
    if (text == null || text.isEmpty) {
      return SummaryFrame(
        title: l.desktopNoTranscriptTitle,
        message: l.aiSummaryNoText,
        actions: [
          SummaryLink(label: l.aiSummaryNoTextAction, onTap: onTranscript),
        ],
      );
    }
    final provider = ref.watch(cardProviderProvider);
    if (provider == null) {
      final off = ref.watch(aiOffProvider);
      return SummaryFrame(
        title: l.aiSummaryNone,
        message: off ? l.aiSummaryAiOff : l.aiSummaryNoProvider,
        actions: [
          SummaryLink(
            label: l.settings,
            icon: MTIcons.settings,
            onTap: () => context.go(EmberSettingsPane.provider.route),
          ),
        ],
      );
    }
    final estimate = ref.watch(cardEstimateProvider(key)).valueOrNull;
    final p = MTThemeX.of(context).palette;
    return SummaryFrame(
      title: l.aiSummaryNoneYet,
      message: estimate == null ? '' : costLine(l, estimate.tokens),
      note: mtName(provider.model),
      actions: [
        FilledButton.icon(
          icon: MTIcon(MTIcons.summary, size: MTSpace.lg, color: p.onAccent),
          label: Text(l.aiSummarize),
          onPressed: () => unawaited(make()),
        ),
      ],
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

/// The line before a card is asked for, in thousands: "about 9 thousand
/// tokens" is what a reader weighs, not "9,412".
String costLine(MTLocalizations l, int tokens) => tokens < 1000
    ? l.aiSummaryCostUnder
    : l.aiSummaryCost((tokens / 1000).round());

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
