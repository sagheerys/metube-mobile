import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'assistant_shared_card.dart';

/// One style-references request: its heading (the tag, or a list), how
/// many of its clips are studied, the shared card once two are, and its
/// clips under it, each in the row a prepared clip has.
class ReferencesGroup extends StatelessWidget {
  const ReferencesGroup({
    super.key,
    required this.references,
    required this.jobs,
    required this.items,
    required this.files,
    required this.row,
  });

  final StyleReferences references;
  final Map<String, PrepareStatus> jobs;
  final Map<String, LibraryItem> items;
  final PrepareFiles? files;
  final Widget Function(PrepareStatus job) row;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    // Only clips in the user's library, numbered as the shared card is.
    final shown = StyleReferences(
      tag: references.tag,
      clips: [
        for (final c in references.clips)
          if (items.containsKey(c)) c,
      ],
      askedAt: references.askedAt,
    );
    final studied = shown.clips.where((c) {
      final j = jobs[c];
      return j != null &&
          j.state == PrepareState.ready &&
          j.style == PreparePart.done;
    }).length;
    final files = this.files;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shown.tag != null
                          ? l.desktopAssistantReferencesTag(shown.tag!)
                          : l.desktopAssistantReferencesList,
                      style: text.bodyMedium?.copyWith(
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l.desktopAssistantReferencesReady(
                        studied,
                        shown.clips.length,
                      ),
                      style: text.labelSmall?.copyWith(color: p.ink3),
                    ),
                  ],
                ),
              ),
              if (files != null && studied >= ReferenceLimits.least)
                MTLinkButton(
                  label: l.desktopAssistantReferencesView,
                  onPressed: () => showSharedCardDialog(context, files, shown, [
                    for (final c in shown.clips) items[c]?.title ?? '',
                  ]),
                ),
            ],
          ),
          for (final c in shown.clips)
            row(
              jobs[c] ??
                  // Asked for, and not taken up by the worker yet.
                  PrepareStatus(
                    clip: c,
                    state: PrepareState.waiting,
                    askedAt: shown.askedAt,
                  ),
            ),
          const SizedBox(height: MTSpace.xs),
        ],
      ),
    );
  }
}
