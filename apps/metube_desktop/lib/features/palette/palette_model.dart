import 'package:flutter/widgets.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../router.dart';
import '../settings/search/settings_index.dart';

/// One thing the palette can run: a place, a section, a list.
class PaletteCommand {
  const PaletteCommand({
    required this.label,
    required this.icon,
    required this.run,
  });

  final String label;
  final MTIconData icon;
  final VoidCallback run;
}

/// A clip whose words were said: its best moment, and how many there are.
typedef SaidMatch = ({LibraryItem item, TranscriptHit hit, int total});

/// A clip whose summary holds the words: its key point, or its paragraph.
typedef SummaryMatch = ({LibraryItem item, CardHit hit});

/// A name the clips mentioned, opened at the first clip in the library
/// that named it.
typedef MentionMatch = ({MentionHit mention, LibraryItem item, Duration? at});

/// A setting found, and the pane it opens.
typedef SettingMatch = ({SettingHit hit, EmberSettingsPane pane});

/// A search the user kept: its name, and the query it runs again.
typedef PaletteSaved = ({String name, String query});

/// What the palette shows for one query.
class PaletteResults {
  const PaletteResults({
    this.saved = const [],
    this.settings = const [],
    this.commands = const [],
    this.titles = const [],
    this.said = const [],
    this.summaries = const [],
    this.mentions = const [],
    this.canSave = false,
    this.recent = false,
  });

  /// The searches kept, offered before a word is typed.
  final List<PaletteSaved> saved;

  /// The settings whose names, other words or pages fit the query.
  final List<SettingMatch> settings;
  final List<PaletteCommand> commands;
  final List<LibraryItem> titles;
  final List<SaidMatch> said;
  final List<SummaryMatch> summaries;
  final List<MentionMatch> mentions;

  /// Whether "Save this search" is offered: a real query, not a command,
  /// and not one already saved.
  final bool canSave;

  /// [titles] are the clips played last, not titles that match.
  final bool recent;

  bool get isEmpty =>
      saved.isEmpty &&
      settings.isEmpty &&
      commands.isEmpty &&
      titles.isEmpty &&
      said.isEmpty &&
      summaries.isEmpty &&
      mentions.isEmpty &&
      !canSave;
}

/// What starts a query that only runs commands.
const paletteCommandMark = '>';

/// Enough rows of each kind to choose from without scrolling far.
const paletteTitlesShown = 8;
const paletteSaidShown = 8;
const paletteCommandsBeside = 4;
const paletteSettingsShown = 6;

/// **The palette's ranking**: titles and what was said for a query, the
/// commands whose names fit it, and nothing but commands after `>`.
///
/// **Before a word is typed** it offers what the user comes back to: the
/// searches kept and the clips [recent]ly played. It used to list every
/// command there, most of them settings sections, though the field itself
/// says commands are after `>`. With nothing kept or played yet (a first
/// start) the commands stay, so it is never blank.
///
/// Every comparison goes through [SearchText.fold], so a word typed
/// without a hamza or vowel marks finds a title written with them, the
/// same way the transcripts are searched.
PaletteResults paletteResults({
  required String query,
  required List<LibraryItem> items,
  required List<PaletteCommand> commands,
  TranscriptIndex? index,
  Map<String, ClipCard> cards = const {},
  Set<String> savedQueries = const {},
  List<PaletteSaved> saved = const [],
  List<LibraryItem> recent = const [],
  List<EmberSetting> settings = const [],
}) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    if (saved.isEmpty && recent.isEmpty) {
      return PaletteResults(commands: commands);
    }
    return PaletteResults(saved: saved, titles: recent, recent: true);
  }
  if (trimmed.startsWith(paletteCommandMark)) {
    final rest = trimmed.substring(paletteCommandMark.length);
    return PaletteResults(commands: _fitting(commands, rest));
  }
  final words = SearchText.wordsOf(trimmed);
  final titles = <LibraryItem>[
    for (final item in items)
      if (_hasAll(item.title, words)) item,
  ].take(paletteTitlesShown).toList();

  final byUrl = {for (final item in items) item.canonicalUrl: item};
  final said = <SaidMatch>[
    // A clip no longer in the library keeps its transcript, but there is
    // nothing to open.
    for (final clip in index?.search(trimmed, perClip: 1) ?? const <ClipHits>[])
      if (byUrl[clip.canonicalUrl] case final item?)
        (item: item, hit: clip.hits.first, total: clip.total),
  ].take(paletteSaidShown).toList();

  // What the summaries hold and what the clips named, for a clip still in
  // the library.
  final summaries = <SummaryMatch>[
    for (final hit in searchCards(cards, trimmed))
      if (byUrl[hit.canonicalUrl] case final item?) (item: item, hit: hit),
  ].take(paletteSaidShown).toList();
  final mentions = <MentionMatch>[
    for (final m in searchMentions(cards, trimmed))
      if (m.clips.where((c) => byUrl.containsKey(c.canonicalUrl)).firstOrNull
          case final c?)
        (mention: m, item: byUrl[c.canonicalUrl]!, at: c.at),
  ].take(paletteSaidShown).toList();

  final paneOf = {for (final s in settings) s.entry: s.pane};
  final found = <SettingMatch>[
    for (final hit in searchSettings(paneOf.keys.toList(), trimmed))
      (hit: hit, pane: paneOf[hit.entry]!),
  ].take(paletteSettingsShown).toList();

  return PaletteResults(
    settings: found,
    titles: titles,
    said: said,
    summaries: summaries,
    mentions: mentions,
    commands: _fitting(commands, trimmed).take(paletteCommandsBeside).toList(),
    canSave:
        trimmed.length >= TranscriptIndex.minQueryLength &&
        !savedQueries.contains(trimmed),
  );
}

List<PaletteCommand> _fitting(List<PaletteCommand> commands, String query) {
  final words = SearchText.wordsOf(query);
  if (words.isEmpty) return commands;
  return [
    for (final command in commands)
      if (_hasAll(command.label, words)) command,
  ];
}

bool _hasAll(String text, List<String> words) {
  final folded = SearchText.fold(text);
  return words.every(folded.contains);
}

/// [line] with the words of [query] in it lit, wherever its spelling put
/// them.
List<TextSpan> paletteLit(String line, String query, MTPalette p) {
  var at = 0;
  final spans = <TextSpan>[];
  for (final (start, end) in SearchText.matchRanges(line, query)) {
    if (start > at) spans.add(TextSpan(text: line.substring(at, start)));
    spans.add(
      TextSpan(
        text: line.substring(start, end),
        style: TextStyle(color: p.accentInk, fontWeight: FontWeight.w700),
      ),
    );
    at = end;
  }
  if (at < line.length) spans.add(TextSpan(text: line.substring(at)));
  return spans;
}
