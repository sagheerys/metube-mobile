import 'package:mt_core/mt_core.dart' show PrivateList;
import 'package:mt_transcripts/offline.dart';

import '../card/card_prompt.dart' show languageName;
import '../provider/ai_reply.dart' show AiClipRef;
import 'ask_models.dart';

/// What a question needs to know of a clip besides its text: its title to
/// show, and where it sits, which decides whether it is private.
final class AskClip {
  const AskClip({required this.title, this.folder, this.tags = const []});

  final String title;
  final String? folder;
  final List<String> tags;
}

/// Where questions find text: the search index over every kept transcript,
/// and the text read off each clip's screen. Both are on the device; the
/// model only ever sees the excerpts found here.
///
/// With [onlyClip], one clip's text alone. Without it, the whole library,
/// less any clip the user set aside as private: its text never goes to a
/// provider on the internet, so it is never found for one.
final class LibraryAskSource implements AskSource {
  LibraryAskSource({
    required this.index,
    required this.items,
    required this.screenOf,
    this.private = PrivateList.empty,
    this.onlyClip,
  });

  final TranscriptIndex? index;

  /// The library, by canonical URL.
  final Map<String, AskClip> items;
  final Future<ScreenText?> Function(String canonicalUrl) screenOf;
  final PrivateList private;
  final String? onlyClip;

  final _screens = <String, ScreenText?>{};

  static const _groupLines = 4;

  String _title(String clip) => items[clip]?.title ?? clip;

  bool _shown(String clip) {
    if (onlyClip != null) return clip == onlyClip;
    final item = items[clip];
    return item != null &&
        !private.covers(folder: item.folder, tags: item.tags);
  }

  Future<ScreenText?> _screen(String clip) async => _screens.containsKey(clip)
      ? _screens[clip]
      : _screens[clip] = await screenOf(clip);

  @override
  Future<List<AskExcerpt>> search(String query, {int limit = 6}) async {
    final found = <AskExcerpt>[];
    for (final clip in index?.search(query, perClip: 2) ?? const <ClipHits>[]) {
      if (!_shown(clip.canonicalUrl)) continue;
      for (final hit in clip.hits) {
        found.add(
          AskExcerpt(
            clip: clip.canonicalUrl,
            title: _title(clip.canonicalUrl),
            atSec: hit.start.inSeconds,
            text: [hit.text, ?hit.next].join(' '),
          ),
        );
      }
      if (found.length >= limit) break;
    }
    if (found.length < limit) {
      found.addAll(await _onScreen(query, limit - found.length));
    }
    return found.take(limit).toList();
  }

  /// Lines read off the screen that hold every word of [query]: what is
  /// written on a reel is often what it is about, and is not in the index.
  Future<List<AskExcerpt>> _onScreen(String query, int limit) async {
    final words = SearchText.fold(query).split(' ').where((w) => w.isNotEmpty);
    if (words.isEmpty) return const [];
    final found = <AskExcerpt>[];
    final clips = onlyClip != null ? [onlyClip!] : items.keys;
    for (final clip in clips) {
      if (!_shown(clip)) continue;
      final screen = await _screen(clip);
      for (final line in screen?.lines ?? const <ScreenLine>[]) {
        final folded = SearchText.fold(line.text);
        if (!words.every(folded.contains)) continue;
        found.add(
          AskExcerpt(
            clip: clip,
            title: _title(clip),
            atSec: line.at.inSeconds,
            text: line.text,
            screen: true,
          ),
        );
        if (found.length >= limit) return found;
      }
    }
    return found;
  }

  @override
  Future<List<AskExcerpt>> read(String clip, int fromSec, int toSec) async {
    if (!_shown(clip)) return const [];
    final shown = index?.shownFor(clip) ?? const <Transcript>[];
    final out = <AskExcerpt>[];
    if (shown.isNotEmpty) {
      final lines = [
        for (final s in shown.first.segments)
          if (s.start.inSeconds >= fromSec && s.start.inSeconds <= toSec) s,
      ];
      for (var i = 0; i < lines.length; i += _groupLines) {
        final group = lines.skip(i).take(_groupLines).toList();
        out.add(
          AskExcerpt(
            clip: clip,
            title: _title(clip),
            atSec: group.first.start.inSeconds,
            text: group.map((s) => s.text).join(' '),
          ),
        );
      }
    }
    final screen = await _screen(clip);
    for (final line in screen?.lines ?? const <ScreenLine>[]) {
      final at = line.at.inSeconds;
      if (at < fromSec || at > toSec) continue;
      out.add(
        AskExcerpt(
          clip: clip,
          title: _title(clip),
          atSec: at,
          text: line.text,
          screen: true,
        ),
      );
    }
    return out;
  }

  @override
  AiClipRef refOf(String clip) {
    final item = items[clip];
    return AiClipRef(
      canonicalUrl: clip,
      folder: item?.folder,
      tags: item?.tags ?? const [],
    );
  }

  /// The languages the library's clips speak, most first, by English name:
  /// the model is told, so it searches each in its own words.
  List<String> languages() {
    final counts = <String, int>{};
    for (final clip in onlyClip != null ? [onlyClip!] : items.keys) {
      for (final t in index?.shownFor(clip) ?? const <Transcript>[]) {
        final name = languageName(t.language);
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    return (counts.keys.toList()
          ..sort((a, b) => counts[b]!.compareTo(counts[a]!)))
        .take(4)
        .toList();
  }
}
