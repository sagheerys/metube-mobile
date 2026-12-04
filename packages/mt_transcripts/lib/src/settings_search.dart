import 'search_text.dart';

/// One setting as the search knows it: [title] as its row says it, [path]
/// to the page it lives on (group, page, sub-page), the other [words]
/// people use for it, and the [id] its row is marked with, so the page can
/// bring it into view.
///
/// A setting that does not show yet (another switch reveals it) keeps its
/// place in the results with the [hidden] reason, and opens on the row
/// that reveals it, [revealId], rather than on nothing.
final class SettingEntry {
  const SettingEntry({
    required this.id,
    required this.title,
    required this.path,
    this.words = const [],
    this.hidden,
    this.revealId,
  });

  final String id;
  final String title;
  final List<String> path;
  final List<String> words;
  final String? hidden;
  final String? revealId;

  /// The row a choice opens on: the setting, or the one that reveals it.
  String get openId => hidden == null ? id : (revealId ?? id);

  SettingEntry hiddenBy(String reason, {String? reveal}) => SettingEntry(
    id: id,
    title: title,
    path: path,
    words: words,
    hidden: reason,
    revealId: reveal,
  );
}

/// A setting found, and the other word it was found by when its own name
/// did not have the query.
typedef SettingHit = ({SettingEntry entry, String? via});

/// A comma-separated list of other words, as the language files keep it:
/// the Arabic comma (U+060C) in Arabic and `,` in English, empty items
/// dropped.
List<String> settingWords(String list) => [
  for (final word in list.split(RegExp('[,،]')))
    if (word.trim().isNotEmpty) word.trim(),
];

/// **The settings that fit [query]**: those whose name holds every word
/// first, in the order given, then those found by another word or by the
/// page they are on. Spelling is folded as everywhere else in the app, so
/// an Arabic word written without its hamza still finds it, and "Notif"
/// finds "notifications".
List<SettingHit> searchSettings(List<SettingEntry> entries, String query) {
  final words = SearchText.wordsOf(query);
  if (words.isEmpty) return const [];
  bool all(String text) {
    final folded = SearchText.fold(text);
    return words.every(folded.contains);
  }

  final byName = <SettingHit>[];
  final byOther = <SettingHit>[];
  for (final entry in entries) {
    if (all(entry.title)) {
      byName.add((entry: entry, via: null));
      continue;
    }
    // One other word holding the whole query, or the words together with the
    // name ("key tunnel"); either way the first other word that matched is the
    // one the result names.
    final via =
        entry.words.where(all).firstOrNull ??
        (all([entry.title, ...entry.words].join(' '))
            ? entry.words.where((w) => _any(w, words)).firstOrNull
            : null);
    if (via != null) {
      byOther.add((entry: entry, via: via));
    } else if (all([entry.title, ...entry.path].join(' '))) {
      byOther.add((entry: entry, via: null));
    }
  }
  return [...byName, ...byOther];
}

bool _any(String text, List<String> words) {
  final folded = SearchText.fold(text);
  return words.any(folded.contains);
}
