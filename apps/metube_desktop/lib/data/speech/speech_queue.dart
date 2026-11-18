import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';

import '../../di.dart';
import '../library_data.dart';
import '../shapes/shapes_data.dart';
import '../transcripts_data.dart';
import 'speech_clip.dart';
import 'speech_engine.dart';
import 'speech_files.dart';
import 'speech_settings.dart';
import 'speech_task.dart';

/// The engine and models on disk; null until main names the folder.
final speechFilesProvider = Provider<SpeechFiles?>((ref) {
  final folder = ref.watch(speechFolderProvider);
  return folder == null ? null : SpeechFiles(folder);
});

/// Restored in main from the last session.
final initialSpeechQueueProvider = Provider<SpeechQueueState>(
  (ref) => const SpeechQueueState(),
);

final speechQueueProvider = NotifierProvider<SpeechQueue, SpeechQueueState>(
  SpeechQueue.new,
);

/// Playback really under way: playing, and neither loading nor waiting
/// for data. The same test the captions use.
bool playerRunning(MTPlayerState s) =>
    s.playing &&
    s.phase != MediaPlaybackState.buffering &&
    s.phase != MediaPlaybackState.loading;

/// Clips waiting for their speech to be written down, one at a time.
///
/// It runs only while the app is open, at a lower priority, and **steps
/// aside for playback**: no clip starts while one plays, and the engine is
/// frozen while the user watches, then goes on from where it stood. No
/// overnight schedule and nothing that keeps the computer awake.
class SpeechQueue extends Notifier<SpeechQueueState> {
  static const tasksKey = 'ember_speech_queue';
  static const silentKey = 'ember_speech_silent';
  static const pausedKey = 'ember_speech_paused';

  /// Enough to remember every clip of a large library found silent.
  static const _silentCap = 2000;

  /// Sound that fails to be read this many times in a row means the
  /// server is likely away; the rest wait rather than fail one by one.
  static const _audioFailuresBeforeRest = 3;

  SpeechClip? _current;
  bool _pumping = false;

  @override
  SpeechQueueState build() {
    // Turned off, the clip under way stops and waits again; turned on,
    // the queue goes on.
    ref.listen(speechSettingsProvider.select((s) => s.on), (_, on) {
      if (on) {
        unawaited(pump());
      } else {
        _current?.stop();
      }
    });
    ref.onDispose(() => _current?.stop());
    final restored = ref.read(initialSpeechQueueProvider);
    if (restored.tasks.isNotEmpty) Future.microtask(pump);
    return restored;
  }

  /// Queues [item]. Asked by the user, so a clip found silent before or
  /// one that failed is tried again.
  Future<void> add(LibraryItem item) async {
    final url = item.canonicalUrl;
    final tasks = [
      for (final t in state.tasks)
        if (t.canonicalUrl != url || t.phase == SpeechTaskPhase.running) t,
    ];
    if (!tasks.any((t) => t.canonicalUrl == url)) {
      tasks.add(SpeechTask(canonicalUrl: url, title: item.title));
    }
    await _save(
      state.copyWith(tasks: tasks, silent: {...state.silent}..remove(url)),
    );
    unawaited(pump());
  }

  /// Takes [canonicalUrl] off the queue; a run under way is stopped and
  /// leaves no partial text.
  Future<void> cancel(String canonicalUrl) async {
    final task = state.taskOf(canonicalUrl);
    if (task == null) return;
    if (task.phase == SpeechTaskPhase.running) {
      _current?.stop();
      return;
    }
    await _drop(canonicalUrl);
  }

  Future<void> retry(String canonicalUrl) async {
    await _setTask(
      canonicalUrl,
      (t) => t.copyWith(phase: SpeechTaskPhase.waiting),
    );
    unawaited(pump());
  }

  /// Pausing also stops the clip under way, which waits again at the
  /// head of the queue and starts over when the queue goes on.
  Future<void> setPaused(bool paused) async {
    await _save(state.copyWith(paused: paused));
    if (paused) {
      _current?.stop();
    } else {
      unawaited(pump());
    }
  }

  /// Runs the waiting clips, one after another, until none is left or
  /// something every clip needs is missing.
  Future<void> pump() async {
    if (_pumping) return;
    _pumping = true;
    var audioFailures = 0;
    try {
      while (true) {
        if (state.paused || !ref.read(speechSettingsProvider).on) return;
        final files = ref.read(speechFilesProvider);
        final extract = ref.read(audioExtractorProvider);
        final start = ref.read(speechRunStarterProvider);
        if (files == null || extract == null || start == null) return;
        final next = state.tasks
            .where((t) => t.phase == SpeechTaskPhase.waiting)
            .firstOrNull;
        if (next == null) return;
        await _playbackQuiet();
        final result = await _runOne(next, files, extract, start);
        if (result case SpeechFailed(failure: final f)) {
          if (f == SpeechFailure.engine || f == SpeechFailure.model) return;
          if (f == SpeechFailure.audio &&
              ++audioFailures >= _audioFailuresBeforeRest) {
            return;
          }
        } else {
          audioFailures = 0;
        }
      }
    } finally {
      _pumping = false;
    }
  }

  Future<SpeechResult?> _runOne(
    SpeechTask task,
    SpeechFiles files,
    AudioExtractor extract,
    SpeechRunStarter start,
  ) async {
    final url = task.canonicalUrl;
    final items = await ref.read(libraryItemsProvider.future);
    final item = items.where((i) => i.canonicalUrl == url).firstOrNull;
    if (item == null) {
      // Deleted while it waited: nothing to transcribe.
      await _drop(url);
      return null;
    }
    final source = shapeSourceOf(item, ref.read(apiClientProvider));
    if (source == null) {
      await _fail(url, SpeechFailure.noSource);
      return const SpeechFailed(SpeechFailure.noSource);
    }
    final settings = ref.read(speechSettingsProvider);
    final clip = _current = SpeechClip(
      files: files,
      extract: extract,
      start: start,
      model: settings.model,
      canonicalUrl: url,
      source: source,
      expected: item.duration,
    );
    final player = ref.read(playerProvider);
    clip.hold(playerRunning(player.state));
    final watch = player.states.listen((s) => clip.hold(playerRunning(s)));
    await _setTask(
      url,
      (t) => t.copyWith(phase: SpeechTaskPhase.running, percent: 0),
    );
    try {
      final result = await clip.run(
        onProgress: (p) => _setTask(url, (t) => t.copyWith(percent: p)),
      );
      switch (result) {
        case SpeechHeard(:final transcript, :final audio, :final took):
          final store = ref.read(transcriptStoreProvider);
          if (store != null) {
            await keepTranscript(ref, store, transcript, fetched: true);
          }
          ref.invalidate(transcriptForProvider);
          ref.invalidate(transcriptLanguagesProvider(url));
          await ref
              .read(speechSettingsProvider.notifier)
              .measured(settings.model, audio: audio, took: took);
          await _drop(url);
        case SpeechSilent():
          final silent = [...state.silent, url];
          final keep = silent.length > _silentCap
              ? silent.sublist(silent.length - _silentCap)
              : silent;
          await _save(
            state.copyWith(
              tasks: [
                for (final t in state.tasks)
                  if (t.canonicalUrl != url) t,
              ],
              silent: keep.toSet(),
            ),
          );
        case SpeechFailed(:final failure):
          await _fail(url, failure);
        case SpeechStopped()
            when state.paused || !ref.read(speechSettingsProvider).on:
          await _setTask(
            url,
            (t) => t.copyWith(phase: SpeechTaskPhase.waiting),
          );
        case SpeechStopped():
          await _drop(url);
      }
      return result;
    } finally {
      await watch.cancel();
      _current = null;
    }
  }

  /// Waits until nothing plays, so a clip never starts under a film.
  Future<void> _playbackQuiet() async {
    final player = ref.read(playerProvider);
    if (!playerRunning(player.state)) return;
    await player.states.firstWhere((s) => !playerRunning(s));
  }

  Future<void> _fail(String url, SpeechFailure failure) => _setTask(
    url,
    (t) => t.copyWith(phase: SpeechTaskPhase.failed, failure: failure),
  );

  Future<void> _drop(String url) => _save(
    state.copyWith(
      tasks: [
        for (final t in state.tasks)
          if (t.canonicalUrl != url) t,
      ],
    ),
  );

  Future<void> _setTask(String url, SpeechTask Function(SpeechTask) change) =>
      _save(
        state.copyWith(
          tasks: [
            for (final t in state.tasks) t.canonicalUrl == url ? change(t) : t,
          ],
        ),
      );

  Future<void> _save(SpeechQueueState next) async {
    final before = state;
    state = next;
    final tasks = SpeechTask.encodeAll(next.tasks);
    // Progress alone changes nothing that is kept.
    if (tasks == SpeechTask.encodeAll(before.tasks) &&
        before.silent.length == next.silent.length &&
        before.paused == next.paused) {
      return;
    }
    final store = ref.read(keyValueStoreProvider);
    await ref.read(prefsMutexProvider).run(() async {
      await store.setString(tasksKey, tasks);
      await store.setStringList(silentKey, [...next.silent]);
      await store.setBool(pausedKey, next.paused);
    });
  }

  /// The queue as the last session left it, read in main.
  static Future<SpeechQueueState> read(KeyValueStore store) async =>
      SpeechQueueState(
        tasks: SpeechTask.decodeAll(await store.getString(tasksKey)),
        silent: {...?await store.getStringList(silentKey)},
        paused: await store.getBool(pausedKey) ?? false,
      );
}
