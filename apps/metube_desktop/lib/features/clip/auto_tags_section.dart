import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/ai/auto_tag_runner.dart';
import '../../data/ai/auto_tags_data.dart';
import '../../data/ai/card_data.dart';
import '../../data/library_data.dart';
import '../settings/provider/provider_usage.dart' show groupedTokens;

/// About what tagging one clip again takes: the instructions with the
/// list, the clip's line, and the answer.
final autoTagOneCostProvider = FutureProvider.autoDispose.family<int?, String>((
  ref,
  url,
) async {
  final item = _item(ref.watch(libraryItemsProvider).valueOrNull, url);
  final view = await ref.watch(autoTagViewProvider.future);
  if (item == null) return null;
  final l = ref.watch(autoTagNamesProvider);
  final rules = assignInstructions(
    names: [for (final w in view.words.values) autoTagNameIn(l, w)],
    language: languageName(ref.watch(cardLanguageProvider)),
    allowNew: true,
  );
  final clip = await autoTagClipOf(ref, item);
  return estimateTokens(rules) + estimateTokens(assignContent([clip])) + 40;
});

LibraryItem? _item(List<LibraryItem>? items, String url) =>
    items?.where((i) => i.canonicalUrl == url).firstOrNull;

/// **The AI's tags on one clip**, in the tags dialog above the user's own:
/// each with a dashed edge, "keep it" to make it the user's, and a cross
/// that takes it off this clip for good. Below, tagging the clip again,
/// with its cost. Shown only while the tags are on.
class AutoTagsSection extends ConsumerWidget {
  const AutoTagsSection({super.key, required this.url, required this.onKept});

  final String url;

  /// The user's tags changed: the dialog reads them again.
  final VoidCallback onKept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    if (!(ref.watch(autoTagsOnProvider).valueOrNull ?? false)) {
      return const SizedBox.shrink();
    }
    final view = ref.watch(autoTagViewProvider).valueOrNull;
    final item = _item(ref.watch(libraryItemsProvider).valueOrNull, url);
    if (view == null || item == null) return const SizedBox.shrink();
    final tags = view.beside(url, item.tags, (w) => autoTagLabel(l, w));
    final busy = ref.watch(autoTagWorkProvider).busy.contains(url);
    final cost = ref.watch(autoTagOneCostProvider(url)).valueOrNull;
    final canAsk = ref.watch(autoTagModelProvider) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: MTSpace.sm),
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
            _AutoTagRow(
              name: autoTagLabel(l, view.words[t.id]!),
              onKeep: () => unawaited(_keep(ref, t, view)),
              onRemove: () => unawaited(_remove(ref, t)),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
            child: Text(
              l.autoTagsClipNote,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
          ),
        ],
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
                        ref.read(autoTagWorkProvider.notifier).tagOne(item),
                      ),
              ),
              if (cost != null)
                Text(
                  l.autoTagsClipCost(groupedTokens(cost)),
                  style: text.labelSmall?.copyWith(color: p.ink3),
                ),
            ],
          ),
        Divider(height: MTSpace.lg, color: p.line),
      ],
    );
  }

  /// The tag becomes the user's own, under the name shown, and leaves the
  /// AI's without a rejection.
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
    ref.invalidate(libraryItemsProvider);
    autoTagsChangedBy(ref);
    onKept();
  }

  Future<void> _remove(WidgetRef ref, AutoTag tag) async {
    await ref.read(autoTagStoreProvider).reject(url, tag.id);
    autoTagsChangedBy(ref);
  }
}

class _AutoTagRow extends StatelessWidget {
  const _AutoTagRow({
    required this.name,
    required this.onKeep,
    required this.onRemove,
  });

  final String name;
  final VoidCallback onKeep;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xxs),
      child: Row(
        children: [
          // The chip takes what it needs and the actions keep to the far
          // end, so they line up down the list whatever each name's length.
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AutoTagChip(name),
            ),
          ),
          MTLinkButton(label: l.autoTagsKeep, onPressed: onKeep),
          IconButton(
            tooltip: l.autoTagsRemoveOne,
            icon: MTIcon(MTIcons.close, size: 15, color: p.ink3),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// An AI tag's mark: the tag's name in a pill with a dashed edge, quiet
/// beside the user's own, in no new colour.
class AutoTagChip extends StatelessWidget {
  const AutoTagChip(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return CustomPaint(
      painter: AutoTagEdge(p.ink3, MTThemeX.of(context).hairline * 1.4),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.md,
          vertical: MTSpace.xs,
        ),
        child: Text(
          name,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: p.ink),
        ),
      ),
    );
  }
}

/// The dashed pill edge of [AutoTagChip], public so any chip that names
/// an AI tag carries the same mark.
class AutoTagEdge extends CustomPainter {
  const AutoTagEdge(this.color, this.width);

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)),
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
  bool shouldRepaint(AutoTagEdge old) =>
      old.color != color || old.width != width;
}
