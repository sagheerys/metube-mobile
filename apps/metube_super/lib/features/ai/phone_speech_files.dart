import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart' show speechVoiceModel;
import 'package:mt_core/mt_core.dart';
import 'package:path_provider/path_provider.dart';

import '../../di.dart';
import 'phone_speech.dart';

/// The phone's speech model: English only, chosen by measurement on a
/// Galaxy S22 against Gemini's text of the same clips (2026-11-24). It
/// hears a clip in about a third of its length and differs from Gemini
/// in 4 to 5.5 words in a hundred; the next size up was three times the
/// size, slower than the clip itself, and the smaller one made more
/// mistakes for little time saved.
const phoneSpeechModel = (
  id: 'base.en-q5_1',
  name: 'ggml-base.en-q5_1.bin',
  file: PinnedFile(
    url:
        'https://huggingface.co/ggerganov/whisper.cpp/resolve/'
        '5359861c739e955e79d9a303bcbc70fb988958b1/ggml-base.en-q5_1.bin',
    size: 59721011,
    sha256: '4baf70dd0d7c4247ba2b81fafd9c01005ac77c2f9ef064e00dcf195d0e2fdd2f',
  ),
);

/// The time a clip takes, as a multiple of its length: the slower end of
/// what the S22 measured (0.24 to 0.38), since most phones are slower.
const phoneSpeechPace = 0.4;

/// The bytes fetched when hearing on the phone is turned on.
final phoneSpeechBytes =
    phoneSpeechModel.file.size + speechVoiceModel.file.size;

/// Where the model is kept: the app's own folder, which an update keeps
/// and uninstalling removes. Overridden in tests.
final phoneSpeechFolderProvider = FutureProvider<Directory>(
  (ref) async =>
      Directory('${(await getApplicationSupportDirectory()).path}/speech'),
);

/// Overridden in tests, which fetch nothing.
final phoneSpeechDownloaderProvider = Provider<PinnedDownloader>(
  (ref) => PinnedDownloader(),
);

/// The model files on disk.
class PhoneSpeechFiles {
  PhoneSpeechFiles(this.root, {PinnedDownloader? downloader})
    : _downloader = downloader ?? PinnedDownloader();

  final Directory root;
  final PinnedDownloader _downloader;

  File get model => File('${root.path}/${phoneSpeechModel.name}');
  File get voice => File('${root.path}/${speechVoiceModel.name}');

  /// Both in place at their pinned sizes; their fingerprints were checked
  /// when they arrived.
  bool get present =>
      _sized(model, phoneSpeechModel.file.size) &&
      _sized(voice, speechVoiceModel.file.size);

  static bool _sized(File f, int size) =>
      f.existsSync() && f.lengthSync() == size;

  /// Fetches both, [onProgress] getting the bytes against all of them.
  Future<void> install({
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancel,
  }) async {
    final voiceSize = speechVoiceModel.file.size;
    await _downloader.download(
      speechVoiceModel.file,
      voice.path,
      onProgress: (got, _) => onProgress?.call(got, phoneSpeechBytes),
      cancel: cancel,
    );
    await _downloader.download(
      phoneSpeechModel.file,
      model.path,
      onProgress: (got, _) =>
          onProgress?.call(voiceSize + got, phoneSpeechBytes),
      cancel: cancel,
    );
  }

  Future<void> remove() async {
    if (root.existsSync()) await root.delete(recursive: true);
  }
}

/// Hearing on the phone: off, its model being fetched, ready, or the last
/// fetch failed and why.
sealed class PhoneSpeechState {
  const PhoneSpeechState();
}

class PhoneSpeechOff extends PhoneSpeechState {
  const PhoneSpeechOff({this.failed});

  /// Why the last fetch ended without the model; null when it was never
  /// tried or was stopped.
  final PinnedDownloadFailure? failed;
}

class PhoneSpeechFetching extends PhoneSpeechState {
  const PhoneSpeechFetching(this.received, this.total);

  final int received;
  final int total;

  int get percent => total == 0 ? 0 : received * 100 ~/ total;
}

class PhoneSpeechReady extends PhoneSpeechState {
  const PhoneSpeechReady(this.files);

  final PhoneSpeechFiles files;
}

final phoneSpeechProvider =
    AsyncNotifierProvider<PhoneSpeech, PhoneSpeechState>(PhoneSpeech.new);

/// On exactly when the model is on disk, so there is no setting to fall
/// out of step with it: turning off deletes the model, and a fetch cut
/// short leaves it off.
class PhoneSpeech extends AsyncNotifier<PhoneSpeechState> {
  DownloadCancelToken? _cancel;
  Future<void>? _fetching;

  Future<PhoneSpeechFiles> _files() async => PhoneSpeechFiles(
    await ref.read(phoneSpeechFolderProvider.future),
    downloader: ref.read(phoneSpeechDownloaderProvider),
  );

  @override
  Future<PhoneSpeechState> build() async {
    // No phone engine means nothing to look for; and a folder the platform
    // cannot name leaves the feature off rather than holding up the sheet.
    if (ref.read(phoneSpeechEngineProvider) == null) {
      return const PhoneSpeechOff();
    }
    try {
      final files = await _files();
      return files.present ? PhoneSpeechReady(files) : const PhoneSpeechOff();
    } on Exception {
      return const PhoneSpeechOff();
    }
  }

  /// Fetches the model; the state follows the bytes.
  Future<void> turnOn() async {
    if (state.valueOrNull case PhoneSpeechFetching() || PhoneSpeechReady()) {
      return;
    }
    final cancel = _cancel = DownloadCancelToken();
    final files = await _files();
    state = AsyncData(PhoneSpeechFetching(0, phoneSpeechBytes));
    final done = Completer<void>();
    _fetching = done.future;
    try {
      await files.install(
        cancel: cancel,
        onProgress: (got, total) {
          final next = PhoneSpeechFetching(got, total);
          // A whole percent at a time: chunks arrive by the thousand.
          final now = state.valueOrNull;
          final same =
              now is PhoneSpeechFetching && now.percent == next.percent;
          if (_cancel == cancel && !same) {
            state = AsyncData(next);
          }
        },
      );
      state = AsyncData(PhoneSpeechReady(files));
    } on PinnedDownloadCancelled {
      state = const AsyncData(PhoneSpeechOff());
    } on PinnedDownloadException catch (e) {
      unawaited(
        ref
            .read(loggerProvider)
            .log('speech model: $e', level: LogLevel.warn, tag: 'ai'),
      );
      state = AsyncData(PhoneSpeechOff(failed: e.failure));
    } finally {
      if (_cancel == cancel) _cancel = null;
      done.complete();
    }
  }

  /// Stops a fetch under way, or deletes the model. A fetch is let end
  /// first, so its file is not deleted under it.
  Future<void> turnOff() async {
    _cancel?.cancel();
    _cancel = null;
    await _fetching;
    await (await _files()).remove();
    state = const AsyncData(PhoneSpeechOff());
  }
}
