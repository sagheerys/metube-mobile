import 'dart:convert';

import 'package:mt_core/mt_core.dart';

import 'auto_tag_view.dart';
import 'auto_tag_words.dart';

part 'auto_tag_changes.dart';

typedef _Pairs = Map<String, Map<String, Stamped<Map<String, Object?>>>>;
typedef _Rejections = Map<String, Map<String, Stamped<bool>>>;
typedef _Words = Map<String, Stamped<Map<String, Object?>>>;

/// **Where the AI's tags are kept**: [AutoTagKeys], beside the user's
/// `tags_index` and never inside it, each change stamped so it syncs like
/// a tag put on by hand. Every read-modify-write goes through the one
/// [PrefsMutex] (rule 3), and the key of every clip is its canonical URL.
///
/// Which clips were already tagged, and from what, is kept on this device
/// only ([seenKey]): another device's work arrives as tags, and it only
/// decides what this device sends next.
final class AutoTagStore {
  AutoTagStore({
    required this.store,
    required this.mutex,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final KeyValueStore store;
  final PrefsMutex mutex;
  final DateTime Function() _clock;

  /// `{canonicalUrl: {"at": ms, "from": "title" | "text"}}`.
  static const seenKey = 'auto_tags_seen';

  int get _now => _clock().millisecondsSinceEpoch;

  /// The tags as the library shows them.
  Future<AutoTagView> read() async {
    final erased = await _erasedAt();
    final words = <String, AutoTagWord>{
      for (final MapEntry(key: id, value: s) in (await _words()).entries)
        if (!s.removed && s.at > erased) id: ?AutoTagWord.fromJson(id, s.value),
    };
    final rejected = await _rejections();
    final byClip = <String, List<AutoTag>>{};
    for (final MapEntry(key: url, value: pairs) in (await _pairs()).entries) {
      final tags = [
        for (final MapEntry(key: id, value: s) in pairs.entries)
          if (!s.removed &&
              s.at > erased &&
              words.containsKey(id) &&
              !_isRejected(rejected, url, id))
            ?AutoTag.fromJson(id, s.value, s.at),
      ]..sort((a, b) => b.confidence.compareTo(a.confidence));
      if (tags.isNotEmpty) byClip[url] = tags.take(autoTagsPerClip).toList();
    }
    return AutoTagView(words: words, byClip: byClip);
  }

  /// Which clips were tagged on this device, and from what: the rest, and
  /// those tagged from a title that now have text, are what to send next.
  Future<Map<String, AutoTagBasis>> seen() async {
    final erased = await _erasedAt();
    final raw = StampedJson.object(
      StampedJson.decode(await store.getString(seenKey)),
    );
    return {
      for (final MapEntry(:key, :value) in (raw ?? const {}).entries)
        if (value case {'at': final int at, 'from': final String from}
            when at > erased)
          key: from == 'text' ? AutoTagBasis.text : AutoTagBasis.title,
    };
  }

  /// "Erase everything AI made", from this device or another, hides what
  /// was made before it.
  Future<int> _erasedAt() async =>
      await store.getInt(SyncLocal.aiErasedKey) ?? 0;

  static bool _isRejected(_Rejections r, String url, String id) {
    final s = r[url]?[id];
    return s != null && !s.removed;
  }

  Future<_Pairs> _pairs() async => StampedJson.readNested(
    StampedJson.decode(await store.getString(AutoTagKeys.index)),
    StampedJson.object,
  );

  Future<_Rejections> _rejections() async => StampedJson.readNested(
    StampedJson.decode(await store.getString(AutoTagKeys.rejected)),
    (v) => v == true ? true : null,
  );

  Future<_Words> _words() async => StampedJson.readFlat(
    StampedJson.decode(await store.getString(AutoTagKeys.vocab)),
    StampedJson.object,
  );

  Future<void> _write(String key, Object json) =>
      store.setString(key, jsonEncode(json));

  Future<void> _writePairs(_Pairs pairs) =>
      _write(AutoTagKeys.index, StampedJson.nested(pairs, (v) => v));

  Future<void> _writeWords(_Words words) =>
      _write(AutoTagKeys.vocab, StampedJson.flat(words, (v) => v));

  Future<void> _markSeen(Iterable<String> urls, AutoTagBasis from) async {
    final raw =
        StampedJson.object(
          StampedJson.decode(await store.getString(seenKey)),
        ) ??
        {};
    for (final url in urls) {
      raw[url] = {'at': _now, 'from': from.name};
    }
    await _write(seenKey, raw);
  }
}
