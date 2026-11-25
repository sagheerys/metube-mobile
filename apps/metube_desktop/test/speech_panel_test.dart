import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/notices.dart';
import 'package:metube_desktop/data/speech/speech_engine.dart';
import 'package:metube_desktop/data/speech/speech_files.dart';
import 'package:metube_desktop/data/speech/speech_queue.dart';
import 'package:metube_desktop/data/speech/speech_settings.dart';
import 'package:metube_desktop/data/speech/speech_task.dart';
import 'package:metube_desktop/features/downloads/downloads_panel.dart';
import 'package:metube_desktop/shell/right_panel.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import 'desktop_matrix.dart';
import 'speech_test.dart' show FakeRun, ReadyFiles, extractWith, heardJson;
import 'support/shell_harness.dart';

/// Windows' notifications, recording what they were asked to show.
class _Notices implements NoticePort {
  final shown = <EmberNotice>[];

  @override
  Future<void> show(EmberNotice notice) async => shown.add(notice);
}

/// The queue, its state set by the test as runs would set it.
class _HeldQueue extends SpeechQueue {
  _HeldQueue(this.start);

  final SpeechQueueState start;

  @override
  SpeechQueueState build() => start;

  void emit(SpeechQueueState next) => state = next;
}

const _url = 'https://www.instagram.com/reel/DfxtAGGk8NF/';
const _away = 'https://www.instagram.com/reel/Df2W6T4qcNW/';

final _library = [
  const LibraryItem(
    canonicalUrl: _url,
    title: 'Anti-Algorithm',
    onServer: true,
    serverFilename: 'reel.mp4',
    duration: Duration(seconds: 43),
  ),
  // Neither here nor on the server: it can only fail.
  const LibraryItem(canonicalUrl: _away, title: 'Gone', onServer: false),
];

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_speech_pnl_'));
  tearDown(() async {
    for (var tries = 0; ; tries++) {
      try {
        dir.deleteSync(recursive: true);
        return;
      } on FileSystemException {
        if (tries >= 20) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  ShellHarness harness({
    _Notices? notices,
    bool inFront = false,
    String heard = '',
    SpeechQueueState? queue,
    _HeldQueue? held,
  }) => ShellHarness(
    library: _library,
    server: ServerConfig(baseUrl: 'http://nas:8081'),
    overrides: [
      noticePortProvider.overrideWithValue(notices ?? _Notices()),
      windowInFrontProvider.overrideWithValue(() async => inFront),
      initialSpeechSettingsProvider.overrideWithValue(
        const SpeechSettings(on: true),
      ),
      if (queue != null) initialSpeechQueueProvider.overrideWithValue(queue),
      if (held != null) speechQueueProvider.overrideWith(() => held),
      speechFilesProvider.overrideWithValue(ReadyFiles(dir)),
      audioExtractorProvider.overrideWithValue(extractWith(AudioOutcome.done)),
      speechRunStarterProvider.overrideWithValue((program, job) async {
        final run = FakeRun(
          job,
          output: heard.isEmpty ? heardJson('ar', ['كلام']) : heard,
        );
        scheduleMicrotask(() => run.finish.complete());
        return run;
      }),
    ],
  );

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(EmberSidebar)));

  group('the notice when a transcription ends', () {
    Future<(_HeldQueue, _Notices)> open(
      WidgetTester tester, {
      bool inFront = false,
    }) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      final notices = _Notices();
      final queue = _HeldQueue(
        const SpeechQueueState(
          tasks: [SpeechTask(canonicalUrl: _away, title: 'Gone')],
        ),
      );
      final h = harness(notices: notices, inFront: inFront, held: queue);
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      return (queue, notices);
    }

    testWidgets('away from the window: its text is ready, with Play; no '
        'speech; and a failure with why', (tester) async {
      final (queue, notices) = await open(tester);
      queue.emit(
        const SpeechQueueState(
          tasks: [
            SpeechTask(
              canonicalUrl: _away,
              title: 'Gone',
              phase: SpeechTaskPhase.failed,
              failure: SpeechFailure.noSource,
            ),
          ],
          finished: [
            SpeechFinished(canonicalUrl: _url, title: 'Anti-Algorithm'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      queue.emit(
        SpeechQueueState(
          tasks: queue.state.tasks,
          finished: [
            const SpeechFinished(
              canonicalUrl: _url,
              title: 'Quiet',
              silent: true,
            ),
            ...queue.state.finished,
          ],
        ),
      );
      await tester.pumpAndSettle();
      final [done, failed, silent] = notices.shown;
      expect(
        (done.title, done.body),
        ('Transcription finished', 'Anti-Algorithm'),
      );
      expect([for (final a in done.actions) a.label], ['Play']);
      expect(failed.title, 'Transcription did not finish');
      expect(failed.body, startsWith('Gone · '));
      expect((silent.title, silent.body), ('No speech in this clip', 'Quiet'));
    });

    testWidgets('clearing the panel announces nothing', (tester) async {
      final (queue, notices) = await open(tester);
      queue.emit(
        const SpeechQueueState(
          finished: [SpeechFinished(canonicalUrl: _url, title: 'A')],
        ),
      );
      await tester.pumpAndSettle();
      queue.emit(const SpeechQueueState());
      await tester.pumpAndSettle();
      expect(notices.shown, hasLength(1));
    });

    testWidgets('**the guard**: with the window in front, no notice', (
      tester,
    ) async {
      final (queue, notices) = await open(tester, inFront: true);
      queue.emit(
        const SpeechQueueState(
          finished: [SpeechFinished(canonicalUrl: _url, title: 'A')],
        ),
      );
      await tester.pumpAndSettle();
      expect(notices.shown, isEmpty);
    });
  });

  group('the downloads panel', () {
    final ended = SpeechQueueState(
      tasks: const [
        SpeechTask(
          canonicalUrl: 'https://youtu.be/ccccccccccc',
          title:
              'Homelab Hour - Ep. 12: snapshots, replication and why a '
              'second box in another room is the only backup that counts',
          phase: SpeechTaskPhase.running,
          percent: 40,
          left: Duration(minutes: 2),
        ),
        SpeechTask(
          canonicalUrl: _away,
          title: 'Gone',
          phase: SpeechTaskPhase.failed,
          failure: SpeechFailure.noSource,
        ),
      ],
      finished: const [
        SpeechFinished(canonicalUrl: _url, title: 'Anti-Algorithm'),
      ],
    );

    Future<void> openPanel(WidgetTester tester) async {
      unawaited(showDownloadsPanel(tester.element(find.byType(EmberSidebar))));
      await tester.pumpAndSettle();
    }

    testWidgets('shows transcription under "Processing", with no heading '
        'of its own', (tester) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      await tester.pumpWidget(harness(queue: ended).app());
      await tester.pumpAndSettle();
      await openPanel(tester);
      final panel = find.byType(DownloadsPanel);
      expect(
        find.descendant(of: panel, matching: find.text('Processing')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Transcription')),
        findsNothing,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Transcribed')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: panel,
          matching: find.textContaining('40% · about 2 minutes left'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a finished line plays its clip, the transcript in front', (
      tester,
    ) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      final h = harness(queue: ended);
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      final before = containerOf(tester).read(panelTabRequestProvider);
      await openPanel(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(DownloadsPanel),
          matching: find.textContaining('Anti-Algorithm'),
        ),
      );
      await tester.pumpAndSettle();
      expect(h.player.played.single.canonicalUrl, _url);
      final asked = containerOf(tester).read(panelTabRequestProvider);
      expect(asked, isNot(same(before)));
      expect(asked?.tab, PanelTab.transcript);
      expect(find.byType(DownloadsPanel), findsNothing);
    });

    testWidgets('clearing hides the finished line, and leaves the failure', (
      tester,
    ) async {
      ShellHarness.useWindow(tester, const Size(1440, 900));
      await tester.pumpWidget(harness(queue: ended).app());
      await tester.pumpAndSettle();
      await openPanel(tester);
      await tester.tap(find.text('Hide finished'));
      await tester.pumpAndSettle();
      expect(find.text('Transcribed'), findsNothing);
      expect(find.text('Gone'), findsOneWidget);
    });

    testWidgets('fits every window, text size and language', (tester) async {
      await expectNoOverflow(
        tester,
        () => harness(queue: ended).app(),
        then: openPanel,
      );
    });
  });
}
