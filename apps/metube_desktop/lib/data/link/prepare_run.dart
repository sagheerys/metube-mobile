import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';

import '../library_data.dart';
import '../screen/screen_data.dart';
import '../screen/screen_engine.dart';
import '../shapes/shapes_data.dart';
import '../speech/speech_queue.dart';
import '../speech/speech_settings.dart';
import '../speech/speech_setup.dart';
import '../speech/speech_task.dart';
import '../transcripts_data.dart';
import 'frame_sheets.dart';
import 'style_run.dart';

/// Prepares one clip for an assistant: its frames first (quick, and the
/// assistant can look at them while the rest goes on), then what is
/// written on its screen, then its speech when it has no transcript.
///
/// Each kind of text goes through the app's own queue, the one the user
/// sees and can stop, and lands in the library like any other: preparing
/// only asks for it. Returns the finished status; [report] gets every step
/// on the way, and [stopped] is asked between steps.
Future<PrepareStatus> runPrepare(
  Ref ref, {
  required PrepareStatus status,
  required LibraryItem item,
  required PrepareFiles files,
  required File stop,
  required void Function(PrepareStatus) report,
  required DateTime Function() clock,
}) async {
  var s = status.copyWith(state: PrepareState.working);
  void update(PrepareStatus next) => report(s = next);
  bool halted() => stop.existsSync();
  PrepareStatus failed(PrepareFailure f) =>
      s.copyWith(state: PrepareState.failed, failure: f);

  final source = shapeSourceOf(item, ref.read(apiClientProvider));
  final take = ref.read(frameTakerProvider);
  if (source == null) return failed(PrepareFailure.noSource);
  if (take == null) return failed(PrepareFailure.frames);

  // Frames: taking them is the first half of the step, choosing and
  // writing them the second, so its share keeps rising to the end. A clip
  // asked again for its style keeps the frames it has.
  update(s.copyWith(step: PrepareStep.frames, percent: 0));
  final raw = Directory('${files.folderOf(status.clip).path}\\raw');
  if (status.frames.isEmpty) {
    try {
      if (raw.existsSync()) await raw.delete(recursive: true);
      final outcome = await take(
        source: source.url,
        headers: source.headers,
        into: raw,
        stop: stop,
        spacing: FrameSpacing.assistant,
        onProgress: (got, total) =>
            update(s.copyWith(percent: got * 50 ~/ total.clamp(1, 1 << 30))),
      );
      switch (outcome) {
        case FrameOutcome.stopped:
          return failed(PrepareFailure.stopped);
        case FrameOutcome.failed:
          return failed(PrepareFailure.frames);
        case FrameOutcome.noPicture:
          update(s.copyWith(expiresAt: clock().add(PrepareLimits.frameLife)));
        case FrameOutcome.done:
          final made = await composeFrames(
            raw: raw,
            files: files,
            clip: status.clip,
            onProgress: (p) => update(s.copyWith(percent: 50 + p ~/ 2)),
          );
          update(
            s.copyWith(
              frames: made.frames,
              sheets: made.sheets,
              expiresAt: clock().add(PrepareLimits.frameLife),
            ),
          );
      }
    } finally {
      if (raw.existsSync()) await raw.delete(recursive: true);
    }
  }
  if (halted()) return failed(PrepareFailure.stopped);

  update(s.copyWith(step: PrepareStep.screen, percent: 0));
  final screen = await _screenPart(
    ref,
    item,
    (p) => update(s.copyWith(percent: p)),
  );
  update(s.copyWith(screen: screen));
  if (halted()) return failed(PrepareFailure.stopped);

  update(s.copyWith(step: PrepareStep.speech, percent: 0));
  final speech = await _speechPart(
    ref,
    item,
    (p) => update(s.copyWith(percent: p)),
  );
  if (halted()) return failed(PrepareFailure.stopped);
  update(s.copyWith(speech: speech));

  if (s.styleAsked) {
    update(s.copyWith(step: PrepareStep.style, percent: 0));
    final style = await runStyle(
      ref,
      item: item,
      status: s,
      files: files,
      source: source,
      stop: stop,
      progress: (p) => update(s.copyWith(percent: p)),
    );
    if (halted()) return failed(PrepareFailure.stopped);
    update(s.copyWith(style: style));
  }
  return s.copyWith(
    state: PrepareState.ready,
    percent: 100,
    preparedAt: clock(),
  );
}

/// Stops the parts of [canonicalUrl] that run in the app's own queues.
void stopPrepareParts(Ref ref, String canonicalUrl) {
  ref.read(screenReaderProvider.notifier).cancel(canonicalUrl);
  final task = ref.read(speechQueueProvider).taskOf(canonicalUrl);
  if (task != null) {
    unawaited(ref.read(speechQueueProvider.notifier).cancel(canonicalUrl));
  }
}

Future<PreparePart> _screenPart(
  Ref ref,
  LibraryItem item,
  void Function(int) progress,
) async {
  final url = item.canonicalUrl;
  final store = ref.read(screenStoreProvider);
  if (store == null) return PreparePart.off;
  if (await store.read(url) != null) return PreparePart.had;
  if (!ref.read(screenOnProvider)) return PreparePart.off;
  final done = Completer<bool>();
  final watch = ref.listen(screenReaderProvider, (_, jobs) {
    final job = jobs[url];
    if (done.isCompleted) return;
    if (job == null) {
      done.complete(true);
    } else if (job.phase == ScreenPhase.failed) {
      done.complete(false);
    } else {
      progress(job.percent);
    }
  });
  try {
    unawaited(ref.read(screenReaderProvider.notifier).read(item));
    if (!await done.future) return PreparePart.failed;
  } finally {
    watch.close();
  }
  final text = await store.read(url);
  if (text == null) return PreparePart.failed;
  return text.isEmpty ? PreparePart.none : PreparePart.done;
}

Future<PreparePart> _speechPart(
  Ref ref,
  LibraryItem item,
  void Function(int) progress,
) async {
  final url = item.canonicalUrl;
  final store = ref.read(transcriptStoreProvider);
  if (store == null) return PreparePart.off;
  if ((await store.readFor(url)).isNotEmpty) return PreparePart.had;
  // Subtitles the server saved beside the file count as a transcript, and
  // are kept by reading them.
  final found = await ref.read(
    transcriptForProvider((
      canonicalUrl: url,
      serverFilename: item.serverFilename,
    )).future,
  );
  if (found != null) return PreparePart.server;
  final settings = ref.read(speechSettingsProvider);
  final queue = ref.read(speechQueueProvider);
  if (!settings.on ||
      queue.paused ||
      !ref.read(speechModelsHereProvider).contains(settings.model)) {
    return PreparePart.off;
  }
  final done = Completer<void>();
  final watch = ref.listen<SpeechQueueState>(speechQueueProvider, (_, q) {
    final task = q.taskOf(url);
    if (done.isCompleted) return;
    if (task == null || task.phase == SpeechTaskPhase.failed) {
      done.complete();
    } else if (task.percent case final p?) {
      progress(p);
    }
  });
  try {
    await ref.read(speechQueueProvider.notifier).add(item);
    await done.future;
  } finally {
    watch.close();
  }
  if ((await store.readFor(url)).isNotEmpty) return PreparePart.done;
  return ref.read(speechQueueProvider).silent.contains(url)
      ? PreparePart.none
      : PreparePart.failed;
}
