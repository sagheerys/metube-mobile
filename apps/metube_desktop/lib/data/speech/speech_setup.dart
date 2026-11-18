import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import 'speech_catalog.dart';
import 'speech_queue.dart';

/// Fetching a model, as the settings page shows it.
sealed class SpeechSetupState {
  const SpeechSetupState();
}

class SpeechSetupIdle extends SpeechSetupState {
  const SpeechSetupIdle();
}

class SpeechFetching extends SpeechSetupState {
  const SpeechFetching(this.model, {this.received = 0, this.total = 0});

  final SpeechModel model;
  final int received;
  final int total;
}

class SpeechSetupFailed extends SpeechSetupState {
  const SpeechSetupFailed(this.model, this.failure);

  final SpeechModel model;
  final PinnedDownloadFailure failure;
}

final speechSetupProvider =
    NotifierProvider<SpeechSetup, SpeechSetupState>(SpeechSetup.new);

/// Which models are on this computer. Read again after each fetch or
/// removal.
final speechModelsHereProvider = Provider<Set<SpeechModel>>((ref) {
  ref.watch(speechSetupProvider);
  final files = ref.watch(speechFilesProvider);
  if (files == null) return const {};
  return {
    for (final m in SpeechModel.values)
      if (files.modelPresent(m)) m,
  };
});

class SpeechSetup extends Notifier<SpeechSetupState> {
  DownloadCancelToken? _cancel;

  @override
  SpeechSetupState build() => const SpeechSetupIdle();

  /// Fetches what [model] lacks; the queue goes on once it is in place.
  Future<void> fetch(SpeechModel model) async {
    final files = ref.read(speechFilesProvider);
    if (files == null || state is SpeechFetching) return;
    final cancel = _cancel = DownloadCancelToken();
    state = SpeechFetching(model);
    try {
      await files.install(
        model,
        cancel: cancel,
        onProgress: (got, total) {
          if (!cancel.isCancelled) {
            state = SpeechFetching(model, received: got, total: total);
          }
        },
      );
      state = const SpeechSetupIdle();
      unawaited(ref.read(speechQueueProvider.notifier).pump());
    } on PinnedDownloadCancelled {
      state = const SpeechSetupIdle();
    } on PinnedDownloadException catch (e) {
      unawaited(
        ref
            .read(loggerProvider)
            .log(
              'model fetch failed: $e',
              level: LogLevel.warn,
              tag: 'speech',
            ),
      );
      state = SpeechSetupFailed(model, e.failure);
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  void cancel() => _cancel?.cancel();

  Future<void> remove(SpeechModel model) async {
    await ref.read(speechFilesProvider)?.removeModel(model);
    ref.invalidateSelf();
  }
}
