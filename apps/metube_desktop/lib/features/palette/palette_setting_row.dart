import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import 'palette_model.dart';
import 'palette_rows.dart';

/// A setting found: its name with the words lit, the way to its page, the
/// other word it was found by, and why it does not show yet when it does
/// not, so a setting that exists is never answered with "nothing".
class SettingHitRow extends StatelessWidget {
  const SettingHitRow({
    super.key,
    required this.match,
    required this.query,
    required this.selected,
  });

  final SettingMatch match;
  final String query;
  final bool selected;

  /// What the row says when the arrows reach it: the setting, its page,
  /// and why it is hidden.
  static String spoken(MTLocalizations l, SettingMatch match) => [
    match.hit.entry.title,
    match.hit.entry.path.join(' › '),
    ?match.hit.entry.hidden,
  ].join(l.listSeparator);

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final entry = match.hit.entry;
    final via = match.hit.via;
    final small = text.labelSmall?.copyWith(color: p.ink3);
    return PaletteRow(
      icon: MTIcons.settings,
      selected: selected,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: text.bodyMedium?.copyWith(color: p.ink),
              children: paletteLit(entry.title, query, p),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            [
              entry.path.join(' › '),
              if (via != null) l.settingsSearchVia(via),
            ].join(l.listSeparator),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: small,
          ),
          if (entry.hidden case final hidden?)
            Text(
              hidden,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: small?.copyWith(color: p.ink2),
            ),
        ],
      ),
    );
  }
}
