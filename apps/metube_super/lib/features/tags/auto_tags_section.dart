import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../di.dart';
import '../ai/ai_failure_text.dart';
import '../ai/auto_tag_one.dart';
import '../ai/auto_tags_data.dart';
import '../ai/card_data.dart';
import '../ai/provider_data.dart';
import '../library/library_providers.dart';
import '../playlists/playlists_providers.dart';
import '../shared/membership.dart';

LibraryItem? _item(List<LibraryItem>? items, String url) =>
    items?.where((i) => i.canonicalUrl == url).firstOrNull;

/// About what tagging one clip takes: the instructions with the list, the
/// clip's line, and the answer.
final autoTagOneCostProvider = FutureProvider.autoDispose.family<int?, String>((
  ref,
  url,
) async {
  final item = _item(ref.watch(libraryItemsProvider).valueOrNull, url);
  final view = await ref.watch(autoTagViewProvider.future);
  if (item == null) return null;
  final starters = ref.watch(autoTagNamesProvider);
  final rules = assignInstructions(
    names: [for (final w in view.words.values) autoTagNameIn(starters, w)],
    language: languageName(ref.watch(cardLanguageProvider)),
    allowNew: true,
  );
  final clip = await autoTagClipOf(ref, item);
  return estimateTokens(rules) + estimateTokens(assignContent([clip])) + 40;
});

/// **The AI's tags on one clip**, at the top of its tags sheet: each with a
/// dashed edge, "keep it" to make it the user's, and a cross that takes it
/// off this clip for good; and "tag this clip", with its cost, when this
/// phone tags.
class AutoTagsSection extends ConsumerWidget {
  const AutoTagsSection({super.key, required this.url, required this.onKept});

  final String url;

  /// The user's tags changed: the sheet reads them again.
  final VoidCallback onKept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final view = ref.watch(autoTagViewProvider).valueOrNull;
    final item = _item(ref.watch(libraryItemsProvider).valueOrNull, url);
    final here = ref.watch(autoTagsHereProvider).valueOrNull ?? false;
    final canAsk = here && ref.watch(autoTagModelProvider) != null;
    if (view == null || item == null) return const SizedBox.shrink();
    final tags = view.beside(url, item.tags, (w) => autoTagLabel(l, w));
    // Nothing to show and nothing to ask: the sheet stays as it was.
    if (tags.isEmpty && !canAsk) return const SizedBox.shrink();
    final work = ref.watch(autoTagOneProvider);
    final busy = work.busy.contains(url);
    final cost = canAsk
        ? ref.watch(autoTagOneCostProvider(url)).valueOrNull
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.autoTagsSection,
          style: text.labelMedium?.copyWith(color: p.ink3),
        ),
        if (tags.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
            child: Text(
              l.autoTagsClipNone,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          )
        else ...[
          for (final t in tags)
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AutoTagChip(autoTagLabel(l, view.words[t.id]!)),
                  ),
                ),
                MTLinkButton(
                  label: l.autoTagsKeep,
                  onPressed: () => unawaited(_keep(ref, t, view)),
                ),
                IconButton(
                  tooltip: l.autoTagsRemoveOne,
                  icon: MTIcon(MTIcons.close, size: 16, color: p.ink3),
                  onPressed: () => unawaited(_remove(ref, t)),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
            child: Text(
              l.autoTagsClipNote,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
        ],
        if (work.failure case final f? when !busy)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
            child: Text(
              aiFailureTextFor(
                l,
                f,
                local:
                    ref
                        .watch(aiProviderStateProvider)
                        .valueOrNull
                        ?.settings
                        ?.local ??
                    false,
              ),
              style: text.bodySmall?.copyWith(color: p.err),
            ),
          ),
        if (canAsk)
          Wrap(
            spacing: MTSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MTLinkButton(
                label: busy
                    ? l.autoTagsTagging
                    : tags.isEmpty
                    ? l.autoTagsTagThis
                    : l.autoTagsRetag,
                icon: MTIcons.refresh,
                onPressed: busy
                    ? null
                    : () => unawaited(
                        ref.read(autoTagOneProvider.notifier).tagOne(item),
                      ),
              ),
              if (cost != null)
                Text(
                  l.autoTagsClipCost(mtLtrRun('$cost')),
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
            ],
          ),
        Divider(height: MTSpace.lg, color: p.line),
      ],
    );
  }

  Future<void> _keep(WidgetRef ref, AutoTag tag, AutoTagView view) async {
    final name = autoTagNameIn(
      ref.read(autoTagNamesProvider),
      view.words[tag.id]!,
    );
    final index = ref.read(tagsIndexProvider);
    if (!(await index.tagsOf(url)).contains(name)) {
      await index.toggleTag(url, name);
    }
    await ref.read(autoTagStoreProvider).approved(url, tag.id);
    ref
      ..invalidate(tagCountsProvider)
      ..invalidate(libraryItemsProvider)
      ..invalidate(membershipIndexProvider);
    autoTagsChangedBy(ref);
    onKept();
  }

  Future<void> _remove(WidgetRef ref, AutoTag tag) async {
    await ref.read(autoTagStoreProvider).reject(url, tag.id);
    autoTagsChangedBy(ref);
  }
}

/// An AI tag's mark: its name in a pill with a dashed edge, quiet beside
/// the user's own, in no new colour.
class AutoTagChip extends StatelessWidget {
  const AutoTagChip(this.name, {super.key, this.count});

  final String name;

  /// How many clips carry it, quieter after the name, where a list of
  /// tags is counted.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: p.ink);
    return CustomPaint(
      painter: _DashedPill(p.ink3, MTThemeX.of(context).hairline * 1.4),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.md,
          vertical: MTSpace.xs,
        ),
        child: switch (count) {
          null => Text(
            '# $name',
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
          final n => Text.rich(
            TextSpan(
              text: '# $name',
              children: [
                TextSpan(
                  text: '  $n',
                  style: TextStyle(color: p.ink3),
                ),
              ],
            ),
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        },
      ),
    );
  }
}

class _DashedPill extends CustomPainter {
  const _DashedPill(this.color, this.width);

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    const dash = 4.0, gap = 3.0;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPill old) =>
      old.color != color || old.width != width;
}
