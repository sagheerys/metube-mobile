import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show TransferCancel;
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import '../transcripts/subtitles.dart';
import '../transcripts/transcripts_state.dart';
import 'ai_ends.dart';
import 'audio_cut.dart';
import 'hear_data.dart';
import 'hear_job.dart';
import 'hear_phone.dart';
import 'hear_turns.dart';
import 'phone_speech.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'translate_data.dart';

export 'hear_job.dart';

final hearJobsProvider = NotifierProvider<HearJobs, Map<String, HearJob>>(
  HearJobs.new,
);

/// The share of the bar the pull from the server takes; the rest is the
/// provider's, which says nothing until it answers.
const _pullShare = 30;

/// About how long the provider takes per second of sound, for a bar that
/// moves while it listens: never shown as a time, and the bar stops short
/// of the end until the answer. Measured 2026-11-24 on the sound alone:
/// 30 s answered in 22 s, 17 minutes in 118 s.
const _perSecond = Duration(milliseconds: 120);
const _atLeast = Duration(seconds: 20);

/// The clips being heard, by clip. Kept here rather than in a sheet, so
/// closing it or moving to another clip stops nothing.
class HearJobs extends Notifier<Map<String, HearJob>> {
  final _heldBy = <String, AiBlockedBy>{};
  final _turns = HearTurns();

  /// The clip whose turn it is: only its stop reaches the cutter and the
  /// phone's model, which serve one clip at a time.
  String? _running;

  @override
  Map<String, HearJob> build() {
    ref
      ..listen(aiOffProvider, (_, off) {
        if (off) holdAll(AiBlockedBy.aiOff);
      })
      ..listen(
        aiProviderStateProvider.select(
          (s) => s.valueOrNull?.settings?.localOnly ?? false,
        ),
        (was, now) {
          if (now && !(was ?? false)) holdAll(AiBlockedBy.localOnly);
        },
      );
    return const {};
  }

  void _put(String url, HearJob? job) => state = {
    for (final e in state.entries)
      if (e.key != url) e.key: e.value,
    url: ?job,
  };

  /// Hears [item] and translates it into [to]. What was said and its
  /// translation are kept and synced as transcripts, and the translation
  /// goes on the subtitles at once. Returns the transcript the subtitles
  /// now show; null when it stopped, failed or heard nobody. On the
  /// [phone], its own model hears the clip and the provider translates
  /// what was said, unless [translate] is false. A clip waits while
  /// another is heard.
  Future<Transcript?> start(
    LibraryItem item,
    String to, {
    bool phone = false,
    bool translate = true,
  }) async {
    final url = item.canonicalUrl;
    if (state[url]?.busy ?? false) return null;
    final cancel = AiCancel();
    final pull = TransferCancel();
    bool mine() => state[url]?.cancel == cancel;
    void set(int percent) {
      if (mine()) {
        _put(
          url,
          HearJob(percent: percent, cancel: cancel, pull: pull, phone: phone),
        );
      }
    }

    final turn = _turns.take();
    _put(
      url,
      HearJob(cancel: cancel, pull: pull, phone: phone, waiting: !turn.now),
    );
    await turn.ready;
    // Stopped while it waited: its line went when it was stopped.
    if (cancel.isCancelled) {
      turn.release();
      return null;
    }
    _running = url;
    set(0);
    final started = DateTime.now();
    Timer? ticks;
    try {
      if (phone) {
        final done = await hearOnPhone(
          ref,
          item,
          to,
          onPercent: set,
          pull: pull,
          cancel: cancel,
          translate: translate,
        );
        if (done == null) {
          _put(url, const HearJob(silent: true));
          return null;
        }
        final failed = done.translateFailure;
        _put(url, failed == null ? null : HearJob(failure: failed, said: true));
        // What was said is the work asked for; a translation held back by
        // a setting is no failure of it.
        _ended(item, started, to, switch (failed?.blockedBy) {
          AiBlockedBy.aiOff || AiBlockedBy.localOnly => null,
          _ => failed,
        });
        return await _show(done.translated ?? done.said);
      }
      final key = await ref.read(hearKeyProvider.future);
      if (key == null) {
        throw AiFailure(AiFailureKind.keyRejected, code: 'no_key');
      }
      final hearing = hearingWith(
        ref,
        key.key,
        key.model,
        length: item.duration,
      );
      final clip = translateClipOf([item], url);
      // Refused before a byte is pulled, not after.
      await hearing.admit(clip);
      final file = await hearBytes(
        ref,
        item,
        cancel: pull,
        onPulled: (share) => set((share * _pullShare).floor()),
      );
      if (cancel.isCancelled) throw AiFailure(AiFailureKind.cancelled);
      final watch = Stopwatch()..start();
      final expected = _expected(item.duration);
      ticks = Timer.periodic(const Duration(milliseconds: 500), (_) {
        final share = watch.elapsedMilliseconds / expected.inMilliseconds;
        set(_pullShare + ((100 - _pullShare - 5) * share.clamp(0, 1)).floor());
      });
      final heard = await hearing.hear(
        clip: clip,
        bytes: file.bytes,
        fileName: file.name,
        to: to,
        length: item.duration,
        cancel: cancel,
      );
      ticks.cancel();
      if (heard.silent) {
        _put(url, const HearJob(silent: true));
        return null;
      }
      final service = ref.read(transcriptsServiceProvider);
      await service.save(heard.said, fetched: true);
      if (heard.translated case final t?) await service.save(t, fetched: true);
      _put(url, null);
      _ended(item, started, to);
      return await _show(heard.translated ?? heard.said);
    } on NoSoundTrack {
      // No sound at all: said as silence, and nothing was sent.
      _put(url, const HearJob(silent: true));
      return null;
    } on AiFailure catch (f) {
      final by = _heldBy[url];
      if (!mine()) return null;
      _put(url, switch (f.kind) {
        AiFailureKind.cancelled when by != null => HearJob(
          failure: AiFailure(AiFailureKind.blockedBySetting, blockedBy: by),
        ),
        AiFailureKind.cancelled => null,
        _ => HearJob(failure: f),
      });
      _ended(item, started, to, f, () {
        unawaited(start(item, to, phone: phone, translate: translate));
      });
      return null;
    } finally {
      ticks?.cancel();
      _heldBy.remove(url);
      if (_running == url) _running = null;
      turn.release();
      ref
        ..invalidate(aiUsageProvider)
        ..invalidate(aiSentProvider)
        ..invalidate(aiMadeProvider);
    }
  }

  /// [shown] on the subtitles at once, in its language.
  Future<Transcript> _show(Transcript shown) async {
    final prefs = ref.read(subtitlePrefsProvider);
    await prefs.ready;
    prefs.language.value = shown.language;
    prefs.shown.value = true;
    return shown;
  }

  static Duration _expected(Duration? length) {
    final guess = _perSecond * (length?.inSeconds ?? 60);
    return guess < _atLeast ? _atLeast : guess;
  }

  void cancel(String url) {
    final job = state[url];
    job?.pull?.cancel();
    job?.cancel?.cancel();
    if (job != null && job.waiting) {
      // Off the line at once, saying why when a setting took it off.
      final by = _heldBy.remove(url);
      _put(url, switch (by) {
        final b? => HearJob(
          failure: AiFailure(AiFailureKind.blockedBySetting, blockedBy: b),
        ),
        null => null,
      });
      return;
    }
    if (_running != url) return;
    unawaited(ref.read(audioCutterProvider)?.cancel());
    if (job?.phone ?? false) {
      unawaited(ref.read(phoneSpeechEngineProvider)?.cancel());
    }
  }

  /// Stops every hearing under way or waiting, each to say [by] stopped
  /// it; one on the phone goes on, as nothing of it is sent.
  void holdAll(AiBlockedBy by) {
    for (final e in [...state.entries]) {
      if (!e.value.busy || e.value.phone) continue;
      _heldBy[e.key] = by;
      cancel(e.key);
    }
  }

  /// The clip is gone: its hearing stops and leaves nothing behind.
  void forget(String url) {
    cancel(url);
    _put(url, null);
  }

  /// Forgets how the last attempt ended.
  void dismiss(String url) => _put(url, null);

  void _ended(
    LibraryItem item,
    DateTime started,
    String to, [
    AiFailure? failure,
    void Function()? again,
  ]) => ref
      .read(aiEndsProvider.notifier)
      .report(
        AiWork.hear,
        canonicalUrl: item.canonicalUrl,
        title: item.title,
        started: started,
        failure: failure,
        language: to,
        again: again,
      );
}
