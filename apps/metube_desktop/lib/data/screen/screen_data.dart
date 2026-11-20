import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../../di.dart';
import '../ai/privacy_data.dart';
import '../library_data.dart';
import '../shapes/shapes_data.dart';
import 'screen_engine.dart';

/// Screen text on this computer, in `%APPDATA%\MeTube Ember\ai\screen`.
/// Overridden in main; null (tests) means none.
final screenStoreProvider = Provider<ScreenTextStore?>((ref) => null);

/// Where frames are written while a clip is read, in the machine's own
/// folder; overridden in main.
final screenWorkProvider = Provider<Directory?>((ref) => null);

/// One clip's screen text, if it was read.
final screenTextForProvider = FutureProvider.family<ScreenText?, String>(
  (ref, canonicalUrl) async =>
      ref.watch(screenStoreProvider)?.read(canonicalUrl),
);

/// The reading languages Windows has, asked once a session.
final screenLanguagesProvider = FutureProvider<Set<String>>((ref) async {
  final ask = ref.watch(ocrLanguagesProvider);
  return ask == null ? const {} : ask();
});

/// The languages the app reads in, when Windows has them: Arabic for
/// Arabic slides and captions, English for Latin text and code.
const screenReadLanguages = ['ar', 'en'];

/// "Read on-screen text": off by default; on, a clip's screen is read when
/// the user asks for it.
final initialScreenOnProvider = Provider<bool>((ref) => false);

final screenOnProvider = NotifierProvider<ScreenOn, bool>(ScreenOn.new);

class ScreenOn extends Notifier<bool> {
  static const key = 'ember_screen_on';

  @override
  bool build() => ref.read(initialScreenOnProvider);

  Future<void> set(bool on) async {
    state = on;
    final store = ref.read(keyValueStoreProvider);
    await ref.read(prefsMutexProvider).run(() => store.setBool(key, on));
  }
}

/// Why reading a clip's screen did not finish.
enum ScreenFailure { noSource, frames, reader, languages }

enum ScreenPhase { taking, reading, failed }

class ScreenJob {
  const ScreenJob(this.phase, {this.percent = 0, this.failure});

  final ScreenPhase phase;
  final int percent;
  final ScreenFailure? failure;
}

final screenReaderProvider =
    NotifierProvider<ScreenReader, Map<String, ScreenJob>>(ScreenReader.new);

/// Reads clips' screens, one at a time, on request. Frames first (about a
/// third of the time), then the system's readers.
class ScreenReader extends Notifier<Map<String, ScreenJob>> {
  final _waiting = <LibraryItem>[];
  bool _busy = false;
  File? _stop;

  @override
  Map<String, ScreenJob> build() {
    // "Stop all AI" stops the clip under way and the ones waiting.
    ref.listen(aiOffProvider, (_, off) {
      if (!off) return;
      for (final i in [..._waiting]) {
        cancel(i.canonicalUrl);
      }
      final stop = _stop;
      if (stop != null && !stop.existsSync()) stop.createSync(recursive: true);
    });
    return const {};
  }

  Future<void> read(LibraryItem item) async {
    if (ref.read(aiOffProvider)) return;
    final url = item.canonicalUrl;
    if (state[url]?.phase case ScreenPhase.taking || ScreenPhase.reading) {
      return;
    }
    _waiting.add(item);
    _set(url, const ScreenJob(ScreenPhase.taking));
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

  /// Stops the clip under way, or takes a waiting one off.
  void cancel(String canonicalUrl) {
    _waiting.removeWhere((i) => i.canonicalUrl == canonicalUrl);
    final job = state[canonicalUrl];
    if (job?.phase == ScreenPhase.failed || job == null) {
      _clear(canonicalUrl);
      return;
    }
    final stop = _stop;
    if (stop != null && !stop.existsSync()) stop.createSync(recursive: true);
  }

  Future<void> _run(LibraryItem item) async {
    final url = item.canonicalUrl;
    final take = ref.read(frameTakerProvider);
    final ocr = ref.read(screenOcrProvider);
    final store = ref.read(screenStoreProvider);
    final root = ref.read(screenWorkProvider);
    if (take == null || ocr == null || store == null || root == null) {
      return _fail(url, ScreenFailure.reader);
    }
    final source = shapeSourceOf(item, ref.read(apiClientProvider));
    if (source == null) return _fail(url, ScreenFailure.noSource);
    final languages = [
      for (final l in screenReadLanguages)
        if ((await ref.read(screenLanguagesProvider.future)).contains(l)) l,
    ];
    if (languages.isEmpty) return _fail(url, ScreenFailure.languages);

    final work = Directory(
      '${root.path}\\${TranscriptStore.nameFor(url, 'frames').split('.').first}',
    );
    final stop = _stop = File('${work.path}.stop');
    try {
      if (work.existsSync()) await work.delete(recursive: true);
      if (stop.existsSync()) await stop.delete();
      final taken = await take(
        source: source.url,
        headers: source.headers,
        into: work,
        stop: stop,
        // Frames are the first third of the work.
        onProgress: (got, total) => _set(
          url,
          ScreenJob(
            ScreenPhase.taking,
            percent: got * 33 ~/ total.clamp(1, 1 << 30),
          ),
        ),
      );
      if (taken == FrameOutcome.stopped) return _clear(url);
      if (taken == FrameOutcome.failed) return _fail(url, ScreenFailure.frames);
      final pictures = taken == FrameOutcome.noPicture
          ? const <File>[]
          : (work.listSync().whereType<File>().toList()
              ..sort((a, b) => a.path.compareTo(b.path)));
      var lines = const <ScreenLine>[];
      if (pictures.isNotEmpty) {
        _set(url, const ScreenJob(ScreenPhase.reading, percent: 33));
        final raw = await ocr(
          pictures: pictures,
          languages: languages,
          work: work,
          onProgress: (done) => _set(
            url,
            ScreenJob(
              ScreenPhase.reading,
              percent: 33 + done * 67 ~/ pictures.length,
            ),
          ),
        );
        if (stop.existsSync()) return _clear(url);
        final frames = raw == null ? null : ScreenFrame.parse(raw, _timeOf);
        if (frames == null) return _fail(url, ScreenFailure.reader);
        lines = collectScreenLines(frames);
      }
      await store.write(
        ScreenText(
          canonicalUrl: url,
          readAt: DateTime.now().toUtc(),
          lines: lines,
        ),
      );
      ref.invalidate(screenTextForProvider(url));
      _clear(url);
    } finally {
      _stop = null;
      for (final f in [work, stop]) {
        try {
          if (f.existsSync()) await f.delete(recursive: true);
        } on FileSystemException {
          // Cleared on the next read of this clip.
        }
      }
    }
  }

  /// A frame's second, from its file name in milliseconds.
  static Duration _timeOf(String path) {
    final name = path.split(RegExp(r'[\\/]')).last.split('.').first;
    return Duration(milliseconds: int.tryParse(name) ?? 0);
  }

  void _set(String url, ScreenJob job) => state = {...state, url: job};

  void _clear(String url) => state = {...state}..remove(url);

  void _fail(String url, ScreenFailure failure) =>
      _set(url, ScreenJob(ScreenPhase.failed, failure: failure));
}

/// Read in main.
Future<bool> readScreenOn(KeyValueStore store) async =>
    await store.getBool(ScreenOn.key) ?? false;
