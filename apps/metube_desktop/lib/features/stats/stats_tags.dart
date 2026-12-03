import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../router.dart';
import '../clip/auto_tags_section.dart' show AutoTagEdge;
import '../library/library_state.dart';
import 'stats_ai_data.dart';
import 'stats_parts.dart';

/// **"Top tags"**: the tags on most clips, each opening the library
/// through that tag alone. A tag only the AI gave has the dashed edge it
/// has everywhere else. Nothing when no clip has a tag.
class StatsTopTags extends ConsumerWidget {
  const StatsTopTags({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(statsTagsProvider);
    if (tags.isEmpty) return const SizedBox.shrink();
    return StatsSection(
      title: context.mtl.desktopStatsTopTags,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
        child: Wrap(
          spacing: MTSpace.xs,
          runSpacing: MTSpace.xs,
          children: [
            for (final tag in tags)
              StatsTagChip(
                tag: tag,
                onTap: () {
                  ref.read(libraryViewProvider.notifier).showTag(tag.name);
                  context.go(EmberRoutes.library);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// One tag with its count, a pill the user's tags draw solid and the AI's
/// dashed.
class StatsTagChip extends StatelessWidget {
  const StatsTagChip({super.key, required this.tag, required this.onTap});

  final StatsTag tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final hairline = MTThemeX.of(context).hairline;
    final label = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MTSpace.md,
        vertical: MTSpace.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              mtName(tag.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: p.ink),
            ),
          ),
          const SizedBox(width: MTSpace.xs),
          Text(
            '${tag.count}',
            style: text.labelSmall?.tabular.copyWith(color: p.ink3),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      label: '${tag.name}: ${tag.count}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: tag.auto
            ? CustomPaint(
                painter: AutoTagEdge(p.ink3, hairline * 1.4),
                child: label,
              )
            : DecoratedBox(
                decoration: ShapeDecoration(
                  shape: StadiumBorder(
                    side: BorderSide(color: p.line2, width: hairline),
                  ),
                ),
                child: label,
              ),
      ),
    );
  }
}
