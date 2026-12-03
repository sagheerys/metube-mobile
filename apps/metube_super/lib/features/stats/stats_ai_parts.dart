import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../settings/settings_sections.dart';
import 'stats_data.dart';
import 'stats_parts.dart';

/// **AI in your library**: how many clips have a summary, a translation,
/// the AI's tags and their screen read, each with its share of the whole.
/// It counts what was made and starts nothing.
class StatsAiCard extends StatelessWidget {
  const StatsAiCard({super.key, required this.stats});

  final LibraryAiStats stats;

  /// How many languages a translation line names before it stops.
  static const _languages = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final s = stats;
    final rows = [
      (
        title: l.aiTaskSummary,
        line: l.statsOfClips(s.clips, s.summarised),
        share: s.summarised,
      ),
      (
        title: l.aiTaskTranslation,
        line: mtMetaLine([
          l.transcriptsClips(s.translated),
          for (final r in s.languages.take(_languages))
            '${mtSpokenLanguageNames[r.language] ?? mtLanguageName(r.language)} '
                '${r.clips}',
        ]),
        share: s.translated,
      ),
      (
        title: l.aiTaskTags,
        line: mtMetaLine([
          l.statsTagged(s.tagged),
          if (s.clips > s.tagged) l.statsUntagged(s.clips - s.tagged),
        ]),
        share: s.tagged,
      ),
      (
        title: l.desktopScreenTitle,
        line: l.transcriptsClips(s.screen),
        share: s.screen,
      ),
    ];
    final p = MTThemeX.of(context).palette;
    return StatsCard(
      title: l.statsAiTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: MTSpace.lg,
                thickness: MTThemeX.of(context).hairline,
                color: p.line,
              ),
            StatsShareRow(
              title: r.title,
              line: r.line,
              share: s.clips == 0 ? 0 : r.share / s.clips,
            ),
          ],
        ],
      ),
    );
  }
}

/// A count with its line under it and a thin bar of its share.
class StatsShareRow extends StatelessWidget {
  const StatsShareRow({
    super.key,
    required this.title,
    required this.line,
    required this.share,
  });

  final String title;
  final String line;

  /// From 0 to 1.
  final double share;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: text.bodySmall!.copyWith(
            color: p.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: MTSpace.xxs),
        Text(line, style: text.labelSmall!.copyWith(color: p.ink3)),
        const SizedBox(height: MTSpace.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(MTRadius.pill),
          child: SizedBox(
            height: MTSpace.xxs,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: p.cardAlt),
                FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: share.clamp(0.0, 1.0),
                  child: ColoredBox(color: p.accent),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// In the AI's place when it has nothing to show: an offer without a
/// provider, said once and quietly, or a plain word that the switch has
/// stopped it. Neither asks for anything the app needs.
class StatsAiNote extends StatelessWidget {
  const StatsAiNote({super.key, required this.off});

  /// Stopped by the switch, rather than never set up.
  final bool off;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return StatsCard(
      title: l.statsAiTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            off ? l.statsAiOffTitle : l.statsAiOptionalTitle,
            style: text.titleSmall!.copyWith(color: p.ink),
          ),
          const SizedBox(height: MTSpace.xxs),
          Text(
            off ? l.statsAiOffBody : l.statsAiOptionalBody,
            style: text.bodySmall!.copyWith(color: p.ink2),
          ),
          if (!off) ...[
            const SizedBox(height: MTSpace.sm),
            FilledButton(
              onPressed: () => context.go(SettingsPane.provider.route),
              child: Text(l.aiProviderAddKey),
            ),
          ],
        ],
      ),
    );
  }
}
