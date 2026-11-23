import 'dart:async';
import 'dart:math' show min;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import '../../di.dart';
import '../library_data.dart';
import 'auto_tag_work.dart';
import 'auto_tags_data.dart';

export 'auto_tag_work.dart';
import 'provider_data.dart';

final autoTagWorkProvider = NotifierProvider<AutoTagWorker, AutoTagWork>(
  AutoTagWorker.new,
);

/// **The AI's tagging on this computer**: the whole library when they are
/// turned on, every new clip after that, and one clip when asked. Ember
/// alone tags the library; the phone receives the tags by sync.
class AutoTagWorker extends Notifier<AutoTagWork> {
  /// Set once the whole library was tagged: from then on, a clip found
  /// untagged at start-up is a new one.
  static const libraryDoneKey = 'ember_auto_tags_library_done';

  /// Automatic tagging today: `<day>|<count>`, the user's own day.
  static const todayKey = 'ember_auto_tags_today';

  /// Clips read from disk and sent in one go by the library run: about one
  /// request's worth, so the bar moves with each answer.
  static const _part = 25;

  AiCancel? _cancel;
  final _waiting = <AutoTagClip>[];

  @override
  AutoTagWork build() {
    ref.onDispose(() => _cancel?.cancel());
    // Stopping all AI, or turning the tags off, stops a run at once.
    ref.listen(autoTagModelProvider, (_, model) {
      if (model == null) _cancel?.cancel();
    });
    return const AutoTagWork();
  }

  List<LibraryItem> get _items =>
      ref.read(libraryItemsProvider).valueOrNull ?? const [];

  Future<List<AutoTagClip>> _clips(Iterable<LibraryItem> items) async => [
    for (final i in items) await autoTagClipOf(ref, i),
  ];

  /// The list first, when there is none: round one reads the library's
  /// titles once, and titles alone, so nothing is read from disk for it.
  Future<void> _ensureWords(AutoTagger tagger) async {
    final view = await ref.read(autoTagStoreProvider).read();
    if (view.words.isNotEmpty) return;
    await tagger.vocabulary(
      sample: [for (final i in _items) autoTagTitleOf(i)],
      userTags: autoTagSeedTags(ref, _items),
      cancel: _cancel,
    );
  }

  /// What tagging the library is expected to take, and how many private
  /// clips stay out of it, for the dialog before it starts.
  ///
  /// Counted as if every clip had a full piece of text: reading each clip's
  /// card and transcript first took longer than the dialog can wait on a
  /// library of a thousand clips, and an estimate a little high is the
  /// honest side to err on.
  Future<({AutoTagEstimate estimate, int private})?> estimate() async {
    final tagger = await autoTaggerFor(ref);
    if (tagger == null) return null;
    final provider = tagger.provider;
    final open = <AutoTagClip>[];
    var private = 0;
    final piece = 'x' * autoTagTextChars;
    for (final i in _items) {
      final c = autoTagTitleOf(i, text: piece);
      if (!provider.endpoint.local && await provider.keepsHome(c.ref)) {
        private++;
      } else {
        open.add(c);
      }
    }
    return (estimate: await tagger.estimate(open), private: private);
  }

  /// Tags the whole library, resuming where a pause left it.
  Future<void> tagLibrary() async {
    if (state.running) return;
    final tagger = await autoTaggerFor(ref);
    if (tagger == null) return;
    _cancel = AiCancel();
    state = state.copyWith(
      running: true,
      paused: false,
      clearFailure: true,
      done: 0,
      total: 0,
    );
    try {
      await _ensureWords(tagger);
      final seen = await ref.read(autoTagStoreProvider).seen();
      // A clip tagged from its text is done, known from the store alone.
      final open = [
        for (final i in _items)
          if (seen[i.canonicalUrl] != AutoTagBasis.text) i,
      ];
      state = state.copyWith(total: open.length);
      var run = const AutoTagRun();
      // Read and sent a part at a time: reading every clip's card and
      // transcript before the first request left the bar at nought for
      // minutes on a library of a thousand.
      for (var at = 0; at < open.length; at += _part) {
        if (_cancel?.isCancelled ?? false) {
          throw AiFailure(AiFailureKind.cancelled);
        }
        final part = open.sublist(at, min(at + _part, open.length));
        run += await tagger.tag(await _clips(part), cancel: _cancel);
        state = state.copyWith(done: at + part.length);
        // Shown as it goes; synced once, at the end.
        ref.invalidate(autoTagViewProvider);
      }
      await ref.read(keyValueStoreProvider).setBool(libraryDoneKey, true);
      state = state.copyWith(running: false, last: run);
    } on AiFailure catch (f) {
      final stopped = f.kind == AiFailureKind.cancelled;
      state = state.copyWith(
        running: false,
        paused: stopped,
        failure: stopped ? null : f,
      );
    } finally {
      autoTagsChanged(ref);
    }
  }

  /// Stops the run; what was tagged stays.
  void pause() => _cancel?.cancel();

  /// Five clips not yet tagged, tagged now, with what it really cost and
  /// what the rest is expected to: seen before the whole library is paid
  /// for.
  Future<TryFive?> tryFive() async {
    final tagger = await autoTaggerFor(ref);
    if (tagger == null) return null;
    _cancel = AiCancel();
    final seen = await ref.read(autoTagStoreProvider).seen();
    final fresh = [
      for (final i in _items)
        if (!seen.containsKey(i.canonicalUrl)) i,
    ];
    final step = fresh.length <= 5 ? 1 : fresh.length ~/ 5;
    final five = [
      for (var i = 0; i < fresh.length && i ~/ step < 5; i += step) fresh[i],
    ];
    // Only the five are read from disk: the list needs titles alone, and
    // the rest is estimated as the dialog before it is.
    await _ensureWords(tagger);
    await tagger.tag(await _clips(five), cancel: _cancel);
    final view = await ref.read(autoTagStoreProvider).read();
    autoTagsChanged(ref);
    final rest = await estimate();
    return (
      clips: [for (final i in five) (i, view.of(i.canonicalUrl))],
      spent: tagger.spent,
      rest: rest?.estimate ?? await tagger.estimate(const []),
    );
  }

  /// "Tag this clip" and "tag this clip again", by the user's own click:
  /// outside the daily cap.
  Future<void> tagOne(LibraryItem item) async {
    final url = item.canonicalUrl;
    if (state.busy.contains(url)) return;
    final tagger = await autoTaggerFor(ref);
    if (tagger == null) return;
    state = state.copyWith(busy: {...state.busy, url}, clearFailure: true);
    try {
      await ref.read(autoTagStoreProvider).forgetSeen([url]);
      await _ensureWords(tagger);
      await tagger.tag([await autoTagClipOf(ref, item)], allowNew: true);
    } on AiFailure catch (f) {
      if (f.kind != AiFailureKind.cancelled) {
        state = state.copyWith(failure: f);
      }
    } finally {
      state = state.copyWith(busy: {...state.busy}..remove(url));
      autoTagsChanged(ref);
    }
  }

  /// New clips, each tagged once it arrives, up to the day's cap; the rest
  /// wait for [approveWaiting] or the next day. Only what would be sent
  /// takes a place under the cap: a clip tagged before, from its text or
  /// from a title it still only has, does not.
  Future<void> tagNew(List<LibraryItem> items) async {
    if (items.isEmpty || state.running) return;
    if (!(await ref.read(autoTagsOnProvider.future))) return;
    if (await ref.read(keyValueStoreProvider).getBool(libraryDoneKey) != true) {
      return;
    }
    final seen = await ref.read(autoTagStoreProvider).seen();
    final now = <AutoTagClip>[];
    // A clip tagged from its text is read no further: at start-up that is
    // nearly the whole library.
    final open = [
      for (final i in items)
        if (seen[i.canonicalUrl] != AutoTagBasis.text) i,
    ];
    for (final clip in await _clips(open)) {
      final was = seen[clip.canonicalUrl];
      if (was == AutoTagBasis.text) continue;
      if (was == AutoTagBasis.title && clip.basis == AutoTagBasis.title) {
        continue;
      }
      (await _takeSlot()) ? now.add(clip) : _waiting.add(clip);
    }
    state = state.copyWith(waiting: _waiting.length);
    await _tagQuietly(now);
  }

  /// The user's yes to the clips past today's cap.
  Future<void> approveWaiting() async {
    final clips = [..._waiting];
    _waiting.clear();
    state = state.copyWith(waiting: 0);
    await _tagQuietly(clips);
  }

  Future<void> _tagQuietly(List<AutoTagClip> clips) async {
    if (clips.isEmpty) return;
    final tagger = await autoTaggerFor(ref);
    if (tagger == null) return;
    try {
      await tagger.tag(clips, allowNew: true);
    } on AiFailure catch (f) {
      if (f.kind != AiFailureKind.cancelled) {
        state = state.copyWith(failure: f);
      }
    } on StateError {
      // No list yet: the library run makes one first.
    } finally {
      autoTagsChanged(ref);
    }
  }

  /// One more automatic clip today, unless the cap is reached. A provider
  /// at home has none: it costs nothing.
  Future<bool> _takeSlot() async {
    final cap = await ref.read(aiProviderStoreProvider).autoPerDay();
    if (cap == null) return true;
    final kv = ref.read(keyValueStoreProvider);
    return ref.read(prefsMutexProvider).run(() async {
      final t = DateTime.now();
      final day = '${t.year}-${t.month}-${t.day}';
      final parts = (await kv.getString(todayKey))?.split('|');
      var count = parts != null && parts.first == day
          ? int.tryParse(parts.last) ?? 0
          : 0;
      if (count >= cap) return false;
      count++;
      await kv.setString(todayKey, '$day|$count');
      return true;
    });
  }
}

/// Watched by the shell: each clip that arrives while the app is open is
/// tagged once the library was, and at start-up the clips that came while
/// it was closed, and those tagged from a title that now have text.
final autoTagNewClipsProvider = Provider<void>((ref) {
  Set<String>? known;
  ref.listen<AsyncValue<List<LibraryItem>>>(libraryItemsProvider, (_, next) {
    final items = next.valueOrNull;
    if (items == null) return;
    final before = known;
    known = {for (final i in items) i.canonicalUrl};
    unawaited(() async {
      if (before != null) {
        await ref.read(autoTagWorkProvider.notifier).tagNew([
          for (final i in items)
            if (!before.contains(i.canonicalUrl)) i,
        ]);
        return;
      }
      await ref.read(autoTagWorkProvider.notifier).tagNew(items);
    }());
  }, fireImmediately: true);
});
