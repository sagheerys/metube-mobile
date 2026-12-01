import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import '../screen/screen_data.dart' show summaryScreenForProvider;
import '../settings/settings_sections.dart';
import 'ai_failure_text.dart';
import 'other_model.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'summary_card.dart';
import 'summary_dialogs.dart';
import 'summary_states.dart';

/// What the model is told about a clip besides its text.
typedef SummaryClip = ({
  String canonicalUrl,
  String title,
  String? uploader,
  Duration? duration,
});

/// A clip's summary beside its transcript: its card when there is one,
/// otherwise what is missing and the way to it. A card being made goes on
/// when the sheet closes; it is held by the clip.
class SummaryPane extends ConsumerWidget {
  const SummaryPane({
    super.key,
    required this.clip,
    required this.onMoment,
    this.onTranscript,
    this.controller,
    this.inSheet = false,
  });

  final SummaryClip clip;
  final void Function(Duration at) onMoment;

  /// Shows the transcript beside it; null where there is none to show.
  final VoidCallback? onTranscript;
  final ScrollController? controller;

  /// In a bottom sheet, which closes before Settings opens.
  final bool inSheet;

  String get _url => clip.canonicalUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final saved = ref.watch(clipCardProvider(_url));
    final job = ref.watch(cardJobsProvider)[_url];
    final transcript = ref.watch(cardTextProvider(_url));
    final jobs = ref.read(cardJobsProvider.notifier);

    Future<void> make({bool overEdit = false}) async {
      final t = ref.read(cardTextProvider(_url));
      if (t == null || t.isEmpty) return;
      if (overEdit && !await confirmReplaceEdited(context)) return;
      final items = await ref.read(libraryItemsProvider.future);
      final entry = items.where((i) => i.canonicalUrl == _url).firstOrNull;
      await jobs.start(
        CardClip(
          canonicalUrl: _url,
          title: entry?.title ?? clip.title,
          channel: entry?.uploader ?? clip.uploader,
          duration: entry?.duration ?? clip.duration ?? Duration.zero,
          folder: entry?.topFolder,
          tags: entry?.tags ?? const [],
        ),
        t,
        replaceEdited: overEdit,
      );
    }

    if (job != null) {
      final failure = job.failure;
      if (failure == null) {
        return _scroll(
          SummaryFrame(
            title: l.aiSummaryBusy,
            message: job.steps > 1 ? l.aiSummaryPart(job.step, job.steps) : '',
            busy: true,
            progress: job.steps > 1 ? (job.step - 1) / job.steps : null,
            actions: [
              SummaryLink(
                label: l.cancel,
                dim: true,
                onTap: () => jobs.cancel(_url),
              ),
            ],
          ),
        );
      }
      return _failed(context, ref, failure, () {
        jobs.dismiss(_url);
        unawaited(make());
      });
    }
    if (saved is AsyncLoading) return const Center(child: MTSpinner());
    final artifact = saved.valueOrNull;
    if (artifact != null) {
      if (ClipCard.fromJson(artifact.data) case final card?) {
        return SummaryCard(
          key: ValueKey(_url),
          title: clip.title,
          artifact: artifact,
          card: card,
          onMoment: onMoment,
          controller: controller,
          stale: cardIsStale(
            artifact,
            card,
            transcript,
            screen: ref.watch(summaryScreenForProvider(_url)).valueOrNull,
          ),
          onRegenerate: () => unawaited(make(overEdit: artifact.edited)),
          onEdit: () => unawaited(editSummary(context, ref, artifact, card)),
          onDelete: () => unawaited(deleteSummary(context, ref, _url)),
        );
      }
    }
    return _scroll(_offer(context, ref, make));
  }

  Widget _scroll(Widget child) =>
      SingleChildScrollView(controller: controller, child: child);

  /// No card yet: what stands in the way, or the offer with its cost.
  Widget _offer(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() make,
  ) {
    final l = context.mtl;
    final text = ref.watch(cardTextProvider(_url));
    if (text == null || text.isEmpty) {
      return SummaryFrame(
        title: l.aiSummaryNone,
        message: l.aiSummaryNoTextHere,
        actions: [
          if (onTranscript case final open?)
            SummaryLink(label: l.transcript, onTap: open),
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
            onTap: () => _openProvider(context),
          ),
        ],
      );
    }
    final estimate = ref.watch(cardEstimateProvider(_url)).valueOrNull;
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
    return _scroll(
      SummaryFrame(
        icon: MTIcons.alert,
        warn: true,
        title: l.aiSummaryFailed,
        message: aiFailureTextFor(l, failure, local: local),
        actions: [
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
            label: l.aiSummaryProviderPage,
            icon: MTIcons.settings,
            onTap: () => _openProvider(context),
          ),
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

  /// The provider page, leaving the sheet first: it sits over the player
  /// in the root navigator, and would stay over Settings otherwise.
  void _openProvider(BuildContext context) {
    final router = GoRouter.of(context);
    if (inSheet) Navigator.of(context).pop();
    router.go(SettingsPane.provider.route);
  }
}

Future<void> _copyAnswer(BuildContext context, WidgetRef ref, String id) async {
  final text = await ref.read(aiBadRepliesProvider)?.read(id);
  if (text == null) return;
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMTSnack(context, context.mtl.aiAnswerCopied);
}
