import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show ScreenFindings;
import 'package:mt_media/mt_media.dart' show mtFormatDuration;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../ai/ai_failure_text.dart';
import 'screen_data.dart';
import 'screen_findings_view.dart';
import 'screen_entry.dart' show readScreenOf;
import 'screen_send_flow.dart' show startScreenFor;

/// What a clip's screen holds, read on this phone: its reading under way,
/// why it failed, or what it found, the links, commands, prompts and skills
/// first and every line it read after, each from its second. A tap on a
/// line plays the clip from there.
class ScreenView extends ConsumerWidget {
  const ScreenView({
    super.key,
    required this.url,
    required this.onMoment,
    this.scroll,
  });

  final String url;
  final ValueChanged<Duration> onMoment;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final job = ref.watch(screenJobsProvider)[url];
    if (job != null) return _Job(url: url, job: job);
    final read = ref.watch(screenTextForProvider(url)).valueOrNull;
    if (read == null) return const Center(child: MTSpinner());
    if (read.isEmpty) {
      return ListView(
        controller: scroll,
        children: [
          MTEmptyState(
            title: l.desktopScreenNoneTitle,
            message: l.screenNoneLatin,
          ),
          _Source(url: url, read: read),
        ],
      );
    }
    final found = ScreenFindings.of(read);
    return ListView(
      controller: scroll,
      children: [
        if (!found.isEmpty) ...[
          ScreenHeading(l.screenFound, icon: MTIcons.screenText),
          ScreenFindingGroup(l.screenLinks, found.links, link: true),
          ScreenFindingGroup(l.screenRepos, found.repos),
          ScreenFindingGroup(l.screenCommands, found.commands),
          if (found.prompts.isNotEmpty)
            ScreenHeading(
              mtMetaLine([
                l.screenPrompts,
                mtWesternDigits('${found.prompts.length}'),
              ]),
            ),
          for (final p in found.prompts) ScreenPrompt(prompt: p),
          ScreenFindingGroup(l.screenSkills, found.skills, code: false),
          const SizedBox(height: MTSpace.md),
          const Divider(height: 1),
          ScreenHeading(l.screenAll),
        ],
        for (final line in read.lines)
          _Line(line: line, onTap: () => onMoment(line.at)),
        _Source(url: url, read: read),
      ],
    );
  }
}

/// A reading under way, with its share and a stop, or one that failed,
/// with why and a way to try again.
class _Job extends ConsumerWidget {
  const _Job({required this.url, required this.job});

  final String url;
  final ScreenJob job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final jobs = ref.read(screenJobsProvider.notifier);
    if (job.sendFailure case final f?) {
      return MTEmptyState(
        title: l.desktopScreenFailedTitle,
        message: aiFailureText(l, f),
        actionLabel: l.retry,
        onAction: () => unawaited(startScreenFor(_lasting(context), url)),
      );
    }
    if (job.failure case final why?) {
      return MTEmptyState(
        title: l.desktopScreenFailedTitle,
        message: screenFailureText(l, why),
        actionLabel: l.retry,
        onAction: () => unawaited(readScreenOf(ref, url)),
      );
    }
    final label = job.sending
        ? l.screenSending
        : job.preparing
        ? l.screenPreparing
        : l.desktopScreenBusyPercent(job.percent);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MTIcon(MTIcons.screenText, size: 40, color: p.ink3),
          const SizedBox(height: MTSpace.sm),
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: MTSpace.sm),
          SizedBox(
            width: 220,
            child: LinearProgressIndicator(
              value: job.preparing || job.sending ? null : job.percent / 100,
              color: p.accent,
              backgroundColor: p.line,
            ),
          ),
          // With Gemini, the request is out: there is no stop to offer.
          if (!job.sending)
            TextButton(
              onPressed: () => unawaited(jobs.cancel(url)),
              child: Text(l.cancel),
            ),
        ],
      ),
    );
  }
}

/// A context that outlives this tab's contents: once reading starts the
/// button pressed gives way to the progress, and what is asked of the user
/// after (where to read, the pictures to send) must still have a place.
BuildContext _lasting(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).context;

String screenFailureText(MTLocalizations l, ScreenFailure why) => switch (why) {
  ScreenFailure.noSource => l.screenFailedNoSource,
  ScreenFailure.frames => l.desktopScreenFailedFrames,
  ScreenFailure.reader => l.screenFailedReader,
  ScreenFailure.missing => l.screenFailedMissing,
};

class _Line extends StatelessWidget {
  const _Line({required this.line, required this.onTap});

  final ScreenLine line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(MTRadius.chip),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 44,
              child: Text(
                mtFormatDuration(line.at),
                textDirection: TextDirection.ltr,
                style: text.labelSmall?.copyWith(color: p.ink3),
              ),
            ),
            // The second is written left to right, so in Arabic it sits
            // against the line: the room between is its own.
            const SizedBox(width: MTSpace.sm),
            Expanded(
              child: Text(
                line.text,
                textDirection: mtTextDirectionOf(
                  line.text,
                  Directionality.of(context),
                ),
                style: text.bodyMedium?.copyWith(color: p.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where and when the screen was read, that it is what was written, and
/// a way to read it again when the reading came out poor.
class _Source extends ConsumerWidget {
  const _Source({required this.url, required this.read});

  final String url;
  final ScreenText read;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final day = mtWesternDigits(
      MaterialLocalizations.of(context)
          .formatShortMonthDay(read.readAt.toLocal()),
    );
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${read.by == null ? l.screenSourcePhone(day) : l.screenSourceBy(read.by!, day)}\n${l.screenNotSaid}',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: p.ink3),
          ),
          TextButton.icon(
            onPressed: () => unawaited(startScreenFor(_lasting(context), url)),
            icon: const MTIcon(MTIcons.refresh, size: 18),
            label: Text(l.screenReadAgain),
          ),
        ],
      ),
    );
  }
}
