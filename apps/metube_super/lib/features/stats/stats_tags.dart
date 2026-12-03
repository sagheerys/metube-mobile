import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import '../tags/auto_tags_section.dart' show AutoTagChip;
import 'stats_data.dart';
import 'stats_parts.dart';

/// **Top tags**: the tags with most clips, the user's and the AI's, each
/// opening the library filtered to it. The AI's keep their dashed edge,
/// as they wear it on a clip, so they are never taken for the user's.
class StatsTopTags extends StatelessWidget {
  const StatsTopTags({super.key, required this.tags, required this.onOpen});

  final List<StatsTag> tags;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    const pill = StadiumBorder();
    return StatsCard(
      title: context.mtl.statsTopTags,
      child: Wrap(
        spacing: MTSpace.sm,
        runSpacing: MTSpace.sm,
        children: [
          for (final t in tags)
            InkWell(
              customBorder: pill,
              onTap: () => onOpen(t.name),
              child: t.auto
                  ? AutoTagChip(t.name, count: t.count)
                  : DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: p.line2,
                            width: MTThemeX.of(context).hairline,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: MTSpace.md,
                          vertical: MTSpace.xs,
                        ),
                        child: Text.rich(
                          TextSpan(
                            text: '# ${t.name}',
                            children: [
                              TextSpan(
                                text: '  ${t.count}',
                                style: TextStyle(color: p.ink3),
                              ),
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                          style: text.labelMedium!.copyWith(color: p.ink),
                        ),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
