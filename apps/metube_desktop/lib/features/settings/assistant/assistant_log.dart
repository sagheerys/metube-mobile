import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../data/link/link_assistants.dart';
import '../../../data/link/link_snapshot.dart';
import '../../stats/stats_page.dart' show westernDigits;
import 'assistant_pane.dart';

/// "What the assistant read": when it last connected, how many clips it
/// read today, and one line per call. Only what was read and when; the
/// companion never logs a search phrase or a line of a transcript.
class AssistantLog extends ConsumerStatefulWidget {
  const AssistantLog({super.key});

  /// The lines shown before "Full log".
  static const shortLength = 5;

  @override
  ConsumerState<AssistantLog> createState() => _AssistantLogState();
}

class _AssistantLogState extends ConsumerState<AssistantLog> {
  bool _full = false;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final entries = ref.watch(linkLogProvider).valueOrNull ?? const [];
    final titles = <String, String>{
      for (final e
          in ref.watch(linkEntriesProvider).valueOrNull ??
              const <LibraryEntry>[])
        clipIdFor(e.canonicalUrl): e.title,
    };
    final calls = entries.where((e) => !e.isStart).toList();
    final shown = _full ? calls : calls.take(AssistantLog.shortLength);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinkHeading(
          l.desktopAssistantRead,
          searchId: 'link.read',
          trailing: calls.length > AssistantLog.shortLength
              ? MTLinkButton(
                  label: l.desktopAssistantFullLog,
                  icon: MTIcons.list,
                  onPressed: () => setState(() => _full = !_full),
                )
              : null,
        ),
        const SizedBox(height: MTSpace.xs),
        Text(
          entries.isEmpty
              ? l.desktopAssistantNever
              : mtMetaLine([
                  l.desktopAssistantLastContact(
                    _when(context, entries.first.at),
                  ),
                  l.desktopAssistantReadToday(_clipsToday(entries)),
                ]),
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
        const SizedBox(height: MTSpace.xs),
        for (final e in shown) _LogLine(entry: e, titles: titles),
        const SizedBox(height: MTSpace.sm),
        LinkRowLayout(
          action: entries.isEmpty
              ? null
              : MTLinkButton(
                  label: l.desktopAssistantClearLog,
                  icon: MTIcons.trash,
                  danger: true,
                  onPressed: () => unawaited(clearLinkLogOf(ref)),
                ),
          children: [
            Expanded(
              child: Text(
                l.desktopAssistantLogNote,
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Clips the assistant read today: each clip once, however many times.
/// Playing a clip in the app for the user reads nothing of it.
int _clipsToday(List<LinkLogEntry> entries) {
  final now = DateTime.now();
  return {
    for (final e in entries)
      if (e.clip != null &&
          e.ok &&
          e.tool != 'metube_open_clip' &&
          e.tool != 'metube_prepare_clip' &&
          DateUtils.isSameDay(e.at.toLocal(), now))
        e.clip,
  }.length;
}

/// A time today as the clock reads it; an older one with its date.
String _when(BuildContext context, DateTime at) {
  final local = at.toLocal();
  final loc = MaterialLocalizations.of(context);
  final time = loc.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  return DateUtils.isSameDay(local, DateTime.now())
      ? time
      : '${westernDigits(loc.formatShortDate(local))} $time';
}

/// A log line's time; one from another day carries its date on the line
/// above, so last night's call is not read as tonight's.
String _lineTime(BuildContext context, DateTime at) {
  final local = at.toLocal();
  final loc = MaterialLocalizations.of(context);
  final time = loc.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  final now = DateTime.now();
  if (DateUtils.isSameDay(local, now)) return time;
  final day = local.year == now.year
      ? loc.formatShortMonthDay(local)
      : loc.formatShortDate(local);
  return '${westernDigits(day)}\n$time';
}

class _LogLine extends StatelessWidget {
  const _LogLine({required this.entry, required this.titles});

  final LinkLogEntry entry;
  final Map<String, String> titles;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final clip = entry.clip;
    // Only a call the companion marked refused was outside the choice (or
    // for a clip that does not exist: it answers both alike). Any other
    // error, such as a clip with no transcript, is a plain "no answer".
    final outside = clip != null && entry.refused;
    final what = outside
        ? l.desktopAssistantOutside
        : switch (entry.tool) {
            'metube_library_overview' => l.desktopAssistantToolOverview,
            'metube_find_clips' => l.desktopAssistantToolFind,
            'metube_selected_clips' => l.desktopAssistantToolSelected,
            'metube_search_spoken' => l.desktopAssistantToolSpoken,
            'metube_get_card' => l.desktopAssistantToolCard,
            'metube_get_chapters' => l.desktopAssistantToolChapters,
            'metube_get_transcript' => l.desktopAssistantToolTranscript,
            'metube_open_clip' => l.desktopAssistantToolOpen,
            'metube_show_clips' => l.desktopAssistantToolShow,
            // A clip only on the server is copied here first: the call that
            // asked for the copy, and the ones checking on it, say so.
            'metube_get_local_file'
                when entry.state == 'asked' || entry.state == 'fetched' =>
              l.desktopAssistantToolLocalFetch,
            'metube_get_local_file' when entry.state == 'fetching' =>
              l.desktopAssistantToolLocalFetchCheck,
            'metube_get_local_file' => l.desktopAssistantToolLocalFile,
            // Waiting on a clip, an assistant asks again and again; each of
            // those read as a new request.
            'metube_prepare_clip'
                when entry.state == 'preparing' || entry.state == 'ready' =>
              l.desktopAssistantToolPrepareCheck,
            'metube_prepare_clip' => l.desktopAssistantToolPrepare,
            'metube_get_style_card' => l.desktopAssistantToolStyleCard,
            'metube_study_styles' => l.desktopAssistantToolReferences,
            'metube_get_frames' => l.desktopAssistantToolFrames,
            'metube_tag_clips' => l.desktopAssistantToolTag,
            'metube_make_playlist' => l.desktopAssistantToolPlaylist,
            'metube_save_summary' => l.desktopAssistantToolSummary,
            _ => l.desktopAssistantToolOther,
          };
    final detail = outside
        ? l.desktopAssistantGivenNothing
        : !entry.ok
        ? l.desktopAssistantNoAnswer
        : clip != null && entry.tool == 'metube_get_frames'
        ? mtMetaLine([
            if (entry.results case final n?)
              l.desktopAssistantPreparedFrameCount(n),
            ?titles[clip],
          ])
        : clip != null
        ? titles[clip] ?? ''
        : switch (entry.tool) {
            'metube_search_spoken' when entry.results != null =>
              l.desktopAssistantPlaces(entry.results!),
            'metube_find_clips' ||
            'metube_selected_clips' ||
            'metube_show_clips' ||
            'metube_tag_clips' ||
            'metube_make_playlist' ||
            'metube_study_styles' when entry.results != null =>
              l.transcriptsClips(entry.results!),
            _ => '',
          };
    final warn = outside || !entry.ok;
    final ambient = Directionality.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              child: Text(
                _lineTime(context, entry.at),
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ),
            Expanded(
              child: Text(
                what,
                style: text.bodySmall?.copyWith(
                  color: warn ? p.accentInk : p.ink,
                ),
              ),
            ),
            const SizedBox(width: MTSpace.sm),
            Flexible(
              // A clip title reads in its own direction, still at the end
              // of the line in the interface's.
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: mtTextDirectionOf(detail, ambient),
                textAlign: ambient == TextDirection.rtl
                    ? TextAlign.left
                    : TextAlign.right,
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
