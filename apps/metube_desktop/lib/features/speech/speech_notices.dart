import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../data/notices.dart';
import '../../data/speech/speech_queue.dart';
import '../../data/speech/speech_task.dart';
import '../../router.dart';
import 'speech_open.dart';
import 'speech_words.dart';

/// A Windows notification when a clip's transcription ends while the
/// window is away: its text is ready, it has no speech, or it did not
/// finish. In front, the downloads panel and the clip already say it, so
/// nothing is shown, as with downloads.
class SpeechNoticesWiring extends ConsumerStatefulWidget {
  const SpeechNoticesWiring({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SpeechNoticesWiring> createState() =>
      _SpeechNoticesWiringState();
}

class _SpeechNoticesWiringState extends ConsumerState<SpeechNoticesWiring> {
  /// The failures already known, so each is announced once; and how many
  /// finished entries there were, since new ones arrive at the head.
  final _failed = <String>{};
  var _finished = 0;

  @override
  void initState() {
    super.initState();
    final now = ref.read(speechQueueProvider);
    _failed.addAll(_failures(now));
    _finished = now.finished.length;
    ref.listenManual(speechQueueProvider, (_, next) => _onQueue(next));
  }

  static Iterable<String> _failures(SpeechQueueState q) => [
    for (final t in q.tasks)
      if (t.phase == SpeechTaskPhase.failed) t.canonicalUrl,
  ];

  void _onQueue(SpeechQueueState queue) {
    // Cleared from the panel: nothing new, only fewer.
    final fresh = queue.finished.length > _finished
        ? queue.finished.take(queue.finished.length - _finished).toList()
        : const <SpeechFinished>[];
    _finished = queue.finished.length;
    for (final done in fresh) {
      unawaited(_show(_forFinished(done)));
    }
    final failures = _failures(queue).toSet();
    for (final task in queue.tasks) {
      if (failures.contains(task.canonicalUrl) &&
          !_failed.contains(task.canonicalUrl)) {
        unawaited(_show(_forFailure(task)));
      }
    }
    _failed
      ..clear()
      ..addAll(failures);
  }

  EmberNotice? _forFinished(SpeechFinished done) {
    if (!mounted) return null;
    final l = context.mtl;
    if (done.silent) {
      return EmberNotice(
        title: l.desktopSpeechSilentTitle,
        body: done.title,
        onClick: () => unawaited(_open(done.canonicalUrl)),
      );
    }
    return EmberNotice(
      title: l.desktopSpeechNoticeDone,
      body: done.title,
      actions: [
        (label: l.play, onPressed: () => unawaited(_open(done.canonicalUrl))),
      ],
      onClick: () => unawaited(_open(done.canonicalUrl)),
    );
  }

  /// A failure says why, and its click opens the page where it is tried
  /// again.
  EmberNotice? _forFailure(SpeechTask task) {
    if (!mounted) return null;
    final l = context.mtl;
    final reason = speechFailureText(l, task.failure ?? SpeechFailure.crashed);
    return EmberNotice(
      title: l.desktopSpeechFailedTitle,
      body: '${task.title} · $reason',
      onClick: () => unawaited(_settings()),
    );
  }

  Future<void> _show(EmberNotice? notice) async {
    if (notice == null) return;
    if (await ref.read(windowInFrontProvider)()) return;
    await ref.read(noticePortProvider).show(notice);
  }

  Future<void> _open(String canonicalUrl) async {
    await ref.read(bringWindowBackProvider)();
    if (!mounted) return;
    await playWithTranscript(ref, GoRouter.of(context), canonicalUrl);
  }

  Future<void> _settings() async {
    await ref.read(bringWindowBackProvider)();
    if (mounted) GoRouter.of(context).go(EmberSettingsPane.speech.route);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
