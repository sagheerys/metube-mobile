part of 'auto_tag_store.dart';

/// What changes the AI's tags: the model's work, and what the user does
/// with it. Each change is stamped, so a sync carries it, a removal
/// included.
extension AutoTagChanges on AutoTagStore {
  /// Adds [words] to the list, each unless a tag of that name, or that
  /// once had it, is already there. Returns the list after.
  Future<Map<String, AutoTagWord>> addWords(Iterable<AutoTagWord> words) =>
      mutex.run(() async {
        final all = await _words();
        final view = await read();
        final names = {
          for (final w in view.words.values) ...[
            foldTag(w.name),
            for (final a in w.aliases) foldTag(a),
          ],
        };
        var live = view.words.length;
        final before = live;
        for (final w in words) {
          if (live >= autoTagVocabMax) break;
          if (!names.add(foldTag(w.name))) continue;
          all[w.id] = Stamped(w.toJson(), _now);
          live++;
        }
        if (live > before) await _writeWords(all);
        return (await read()).words;
      });

  /// Puts [tags] on [canonicalUrl] in place of the AI's earlier ones, read
  /// from [from]. A tag the user took off this clip is never put back.
  Future<void> put(
    String canonicalUrl,
    List<AutoTag> tags, {
    required AutoTagBasis from,
  }) => mutex.run(() async {
    final pairs = await _pairs();
    final rejected = await _rejections();
    final now = _now;
    final mine = pairs[canonicalUrl] ?? {};
    final next = {
      for (final t in tags)
        if (!AutoTagStore._isRejected(rejected, canonicalUrl, t.id)) t.id: t,
    };
    for (final MapEntry(key: id, value: s) in [...mine.entries]) {
      if (!s.removed && !next.containsKey(id)) mine[id] = Stamped.removed(now);
    }
    for (final t in next.values) {
      mine[t.id] = Stamped(
        AutoTag(id: t.id, confidence: t.confidence, basis: from).toJson(),
        now,
      );
    }
    if (mine.isNotEmpty) pairs[canonicalUrl] = mine;
    await _writePairs(pairs);
    await _markSeen([canonicalUrl], from);
  });

  /// Records [urls] as read from [from] with nothing to put on them, so
  /// they are not sent again for the same reason.
  Future<void> nothingFor(Iterable<String> urls, AutoTagBasis from) =>
      mutex.run(() => _markSeen(urls, from));

  /// Forgets that [urls] were tagged, so the next run sends them again:
  /// "tag this clip again".
  Future<void> forgetSeen(Iterable<String> urls) => mutex.run(() async {
    final raw = StampedJson.object(
      StampedJson.decode(await store.getString(AutoTagStore.seenKey)),
    );
    if (raw == null) return;
    urls.forEach(raw.remove);
    await _write(AutoTagStore.seenKey, raw);
  });

  /// The clips of [urls] were deleted: their tags go, marked so every
  /// synced device drops them too, and they are no longer counted as
  /// tagged. The user's rejections stay, so a clip downloaded again does
  /// not get back a tag the user once took off it.
  Future<void> forgetClips(Iterable<String> urls) => mutex.run(() async {
    final gone = urls.toSet();
    if (gone.isEmpty) return;
    await _drop((url, _) => gone.contains(url));
    final raw = StampedJson.object(
      StampedJson.decode(await store.getString(AutoTagStore.seenKey)),
    );
    if (raw == null || !gone.any(raw.containsKey)) return;
    gone.forEach(raw.remove);
    await _write(AutoTagStore.seenKey, raw);
  });

  /// The user took [id] off [canonicalUrl]: it never comes back there.
  Future<void> reject(String canonicalUrl, String id) => mutex.run(() async {
    final rejected = await _rejections();
    (rejected[canonicalUrl] ??= {})[id] = Stamped(true, _now);
    await _write(AutoTagKeys.rejected, StampedJson.nested(rejected, (v) => v));
    await _drop((url, tag) => url == canonicalUrl && tag == id);
  });

  /// The user approved [id] on [canonicalUrl], and the app wrote it into
  /// the user's own tags: the AI's copy goes, without a rejection.
  Future<void> approved(String canonicalUrl, String id) =>
      mutex.run(() => _drop((url, tag) => url == canonicalUrl && tag == id));

  /// "Remove it from all": the tag leaves the list and every clip.
  Future<void> removeEverywhere(String id) => mutex.run(() async {
    final words = await _words();
    words[id] = Stamped.removed(_now);
    await _writeWords(words);
    await _drop((_, tag) => tag == id);
  });

  /// Renames [id] on every clip at once. The old name stays as another
  /// name of it, so an answer that still uses it lands here. Renamed to
  /// the name of another tag, the two become one.
  Future<void> rename(String id, String name) => mutex.run(() async {
    final clean = autoTagName(name);
    if (clean == null) throw ArgumentError.value(name, 'name');
    final view = await read();
    final word = view.words[id];
    if (word == null) return;
    final words = await _words();
    final now = _now;
    final other = view.named(clean);
    if (other != null && other.id != id) {
      words[other.id] = Stamped(
        AutoTagWord(
          id: other.id,
          name: other.name,
          aliases: {...other.aliases, word.name, ...word.aliases}.toList(),
          starter: other.starter,
        ).toJson(),
        now,
      );
      words[id] = Stamped.removed(now);
      final pairs = await _pairs();
      for (final clip in pairs.values) {
        final s = clip[id];
        if (s == null || s.removed) continue;
        clip[id] = Stamped.removed(now);
        if (clip[other.id] case final o? when !o.removed) continue;
        clip[other.id] = Stamped(s.value!, now);
      }
      await _writePairs(pairs);
    } else {
      words[id] = Stamped(
        AutoTagWord(
          id: id,
          name: clean,
          aliases: {word.name, ...word.aliases}.difference({clean}).toList(),
        ).toJson(),
        now,
      );
    }
    await _writeWords(words);
  });

  /// "Delete them", on turning the AI's tags off; also what "erase
  /// everything AI made" does to them, up to [before]. Only the AI's tags
  /// and their list go: the user's own tags are another key, and the
  /// user's rejections stay so a tag taken off never returns.
  Future<int> deleteAll({DateTime? before}) => mutex.run(() async {
    final limit = before?.millisecondsSinceEpoch;
    bool goes(Stamped<Object?> s) =>
        !s.removed && (limit == null || s.at <= limit);
    final now = _now;
    final pairs = await _pairs();
    var clips = 0;
    for (final clip in pairs.values) {
      final gone = [
        for (final MapEntry(:key, :value) in clip.entries)
          if (goes(value)) key,
      ];
      for (final id in gone) {
        clip[id] = Stamped.removed(now);
      }
      if (gone.isNotEmpty) clips++;
    }
    final words = await _words();
    for (final MapEntry(:key, :value) in [...words.entries]) {
      if (goes(value)) words[key] = Stamped.removed(now);
    }
    if (pairs.isNotEmpty) await _writePairs(pairs);
    if (words.isNotEmpty) await _writeWords(words);
    await store.remove(AutoTagStore.seenKey);
    return clips;
  });

  Future<void> _drop(bool Function(String url, String id) which) async {
    final pairs = await _pairs();
    final now = _now;
    var changed = false;
    for (final MapEntry(key: url, value: clip) in pairs.entries) {
      for (final MapEntry(key: id, value: s) in [...clip.entries]) {
        if (!s.removed && which(url, id)) {
          clip[id] = Stamped.removed(now);
          changed = true;
        }
      }
    }
    if (changed) await _writePairs(pairs);
  }
}
