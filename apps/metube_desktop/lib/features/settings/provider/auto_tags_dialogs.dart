import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/auto_tag_runner.dart';
import '../../../data/ai/auto_tags_data.dart';
import '../../../data/ai/provider_data.dart';
import '../../../shell/ember_dialog.dart';
import '../../../shell/shell_metrics.dart';
import '../../ai/ai_failure_text.dart';
import 'provider_usage.dart';

export 'auto_tags_off.dart';

/// Why a request for tags failed, in the user's words.
String failureText(MTLocalizations l, Object error, {bool local = false}) =>
    error is AiFailure
    ? aiFailureTextFor(l, error, local: local)
    : l.errorGeneric('$error');

/// What the user chose in the turn-on dialog.
enum AutoTagsStart { cancel, tryFive, library }

/// "Turn on automatic tags": what is sent, where, what it costs for this
/// library, what is not sent, what happens after, and that the user's own
/// tags are not touched. Nothing is sent before an answer.
Future<AutoTagsStart> askTurnOn(BuildContext context) async =>
    await showEmberDialog<AutoTagsStart>(
      context: context,
      builder: (_) => const _TurnOnDialog(),
    ) ??
    AutoTagsStart.cancel;

class _TurnOnDialog extends ConsumerWidget {
  const _TurnOnDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final settings = ref.watch(aiProviderStateProvider).valueOrNull?.settings;
    final model = ref.watch(autoTagModelProvider);
    final ask = ref.watch(_estimateProvider);
    final perDay = ref.watch(_perDayProvider).valueOrNull;
    final t = settings?.template;
    final where = t == null || t.custom ? settings?.endpoint.host : t.name;
    return AlertDialog(
      title: Text(l.autoTagsActTitle),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Fact(l.autoTagsActSent, l.autoTagsActSentValue),
            _Fact(l.autoTagsActTo, mtMetaLine([?where, ?model])),
            _Fact(l.autoTagsActCost, switch (ask) {
              AsyncData(value: final e?) => l.autoTagsActCostValue(
                l.autoTagsClips(e.estimate.clips),
                l.autoTagsRequests(e.estimate.requests),
                groupedTokens(e.estimate.tokens),
              ),
              AsyncError(:final error) => failureText(l, error),
              AsyncData(value: null) => l.autoTagsNoModel,
              _ => l.autoTagsCounting,
            }),
            if (ask.valueOrNull case final e? when e.private > 0)
              _Fact(l.autoTagsActNotSent, l.autoTagsActNotSentValue(e.private)),
            _Fact(
              l.autoTagsActAfter,
              perDay == null
                  ? l.autoTagsActAfterHome
                  : l.autoTagsActAfterValue(perDay),
            ),
            _Fact(l.autoTagsActYours, l.autoTagsActYoursValue),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(AutoTagsStart.cancel),
          child: Text(l.cancel),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(AutoTagsStart.tryFive),
          child: Text(l.autoTagsTryFive),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(AutoTagsStart.library),
          child: Text(l.autoTagsTagLibrary),
        ),
      ],
    );
  }
}

final _estimateProvider = FutureProvider.autoDispose(
  (ref) => ref.read(autoTagWorkProvider.notifier).estimate(),
);

final _perDayProvider = FutureProvider.autoDispose(
  (ref) => ref.read(aiProviderStoreProvider).autoPerDay(),
);

/// One line of a dialog's facts: what, then its answer.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MTSpace.xxl * 2,
            child: Text(
              label,
              style: text.labelMedium?.copyWith(color: p.ink2),
            ),
          ),
          const SizedBox(width: MTSpace.sm),
          Expanded(child: Text(value, style: text.bodySmall)),
        ],
      ),
    );
  }
}

/// One of the five: its title on a line of its own and its tags under it.
/// A title in the narrow label column of [_Fact] broke mid-word, and a
/// handle such as "Video by a_long_user_handle1" took four lines.
class _Tried extends StatelessWidget {
  const _Tried(this.title, this.tags);

  final String title;
  final String tags;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall,
          ),
          Text(tags, style: text.labelMedium?.copyWith(color: p.ink2)),
        ],
      ),
    );
  }
}

/// What the user chose after trying on five.
enum AutoTagsAfterFive { cancel, otherModel, rest }

/// "Try on five": five clips tagged now, each with what it was given, and
/// what that really cost, before the whole library is paid for.
Future<AutoTagsAfterFive> showTryFive(BuildContext context) async =>
    await showEmberDialog<AutoTagsAfterFive>(
      context: context,
      builder: (_) => const _TryFiveDialog(),
    ) ??
    AutoTagsAfterFive.cancel;

final _fiveProvider = FutureProvider.autoDispose(
  (ref) => ref.read(autoTagWorkProvider.notifier).tryFive(),
);

class _TryFiveDialog extends ConsumerWidget {
  const _TryFiveDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final five = ref.watch(_fiveProvider);
    final view = ref.watch(autoTagStoreViewProvider).valueOrNull;
    final local =
        ref.watch(aiProviderStateProvider).valueOrNull?.settings?.local ??
        false;
    String names(List<AutoTag> tags) => [
      for (final t in tags)
        if (view?.words[t.id] case final w?) autoTagLabel(l, w),
    ].join(l.listSeparator);
    return AlertDialog(
      title: Text(l.autoTagsTryFive),
      content: SizedBox(
        width: EmberShellSize.smallDialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.autoTagsTryFiveLead, style: text.bodySmall),
            const SizedBox(height: MTSpace.sm),
            switch (five) {
              AsyncData(value: final r?) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (item, tags) in r.clips)
                    _Tried(
                      item.title,
                      tags.isEmpty ? l.autoTagsTryFiveNone : names(tags),
                    ),
                  const SizedBox(height: MTSpace.sm),
                  Text(
                    l.autoTagsTryFiveCost(
                      groupedTokens(r.spent),
                      groupedTokens(r.rest.tokens),
                    ),
                    style: text.bodySmall?.copyWith(color: p.ink2),
                  ),
                ],
              ),
              AsyncError(:final error) => Text(
                failureText(l, error, local: local),
                style: text.bodySmall?.copyWith(color: p.err),
              ),
              AsyncData(value: null) => Text(
                l.autoTagsNoModel,
                style: text.bodySmall?.copyWith(color: p.err),
              ),
              _ => Row(
                children: [
                  const MTSpinner(size: 18),
                  const SizedBox(width: MTSpace.sm),
                  Text(l.autoTagsTrying, style: text.bodySmall),
                ],
              ),
            },
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(AutoTagsAfterFive.cancel),
          child: Text(l.cancel),
        ),
        OutlinedButton(
          onPressed: () =>
              Navigator.of(context).pop(AutoTagsAfterFive.otherModel),
          child: Text(l.autoTagsOtherModel),
        ),
        FilledButton(
          onPressed: five.hasValue
              ? () => Navigator.of(context).pop(AutoTagsAfterFive.rest)
              : null,
          child: Text(l.autoTagsTagRest),
        ),
      ],
    );
  }
}

/// The AI's tags as kept, shown or not: "try on five" shows its tags
/// before the feature is on.
final autoTagStoreViewProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(autoTagStoreProvider).read(),
);
