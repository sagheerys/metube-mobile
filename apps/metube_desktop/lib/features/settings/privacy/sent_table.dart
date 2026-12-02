import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/ai/provider_data.dart';
import '../../../data/library_data.dart';
import '../provider/provider_usage.dart';

/// What a send became, in the user's words. A failure after sending is
/// said as such: it left the device, and may have been charged.
String sentOutcome(MTLocalizations l, String outcome) => switch (outcome) {
  'ok' => l.aiSentDone,
  'cancelled' => l.aiSentCancelled,
  _ => l.aiSentFailed,
};

String sentJob(MTLocalizations l, String task) =>
    switch (AiTask.values.asNameMap()[task]) {
      final t? => taskName(l, t),
      null when task == 'test' => l.aiSentConnectionTest,
      null => task,
    };

/// **The sent log as a table**: time, job, clip, tokens, outcome, and with
/// [withHost] where it went, so a send that stayed in the home is told
/// from one that went to the internet. Never what was in it.
class SentTable extends ConsumerWidget {
  const SentTable({super.key, this.limit, this.withHost = false});

  /// The newest this many; all when null.
  final int? limit;
  final bool withHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final all = ref.watch(aiSentProvider).valueOrNull ?? const <AiSent>[];
    if (all.isEmpty) {
      return Text(
        l.aiProviderSentEmpty,
        style: text.bodySmall?.copyWith(color: p.ink3),
      );
    }
    final items = ref.watch(libraryItemsProvider).valueOrNull;
    final titles = {
      for (final LibraryItem i in items ?? const []) i.canonicalUrl: i.title,
    };
    final rows = limit == null ? all : all.take(limit!).toList();
    final head = text.labelSmall?.copyWith(color: p.ink3);
    final cell = text.bodySmall?.copyWith(color: p.ink);
    return Table(
      columnWidths: {
        0: const IntrinsicColumnWidth(),
        1: const IntrinsicColumnWidth(),
        2: const FlexColumnWidth(),
        if (withHost) 3: const IntrinsicColumnWidth(),
        (withHost ? 4 : 3): const IntrinsicColumnWidth(),
        (withHost ? 5 : 4): const IntrinsicColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.line)),
          ),
          children: [
            for (final h in [
              l.aiSentTime,
              l.aiSentJob,
              l.aiSentClip,
              if (withHost) l.aiSentHost,
              l.aiSentTokens,
              l.aiSentOutcome,
            ])
              _Cell(Text(h, style: head)),
          ],
        ),
        for (final s in rows)
          TableRow(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line)),
            ),
            children: [
              _Cell(Text(_when(context, s.at), style: cell)),
              _Cell(Text(sentJob(l, s.task), style: cell)),
              _Cell(_clip(context, s, titles, cell)),
              if (withHost) _Cell(Text(s.host, style: head)),
              _Cell(Text(groupedTokens(s.input + s.output), style: cell)),
              _Cell(
                Text(
                  sentOutcome(l, s.outcome),
                  style: cell?.copyWith(
                    color: s.outcome == 'ok' ? p.ink2 : p.err,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _clip(
    BuildContext context,
    AiSent s,
    Map<String, String> titles,
    TextStyle? style,
  ) {
    final title = titles[s.clip] ?? s.clip ?? '—';
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textDirection: mtTextDirectionOf(title, Directionality.of(context)),
      style: style,
    );
  }

  /// The time alone today, the day before it otherwise.
  static String _when(BuildContext context, DateTime at) {
    final m = MaterialLocalizations.of(context);
    final local = at.toLocal();
    final now = DateTime.now();
    final time = m.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    final today =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    return today
        ? time
        : '${mtWesternDigits(m.formatShortMonthDay(local))} $time';
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(
      end: MTSpace.md,
      top: MTSpace.xs,
      bottom: MTSpace.xs,
    ),
    child: child,
  );
}
