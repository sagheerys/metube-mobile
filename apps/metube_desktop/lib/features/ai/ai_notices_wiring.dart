import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/ai_ends.dart';
import '../../data/ai/batch_jobs.dart';
import '../../data/ai/provider_data.dart';
import '../../data/notices.dart';
import '../../router.dart';
import '../../shell/right_panel.dart';
import '../speech/speech_open.dart';
import 'ai_failure_text.dart';
import 'batch/batch_dialog.dart';

/// A Windows notification when AI work ends while the window is away: a
/// long translation or summary, a batch whole, or the queue stopped for a
/// reason only the user can mend (credit, key, the monthly cap). The rule
/// of when is [aiNoticeWanted], as on the phone; transcription keeps its
/// own notifications.
class AiNoticesWiring extends ConsumerStatefulWidget {
  const AiNoticesWiring({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AiNoticesWiring> createState() => _AiNoticesWiringState();
}

class _AiNoticesWiringState extends ConsumerState<AiNoticesWiring> {
  /// The batches already whole, so each is announced once, and none that
  /// was whole when Ember opened.
  final _whole = <String>{};
  AiQueueStop? _stop;

  @override
  void initState() {
    super.initState();
    final now = ref.read(batchJobsProvider);
    _whole.addAll([
      for (final v in now.views)
        if (v.counts.finished) v.batch.id,
    ]);
    _stop = now.stop;
    ref
      ..listenManual(aiEndsProvider, (_, end) {
        if (end != null) unawaited(_onEnd(end));
      })
      ..listenManual(batchJobsProvider, (_, next) => _onBatches(next));
  }

  Future<void> _onEnd(AiEnd end) async {
    final l = context.mtl;
    final title = mtName(end.title);
    final failed = end.failure;
    final notice = switch (end.work) {
      AiWork.translate => EmberNotice(
        title: failed == null
            ? l.aiNoticeTranslated(title)
            : l.aiNoticeTranslateFailed(title),
        body: failed == null
            ? l.aiNoticeTranslatedBody(
                mtName(mtSpokenLanguageName(end.language ?? '')),
              )
            : aiFailureText(l, failed),
        onClick: () => unawaited(_openText(end.canonicalUrl)),
      ),
      AiWork.summary => EmberNotice(
        title: failed == null
            ? l.aiNoticeSummarised(title)
            : l.aiNoticeSummaryFailed(title),
        body: failed == null
            ? l.aiNoticeSummarisedBody
            : aiFailureText(l, failed),
        onClick: () => unawaited(_openSummary(end.canonicalUrl)),
      ),
    };
    await _show(notice, failed: failed != null, took: end.took);
  }

  void _onBatches(BatchesState state) {
    final l = context.mtl;
    _whole.retainAll({for (final v in state.views) v.batch.id});
    for (final v in state.views) {
      if (!v.counts.finished || !_whole.add(v.batch.id)) continue;
      final c = v.counts;
      unawaited(
        _show(
          EmberNotice(
            title: l.aiNoticeBatchDone(_where(l, v.batch)),
            body: [
              l.batchDone(c.done, c.total),
              if (c.notDone > 0) l.batchDoneMissed(c.notDone),
            ].join(' '),
            onClick: () => unawaited(_go(EmberRoutes.library)),
          ),
          failed: false,
          took: DateTime.now().difference(v.batch.createdAt),
        ),
      );
    }
    final stop = state.stop;
    if (stop != null && _stop == null && _needsTheUser(stop)) {
      final running = state.views.where((v) => !v.counts.finished);
      final local =
          ref.read(aiProviderStateProvider).valueOrNull?.settings?.local ??
          false;
      unawaited(
        _show(
          EmberNotice(
            title: l.aiNoticeBatchStopped(
              running.isEmpty
                  ? l.batchWhereLibrary
                  : _where(l, running.first.batch),
            ),
            body: l.batchLineStopped(
              aiFailureTextFor(
                l,
                AiFailure(stop.kind, blockedBy: stop.blockedBy),
                local: local,
              ),
            ),
            onClick: () => unawaited(_go(EmberSettingsPane.provider.route)),
          ),
          failed: true,
          took: Duration.zero,
        ),
      );
    }
    _stop = stop;
  }

  /// A stop the user must mend: one they made (a privacy switch) is
  /// theirs, and a passing one (a busy provider) ends by itself.
  static bool _needsTheUser(AiQueueStop stop) =>
      stop.blockedBy == AiBlockedBy.monthlyCap ||
      const {
        AiFailureKind.outOfCredit,
        AiFailureKind.keyRejected,
        AiFailureKind.dailyQuota,
      }.contains(stop.kind);

  String _where(MTLocalizations l, AiBatch b) =>
      batchWhereName(l, (scope: b.scope, label: b.label));

  Future<void> _show(
    EmberNotice notice, {
    required bool failed,
    required Duration took,
  }) async {
    final on = await ref.read(aiProviderStoreProvider).noticesOn();
    final looking = await ref.read(windowInFrontProvider)();
    if (!aiNoticeWanted(
      on: on,
      looking: looking,
      automatic: false,
      failed: failed,
      took: took,
    )) {
      return;
    }
    await ref.read(noticePortProvider).show(notice);
  }

  Future<void> _openText(String canonicalUrl) async {
    await ref.read(bringWindowBackProvider)();
    if (!mounted) return;
    await playWithTranscript(ref, GoRouter.of(context), canonicalUrl);
  }

  Future<void> _openSummary(String canonicalUrl) async {
    await _go(EmberRoutes.item(canonicalUrl));
    ref.read(panelTabRequestProvider.notifier).state = PanelTabRequest(
      PanelTab.summary,
    );
  }

  Future<void> _go(String route) async {
    await ref.read(bringWindowBackProvider)();
    if (mounted) GoRouter.of(context).go(route);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
