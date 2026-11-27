import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'settings_index.dart';
import 'settings_state.dart';

/// **The settings found** for [query], in place of the settings home's
/// groups while a word is typed: each with the way to its page, the other
/// word it was found by, and why it does not show yet when it does not.
/// With nothing found, words to try instead.
class SettingsSearchResults extends ConsumerWidget {
  const SettingsSearchResults({
    super.key,
    required this.query,
    required this.onOpen,
    required this.onSuggest,
  });

  final String query;
  final ValueChanged<SuperSetting> onOpen;
  final ValueChanged<String> onSuggest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final index = superSettings(l, ref.watch(superSettingsStateProvider));
    final settingOf = {for (final s in index) s.entry: s};
    final hits = searchSettings(settingOf.keys.toList(), query);
    if (hits.isEmpty) return _Nothing(onSuggest: onSuggest);
    return MTSettingsGroup(
      title: l.settingsSearchCount(hits.length),
      rows: [
        for (final hit in hits)
          _Found(
            hit: hit,
            query: query,
            onTap: () => onOpen(settingOf[hit.entry]!),
          ),
      ],
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({required this.hit, required this.query, required this.onTap});

  final SettingHit hit;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final entry = hit.entry;
    final small = text.bodySmall?.copyWith(color: p.ink3);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MTSpace.md,
          vertical: MTSpace.sm + 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                children: _lit(entry.title, query, p),
              ),
            ),
            if (hit.via case final via?)
              Text(l.settingsSearchVia(via), style: small),
            Text(entry.path.join(' › '), style: small),
            if (entry.hidden case final hidden?)
              Container(
                margin: const EdgeInsets.only(top: MTSpace.xs),
                padding: const EdgeInsets.symmetric(
                  horizontal: MTSpace.sm,
                  vertical: MTSpace.xxs,
                ),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(MTRadius.chip),
                ),
                child: Text(hidden, style: small?.copyWith(color: p.ink2)),
              ),
          ],
        ),
      ),
    );
  }
}

/// [line] with the words of [query] lit, wherever its spelling put them.
List<TextSpan> _lit(String line, String query, MTPalette p) {
  var at = 0;
  final spans = <TextSpan>[];
  for (final (start, end) in SearchText.matchRanges(line, query)) {
    if (start > at) spans.add(TextSpan(text: line.substring(at, start)));
    spans.add(
      TextSpan(
        text: line.substring(start, end),
        style: TextStyle(color: p.accentInk, backgroundColor: p.accentSoft),
      ),
    );
    at = end;
  }
  if (at < line.length) spans.add(TextSpan(text: line.substring(at)));
  return spans;
}

/// No setting by that word: the words most settings are looked for by, as
/// buttons that search for them.
class _Nothing extends StatelessWidget {
  const _Nothing({required this.onSuggest});

  final ValueChanged<String> onSuggest;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MTSpace.xl),
      child: Column(
        children: [
          MTIcon(MTIcons.search, size: MTSpace.xl + MTSpace.sm, color: p.ink3),
          const SizedBox(height: MTSpace.sm),
          Text(
            l.settingsSearchNone,
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
          const SizedBox(height: MTSpace.xxs),
          Text(
            l.settingsSearchTry,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: p.ink2),
          ),
          const SizedBox(height: MTSpace.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: MTSpace.sm,
            runSpacing: MTSpace.sm,
            children: [
              for (final word in settingWords(l.settingsSearchSuggest))
                ActionChip(label: Text(word), onPressed: () => onSuggest(word)),
            ],
          ),
        ],
      ),
    );
  }
}
