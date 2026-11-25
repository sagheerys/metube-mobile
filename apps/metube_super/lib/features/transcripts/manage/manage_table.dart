import 'package:flutter/material.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'manage_delete.dart';

/// The languages to narrow the table by, the most kept first, on one line
/// that scrolls sideways.
class ManageLanguages extends StatelessWidget {
  const ManageLanguages({
    super.key,
    required this.census,
    required this.onPick,
  });

  final TranscriptCensus census;
  final ValueChanged<String?> onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    ChoiceChip chip(String label, int count, bool on, VoidCallback tap) =>
        ChoiceChip(
          // The name isolated: "English 3" otherwise read as one run in an
          // Arabic line, and its count fell on the other side.
          label: Text('${mtName(label)}  $count'),
          selected: on,
          showCheckmark: false,
          labelStyle: text.labelMedium!.copyWith(color: on ? p.bg : p.ink2),
          onSelected: (_) => tap(),
        );
    return MTChipRow(
      children: [
        chip(
          l.transcriptsManageAll,
          census.all.length,
          census.language == null,
          () => onPick(null),
        ),
        for (final (code, count) in census.languages)
          chip(
            mtSpokenLanguageName(code),
            count,
            census.language == code,
            () => onPick(code),
          ),
      ],
    );
  }
}

/// **The page's table**: a line per source with its count and size. A
/// source picked opens its models under it, each a line of its own.
class ManageTable extends StatelessWidget {
  const ManageTable({
    super.key,
    required this.census,
    required this.picked,
    required this.onPick,
  });

  final TranscriptCensus census;
  final TranscriptPick? picked;
  final ValueChanged<TranscriptPick> onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final rows = census.rows;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(MTRadius.card),
        border: Border.all(color: p.line, width: MTThemeX.of(context).hairline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MTRadius.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, row) in rows.indexed) ...[
              _Line(
                name: sourceName(l, row.pick.group),
                note: switch (census.onlyModelOf(row)) {
                  final m? => modelName(l, row.pick.group, m),
                  null => null,
                },
                row: row,
                first: i == 0,
                selected: picked == row.pick,
                onTap: () => onPick(row.pick),
              ),
              if (picked?.group == row.pick.group)
                for (final model in row.models)
                  _Line(
                    name: modelName(l, model.pick.group, model.pick.model),
                    row: model,
                    indent: true,
                    selected: picked == model.pick,
                    onTap: () => onPick(model.pick),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.name,
    required this.row,
    required this.onTap,
    this.note,
    this.first = false,
    this.indent = false,
    this.selected = false,
  });

  final String name;
  final String? note;
  final CensusRow row;
  final bool first;
  final bool indent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? mtSelectedFill(p) : null,
        border: first
            ? null
            : Border(
                top: BorderSide(
                  color: p.line,
                  width: MTThemeX.of(context).hairline,
                ),
              ),
      ),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              indent ? MTSpace.xl : MTSpace.md,
              MTSpace.sm,
              MTSpace.md,
              MTSpace.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: (indent ? text.bodyMedium : text.titleSmall)
                            ?.copyWith(color: indent ? p.ink2 : p.ink),
                      ),
                      // The size under the name, not beside it: on a
                      // narrow phone at a large text size a column of
                      // its own left the name a few letters a line.
                      Text(
                        mtMetaLine([
                          if (note case final n?) mtLtrRun(n),
                          l.transcriptsManageCount(row.count),
                          mtFormatSmallSize(row.bytes),
                        ]),
                        style: text.labelSmall?.copyWith(color: p.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
