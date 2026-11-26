import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../transcripts/subtitles.dart';
import '../transcripts/transcripts_state.dart';
import 'ai_ends.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'translate_data.dart';

/// A translation under way, or the last attempt that stopped.
final class TranslateJob {
  const TranslateJob({
    required this.to,
    this.done = 0,
    this.total = 0,
    this.failure,
    this.cancel,
  });

  final String to;
  final int done;
  final int total;
  final AiFailure? failure;
  final AiCancel? cancel;

  bool get busy => failure == null;

  int get percent => total == 0 ? 0 : (done * 100 / total).floor();
}

final translateJobsProvider =
    NotifierProvider<TranslateJobs, Map<String, TranslateJob>>(
      TranslateJobs.new,
    );

/// The translations under way, by clip. Kept here rather than in a sheet,
/// so closing it or moving to another clip stops nothing.
class TranslateJobs extends Notifier<Map<String, TranslateJob>> {
  /// The jobs a privacy switch stopped, and which: they end saying so.
  final _heldBy = <String, AiBlockedBy>{};

  @override
  Map<String, TranslateJob> build() {
    // A privacy switch stops a translation at once: its next part must
    // not leave.
    ref
      ..listen(aiOffProvider, (_, off) {
        if (off) holdAll(AiBlockedBy.aiOff);
      })
      ..listen(
        aiProviderStateProvider.select((s) {
          final settings = s.valueOrNull?.settings;
          return settings != null && settings.localOnly && !settings.local;
        }),
        (was, now) {
          if (now && !(was ?? false)) holdAll(AiBlockedBy.localOnly);
        },
      );
    return const {};
  }

  void _put(String url, TranslateJob? job) => state = {
    for (final e in state.entries)
      if (e.key != url) e.key: e.value,
    url: ?job,
  };

  /// Translates [source], the transcript of [clip], into [to]. Once whole,
  /// the translation is kept, synced as any transcript, put on the
  /// subtitles, and returned; null when it stopped.
  Future<Transcript?> start({
    required AiClipRef clip,
    required String title,
    required Transcript source,
    required String to,
  }) async {
    final url = clip.canonicalUrl;
    if (state[url]?.busy ?? false) return null;
    final cancel = AiCancel();
    final started = DateTime.now();
    _put(url, TranslateJob(to: to, cancel: cancel));
    try {
      final translator = await translatorFor(ref);
      if (translator == null) {
        throw AiFailure(
          AiFailureKind.blockedBySetting,
          blockedBy: AiBlockedBy.aiOff,
        );
      }
      final terms = ref.read(translateWishesProvider).valueOrNull?.terms;
      final done = await translator.translate(
        clip: clip,
        title: title,
        source: source,
        to: to,
        terms: terms ?? const [],
        cancel: cancel,
        onProgress: (done, total) {
          if (state[url]?.cancel == cancel) {
            _put(
              url,
              TranslateJob(to: to, done: done, total: total, cancel: cancel),
            );
          }
        },
      );
      await ref.read(transcriptsServiceProvider).save(done, fetched: true);
      _put(url, null);
      _ended(url, title, started, to);
      // On the subtitles at once, in the new language.
      final prefs = ref.read(subtitlePrefsProvider);
      await prefs.ready;
      prefs.language.value = done.language;
      return done;
    } on AiFailure catch (f) {
      final by = _heldBy[url];
      // How far it got stays, for "continue" to say.
      final last = state[url];
      TranslateJob stopped(AiFailure why) => TranslateJob(
        to: to,
        done: last?.done ?? 0,
        total: last?.total ?? 0,
        failure: why,
      );
      _put(url, switch (f.kind) {
        AiFailureKind.cancelled when by != null => stopped(
          AiFailure(AiFailureKind.blockedBySetting, blockedBy: by),
        ),
        AiFailureKind.cancelled => null,
        _ => stopped(f),
      });
      _ended(
        url,
        title,
        started,
        to,
        f,
        () =>
            unawaited(start(clip: clip, title: title, source: source, to: to)),
      );
      return null;
    } finally {
      _heldBy.remove(url);
      ref
        ..invalidate(aiUsageProvider)
        ..invalidate(aiSentProvider)
        ..invalidate(aiMadeProvider);
    }
  }

  void _ended(
    String url,
    String title,
    DateTime started,
    String to, [
    AiFailure? failure,
    void Function()? again,
  ]) => ref
      .read(aiEndsProvider.notifier)
      .report(
        AiWork.translate,
        canonicalUrl: url,
        title: title,
        started: started,
        failure: failure,
        language: to,
        again: again,
      );

  void cancel(String url) => state[url]?.cancel?.cancel();

  /// Stops every translation under way, each to say [by] stopped it.
  void holdAll(AiBlockedBy by) {
    for (final e in state.entries) {
      if (!e.value.busy) continue;
      _heldBy[e.key] = by;
      e.value.cancel?.cancel();
    }
  }

  /// [url]'s clip was deleted: its translation stops.
  void forget(String url) {
    state[url]?.cancel?.cancel();
    _put(url, null);
  }

  /// Forgets a stopped attempt.
  void dismiss(String url) => _put(url, null);
}
