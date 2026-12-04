import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/speech/speech_catalog.dart';
import 'package:metube_desktop/data/speech/speech_files.dart';
import 'package:metube_desktop/data/speech/speech_queue.dart';
import 'package:metube_desktop/data/speech/speech_settings.dart';
import 'package:metube_desktop/data/speech/speech_setup.dart';
import 'package:metube_desktop/data/speech/speech_task.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/speech/speech_empty.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'speech_test.dart' show ReadyFiles;
import 'support/shell_harness.dart';

/// Holds the fetch in one state, and records what was asked of it.
class HeldSetup extends SpeechSetup {
  HeldSetup(this.held);

  final SpeechSetupState held;
  final fetched = <SpeechModel>[];

  @override
  SpeechSetupState build() => held;

  @override
  Future<void> fetch(SpeechModel model) async => fetched.add(model);
}

const _url = 'https://www.instagram.com/reel/DfxtAGGk8NF/';
const _longTitle =
    'Homelab Hour - Ep. 12: snapshots, replication and why a second box '
    'in another room is the only backup that counts';

final _queue = SpeechQueueState(
  tasks: const [
    SpeechTask(
      canonicalUrl: _url,
      title: _longTitle,
      phase: SpeechTaskPhase.running,
      percent: 34,
    ),
    SpeechTask(
      canonicalUrl: 'https://youtu.be/bbbbbbbbbbb',
      title: 'ثلاث نسخ، لا أقل: النسخ الاحتياطي في المختبر المنزلي خطوة خطوة',
      phase: SpeechTaskPhase.failed,
      failure: SpeechFailure.audio,
    ),
    SpeechTask(canonicalUrl: 'https://youtu.be/ccccccccccc', title: 'Waiting'),
  ],
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_speech_ui_'));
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
    SpeechSettings settings = const SpeechSettings(on: true),
    SpeechSetupState setup = const SpeechSetupIdle(),
    bool modelHere = true,
    HeldSetup? held,
  }) => ShellHarness(
    library: const [],
    server: ServerConfig(baseUrl: 'http://nas:8081'),
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      playlistsProvider.overrideWith((ref) async => const []),
      initialSpeechSettingsProvider.overrideWithValue(
        settings.copyWith(
          paces: {
            SpeechModel.accurate.name: SpeechPace(const [2.0]),
          },
        ),
      ),
      initialSpeechQueueProvider.overrideWithValue(_queue),
      speechFilesProvider.overrideWithValue(
        ReadyFiles(dir, modelOk: modelHere),
      ),
      speechSetupProvider.overrideWith(() => held ?? HeldSetup(setup)),
    ],
  );

  Future<void> goSpeech(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go('/settings/speech');
  }

  group('the Transcription page', () {
    testWidgets('fits every window, text size and language, queue and all', (
      tester,
    ) async {
      await expectNoOverflow(tester, () => harness().app(), then: goSpeech);
    });

    testWidgets('fits while a model downloads, and with a failed one', (
      tester,
    ) async {
      await expectNoOverflow(
        tester,
        () => harness(
          setup: const SpeechFetching(
            SpeechModel.accurate,
            received: 120 << 20,
            total: 574 << 20,
          ),
          modelHere: false,
        ).app(),
        then: goSpeech,
      );
      await expectNoOverflow(
        tester,
        () => harness(
          setup: const SpeechSetupFailed(
            SpeechModel.accurate,
            PinnedDownloadFailure.mismatch,
          ),
          modelHere: false,
        ).app(),
        then: goSpeech,
      );
    });

    testWidgets('off, it says turning on downloads a model, and nothing else', (
      tester,
    ) async {
      final h = harness(settings: const SpeechSettings());
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      await goSpeech(tester);
      await tester.pumpAndSettle();
      final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
      expect(find.text(l.desktopSpeechSwitchOff), findsOneWidget);
      expect(find.text(l.desktopSpeechModel), findsNothing);
    });

    testWidgets('choosing a model not here fetches it', (tester) async {
      final held = HeldSetup(const SpeechSetupIdle());
      final h = harness(modelHere: false, held: held);
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      await goSpeech(tester);
      await tester.pumpAndSettle();
      final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
      final fast = find.textContaining(l.desktopSpeechModelFastHint);
      await tester.ensureVisible(fast);
      await tester.pumpAndSettle();
      await tester.tap(fast);
      await tester.pumpAndSettle();
      expect(held.fetched, [SpeechModel.fast]);
    });
  });

  group('the transcript tab with no text', () {
    Widget host(Widget child, {SpeechQueueState? queue, FakePlayer? player}) =>
        ProviderScope(
          overrides: [
            playerProvider.overrideWithValue(player ?? FakePlayer()),
            initialSpeechQueueProvider.overrideWithValue(
              queue ?? const SpeechQueueState(),
            ),
            initialSpeechSettingsProvider.overrideWithValue(
              SpeechSettings(
                on: true,
                paces: {
                  SpeechModel.accurate.name: SpeechPace(const [2.0]),
                },
              ),
            ),
            libraryItemsProvider.overrideWith(
              (ref) async => const <LibraryItem>[],
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            theme: mtTheme(MTVariant.superApp, Brightness.light),
            home: Scaffold(body: Center(child: child)),
          ),
        );

    testWidgets('offers to write the speech down, with the expected wait', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const SpeechEmpty(
            canonicalUrl: _url,
            duration: Duration(minutes: 1, seconds: 30),
          ),
        ),
      );
      final l = MTLocalizations.of(tester.element(find.byType(SpeechEmpty)));
      expect(find.text(l.desktopSpeechGo), findsOneWidget);
      // This computer is estimated at twice the clip's length: three
      // minutes.
      expect(
        find.text(l.desktopSpeechEta(l.desktopSpeechAboutMinutes(3))),
        findsOneWidget,
      );
    });

    testWidgets('a clip being written down shows how far, and a stop', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const SpeechEmpty(canonicalUrl: _url), queue: _queue),
      );
      final l = MTLocalizations.of(tester.element(find.byType(SpeechEmpty)));
      expect(find.text(l.desktopSpeechRunning(34)), findsOneWidget);
      expect(find.text(l.cancel), findsOneWidget);
    });

    testWidgets('while a clip plays, it says the run is paused', (
      tester,
    ) async {
      final player = FakePlayer();
      await tester.pumpWidget(
        host(
          const SpeechEmpty(canonicalUrl: _url),
          queue: _queue,
          player: player,
        ),
      );
      player.showPlaying(const [PlaylistItem(canonicalUrl: 'x', title: 'x')]);
      await tester.pump();
      await tester.pump();
      final l = MTLocalizations.of(tester.element(find.byType(SpeechEmpty)));
      expect(find.textContaining(l.desktopSpeechHeld), findsOneWidget);
    });

    testWidgets('a silent clip says so, with nothing to press', (tester) async {
      await tester.pumpWidget(
        host(
          const SpeechEmpty(canonicalUrl: _url),
          queue: const SpeechQueueState(silent: {_url}),
        ),
      );
      final l = MTLocalizations.of(tester.element(find.byType(SpeechEmpty)));
      expect(find.text(l.desktopSpeechSilentTitle), findsOneWidget);
      expect(find.text(l.desktopSpeechGo), findsNothing);
    });

    testWidgets('each state fits every window and text size', (tester) async {
      for (final queue in [
        const SpeechQueueState(),
        _queue,
        const SpeechQueueState(silent: {_url}),
      ]) {
        await expectNoOverflow(
          tester,
          () => host(
            const SizedBox(
              width: 320,
              child: SpeechEmpty(
                canonicalUrl: _url,
                duration: Duration(hours: 2),
              ),
            ),
            queue: queue,
          ),
        );
      }
    });
  });
}
