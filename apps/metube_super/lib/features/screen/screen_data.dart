import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import 'screen_port.dart';
import 'screen_send.dart' show screenSeeingMakerProvider;

export 'screen_port.dart' show ScreenFailure;

/// Where screen text is kept, under the app's `ai/` folder; overridden in
/// main. Null (tests) keeps none.
final screenStoreProvider = Provider<ScreenTextStore?>((ref) => null);

/// The phone's frame taker and reader; overridden in tests.
final screenReaderPortProvider = Provider<ScreenReaderPort>(
  (ref) => ChannelScreenReader(),
);

/// What was read off a clip's screen, or null when it never was.
final screenTextForProvider = FutureProvider.family<ScreenText?, String>(
  (ref, canonicalUrl) async =>
      ref.watch(screenStoreProvider)?.read(canonicalUrl),
);

/// The screen text a clip's summary and questions go with: what this
/// phone read, when anything was read. As on the computer, a summary is
/// made from what was said and what was shown together.
final summaryScreenForProvider = FutureProvider.family<ScreenText?, String>((
  ref,
  canonicalUrl,
) async {
  final read = await ref.watch(screenTextForProvider(canonicalUrl).future);
  return read == null || read.isEmpty ? null : read;
});

/// What a clip's screen holds worth keeping: its links, commands, skills
/// and prompts.
final screenFindingsProvider = FutureProvider.family<ScreenFindings?, String>((
  ref,
  canonicalUrl,
) async {
  final read = await ref.watch(screenTextForProvider(canonicalUrl).future);
  return read == null ? null : ScreenFindings.of(read);
});

/// "Read on-screen text" on this phone: off until the user turns it on.
final screenOnProvider = AsyncNotifierProvider<ScreenOn, bool>(ScreenOn.new);

class ScreenOn extends AsyncNotifier<bool> {
  static const key = 'ai_screen_on';

  @override
  Future<bool> build() async =>
      await ref.read(keyValueStoreProvider).getBool(key) ?? false;

  Future<void> set(bool on) async {
    await ref.read(keyValueStoreProvider).setBool(key, on);
    state = AsyncData(on);
  }
}

/// A clip's reading as it stands: under way with its share, or failed.
class ScreenJob {
  const ScreenJob({
    this.done = 0,
    this.total = 0,
    this.failure,
    this.sending = false,
    this.sendFailure,
  });

  final int done;
  final int total;
  final ScreenFailure? failure;

  /// The frames are with Gemini, which is reading them.
  final bool sending;

  /// Why Gemini did not read them: refused, out of quota, unreachable.
  final AiFailure? sendFailure;

  bool get failed => failure != null || sendFailure != null;

  /// Before the first frame: the reader itself is still being fetched by
  /// Google Play services on its first use.
  bool get preparing => !failed && !sending && total == 0;
  int get percent => total <= 0 ? 0 : done * 100 ~/ total;
}

final screenJobsProvider = NotifierProvider<ScreenJobs, Map<String, ScreenJob>>(
  ScreenJobs.new,
);

/// Reads clips' screens on this phone, one at a time, on request. Nothing
/// leaves the phone, so "stop all AI" does not hold it, as on the computer.
class ScreenJobs extends Notifier<Map<String, ScreenJob>> {
  final _waiting = <LibraryItem>[];
  bool _busy = false;
  String? _current;

  @override
  Map<String, ScreenJob> build() => const {};

  Future<void> read(LibraryItem item) async {
    final url = item.canonicalUrl;
    if (state[url] case final job? when !job.failed) return;
    _waiting.add(item);
    _set(url, const ScreenJob());
    if (_busy) return;
    _busy = true;
    try {
      while (_waiting.isNotEmpty) {
        await _run(_waiting.removeAt(0));
      }
    } finally {
      _busy = false;
    }
  }

  /// Reads [item]'s screen by sending its frames to Gemini. The frames are
  /// taken on the phone first, then [confirm] is asked with them, how many
  /// and which, and nothing leaves before it says yes. Refused before any
  /// frame is taken for a private clip, "local only" or all AI stopped.
  Future<void> see(
    LibraryItem item,
    Future<bool> Function(List<SeenFrame> frames) confirm,
  ) async {
    final url = item.canonicalUrl;
    if (state[url] case final job? when !job.failed) return;
    final store = ref.read(screenStoreProvider);
    final seeing = await ref.read(screenSeeingMakerProvider)();
    if (store == null || seeing == null) {
      return _fail(url, ScreenFailure.reader);
    }
    final clip = AiClipRef(
      canonicalUrl: url,
      folder: item.topFolder,
      tags: item.tags,
    );
    final source = _sourceOf(item);
    if (source == null) return _fail(url, ScreenFailure.noSource);
    _current = url;
    try {
      await seeing.admit(clip);
      _set(url, const ScreenJob());
      final taken = await ref
          .read(screenReaderPortProvider)
          .pictures(
            path: source.path,
            url: source.url,
            headers: source.headers,
            step: ScreenSampling.step(item.duration ?? Duration.zero),
            most: ScreenSeeing.maxFrames,
            onProgress: (done, total) =>
                _set(url, ScreenJob(done: done, total: total)),
          );
      if (taken.cancelled) return _clear(url);
      if (taken.failure case final why?) return _fail(url, why, taken.detail);
      if (!await confirm(taken.pictures)) return _clear(url);
      _set(url, const ScreenJob(sending: true));
      final lines = await seeing.see(clip: clip, frames: taken.pictures);
      await store.write(
        ScreenText(
          canonicalUrl: url,
          readAt: DateTime.now().toUtc(),
          lines: lines,
          by: 'Gemini',
        ),
      );
      ref.invalidate(screenTextForProvider(url));
      _clear(url);
    } on AiFailure catch (f) {
      _set(url, ScreenJob(sendFailure: f));
      unawaited(
        ref
            .read(loggerProvider)
            .log('screen not sent: ${f.kind.name}', tag: 'screen'),
      );
    } finally {
      _current = null;
    }
  }

  /// Stops the clip under way, takes a waiting one off, or clears a
  /// failure from view.
  Future<void> cancel(String canonicalUrl) async {
    _waiting.removeWhere((i) => i.canonicalUrl == canonicalUrl);
    if (_current == canonicalUrl) {
      await ref.read(screenReaderPortProvider).cancel();
    } else {
      _clear(canonicalUrl);
    }
  }

  Future<void> _run(LibraryItem item) async {
    final url = item.canonicalUrl;
    final store = ref.read(screenStoreProvider);
    if (store == null) return _fail(url, ScreenFailure.reader);
    final source = _sourceOf(item);
    if (source == null) return _fail(url, ScreenFailure.noSource);
    _current = url;
    try {
      final length = item.duration ?? Duration.zero;
      final clock = Stopwatch()..start();
      final read = await ref
          .read(screenReaderPortProvider)
          .read(
            path: source.path,
            url: source.url,
            headers: source.headers,
            step: ScreenSampling.step(length),
            most: ScreenSampling.most,
            onProgress: (done, total) =>
                _set(url, ScreenJob(done: done, total: total)),
          );
      if (read.cancelled) return _clear(url);
      if (read.failure case final why?) return _fail(url, why, read.detail);
      await store.write(
        ScreenText(
          canonicalUrl: url,
          readAt: DateTime.now().toUtc(),
          lines: collectScreenLines(read.frames),
        ),
      );
      ref.invalidate(screenTextForProvider(url));
      _clear(url);
      unawaited(
        ref
            .read(loggerProvider)
            .log(
              'screen read: ${read.frames.length} frames in '
              '${clock.elapsed.inSeconds} s',
              tag: 'screen',
            ),
      );
    } finally {
      _current = null;
    }
  }

  /// The copy on this phone first, else the server's file with its sign-in.
  ({String? path, String? url, Map<String, String> headers})? _sourceOf(
    LibraryItem item,
  ) {
    if (item.localPath case final path?) {
      return (path: path, url: null, headers: const {});
    }
    final name = item.serverFilename;
    final api = ref.read(apiClientProvider);
    if (name == null || api == null) return null;
    try {
      return (
        path: null,
        url: ref.read(playbackResolverProvider).endpoint.buildUrl(name),
        headers: api.streamingHeaders,
      );
    } on UnsafeFilenameException {
      return null;
    }
  }

  void _fail(String url, ScreenFailure why, [String? detail]) {
    _set(url, ScreenJob(failure: why));
    final said = detail == null ? '' : ' ($detail)';
    unawaited(
      ref
          .read(loggerProvider)
          .log('screen not read: ${why.name}$said', tag: 'screen'),
    );
  }

  void _set(String url, ScreenJob job) => state = {...state, url: job};

  void _clear(String url) => state = {...state}..remove(url);
}
