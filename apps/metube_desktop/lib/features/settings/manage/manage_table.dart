import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../shell/pill.dart';
import '../../speech/speech_words.dart';

/// The name a source is shown by.
String sourceName(MTLocalizations l, String group) => switch (group) {
  Transcript.speech => l.transcriptsManageSpeech,
  Transcript.translation => l.transcriptsManageTranslation,
  _ => l.transcriptsManagePlatform,
};

/// The name a model is shown by: a speech model by its name in the app,
/// a language model by its own id.
String modelName(MTLocalizations l, String group, String? model) {
  if (model == null || model.isEmpty) return l.transcriptsManageNoModel;
  if (group != Transcript.speech) return model;
  // One of this computer's models by its name here; one a phone heard
  // with, synced here, by the name the phone gives it.
  final here = speechModelNameOf(l, model);
  return here == model ? hearingModelName(model) : here;
}

/// A row's or a pick's whole name: its source, and its model when one.
String pickName(MTLocalizations l, TranscriptPick pick) => pick.anyModel
    ? sourceName(l, pick.group)
    : mtMetaLine([
        sourceName(l, pick.group),
        mtLtrRun(modelName(l, pick.group, pick.model)),
      ]);

/// The languages to narrow the table by, the most kept first.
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
    return Wrap(
      spacing: MTSpace.xs,
      runSpacing: MTSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          l.transcriptsManageLanguage,
          style: text.labelMedium?.copyWith(color: p.ink3),
        ),
        EmberPill(
          label: l.transcriptsManageAll,
          count: census.all.length,
          selected: census.language == null,
          onTap: () => onPick(null),
        ),
        for (final (code, count) in census.languages)
          EmberPill(
            label: mtSpokenLanguageName(code),
            count: count,
            selected: census.language == code,
            onTap: () => onPick(code),
          ),
      ],
    );
  }
}

/// **The page's table**: a line per source with its count and size, its
/// models under it, and the one picked filled.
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
    final text = Theme.of(context).textTheme;
    final corners = MTCorners.desktop;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(corners.card),
        border: Border.all(color: p.line, width: MTThemeX.of(context).hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Line(
            name: l.transcriptsManageSource,
            count: l.transcriptsManageTexts,
            size: l.transcriptsManageSize,
            style: text.labelMedium?.copyWith(color: p.ink3),
          ),
          for (final row in census.rows) ...[
            _Line(
              name: sourceName(l, row.pick.group),
              note: switch (census.onlyModelOf(row)) {
                final m? => modelName(l, row.pick.group, m),
                null => null,
              },
              count: '${row.count}',
              size: mtFormatSmallSize(row.bytes),
              selected: picked == row.pick,
              onTap: () => onPick(row.pick),
            ),
            for (final model in row.models)
              _Line(
                name: modelName(l, model.pick.group, model.pick.model),
                count: '${model.count}',
                size: mtFormatSmallSize(model.bytes),
                indent: true,
                selected: picked == model.pick,
                onTap: () => onPick(model.pick),
              ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.name,
    required this.count,
    required this.size,
    this.note,
    this.style,
    this.indent = false,
    this.selected = false,
    this.onTap,
  });

  final String name;
  final String? note;
  final String count;
  final String size;
  final TextStyle? style;
  final bool indent;
  final bool selected;
  final VoidCallback? onTap;

  /// The two number columns, wide enough for "999" and "99.9 MB" at the
  /// largest text size the matrix checks.
  static const _countWidth = 72.0, _sizeWidth = 96.0;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final body =
        style ??
        (indent ? text.bodyMedium : text.titleSmall)?.copyWith(
          color: indent ? p.ink2 : p.ink,
        );
    final line = Padding(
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
                Text(name, style: body),
                if (note case final n?)
                  Text(
                    mtLtrRun(n),
                    style: text.labelSmall?.copyWith(color: p.ink3),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: _countWidth,
            child: Text(count, style: body, textAlign: TextAlign.end),
          ),
          SizedBox(
            width: _sizeWidth,
            child: Text(
              size,
              style: (style ?? text.bodyMedium)?.copyWith(color: p.ink3),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? mtSelectedFill(p) : null,
        // The heading sits on the card's own edge; each row under it is
        // parted from the one above.
        border: style != null
            ? null
            : Border(
                top: BorderSide(
                  color: p.line,
                  width: MTThemeX.of(context).hairline,
                ),
              ),
      ),
      child: onTap == null
          ? line
          : Semantics(
              selected: selected,
              button: true,
              child: InkWell(onTap: onTap, child: line),
            ),
    );
  }
}
