import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/app.dart';
import 'package:metube_desktop/data/star_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:metube_desktop/features/library/library_page.dart';
import 'package:metube_desktop/features/library/selection.dart';
import 'package:metube_desktop/features/listening/listening_room.dart';
import 'package:metube_desktop/shell/shell_metrics.dart';
import 'package:metube_desktop/shell/ui_zoom.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

/// The star question on the computer: a card in the library's corner after
/// the third download this app sent that the server completed.
void main() {
  final l = lookupMTLocalizations(const Locale('en'));
  final server = ServerConfig(baseUrl: 'http://nas:8081');
  final library = [
    LibraryItem(
      canonicalUrl: 'https://youtu.be/aaaaaaaaaaa',
      title: 'Amber Skies',
      onServer: true,
      serverFilename: 'Amber Skies.mp4',
      timestamp: DateTime(2026, 10, 21),
      sizeBytes: 100,
    ),
  ];

  Future<(ShellHarness, List<String>)> open(WidgetTester tester) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    final opened = <String>[];
    final h = ShellHarness(
      library: library,
      server: server,
      overrides: [
        starPageOpenerProvider.overrideWithValue(
          (url) async => opened.add(url),
        ),
      ],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    return (h, opened);
  }

  StarAsk askOf(ShellHarness h) => StarAsk(store: h.store, mutex: PrefsMutex());

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(EmberApp)));

  /// Downloads through the engine as the app sends them: added, fetched by
  /// the server, then completed.
  Future<void> finish(WidgetTester tester, ShellHarness h, int n) async {
    for (var i = 0; i < n; i++) {
      final task = h.engine.submit(
        'https://youtu.be/b${h.engine.submitted.length}',
        Quality.best,
      );
      await tester.pumpAndSettle();
      h.engine.advance(task, 0.5);
      await tester.pumpAndSettle();
      h.engine.finish(task);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('**the guard**: not before the third finished download, then '
      'in the far corner; Esc puts it off', (tester) async {
    final (h, _) = await open(tester);
    // Never at launch, with nothing downloaded.
    expect(find.byType(MTStarAsk), findsNothing);
    await finish(tester, h, 2);
    expect(find.byType(MTStarAsk), findsNothing);
    final focusBefore = FocusManager.instance.primaryFocus;
    await finish(tester, h, 1);
    expect(find.byType(MTStarAsk), findsOneWidget);
    expect(find.text('Enjoying MeTube Ember?'), findsOneWidget);
    // In the far corner of the library, above the player bar, not across
    // the page.
    final card = tester.getRect(find.byType(MTStarAsk));
    final page = tester.getRect(find.byType(LibraryPage));
    expect(card.left, greaterThan(page.center.dx));
    expect(card.width, lessThanOrEqualTo(EmberShellSize.starCard));
    expect(card.bottom, lessThan(900 - EmberShellSize.playerBar));
    // The library keeps the keyboard: the card took no focus to hear Esc.
    expect(FocusManager.instance.primaryFocus, same(focusBefore));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(MTStarAsk), findsNothing);
    // The next one finished does not bring it straight back.
    await finish(tester, h, 1);
    expect(find.byType(MTStarAsk), findsNothing);
  });

  testWidgets('**the guard**: a download that failed is not counted', (
    tester,
  ) async {
    final (h, _) = await open(tester);
    await finish(tester, h, 2);
    final task = h.engine.submit('https://youtu.be/failed', Quality.best);
    await tester.pumpAndSettle();
    h.engine.fail(task, const ServerErrorException('refused'));
    await tester.pumpAndSettle();
    expect(await h.store.getInt(StarAsk.countKey), 2);
    expect(find.byType(MTStarAsk), findsNothing);
  });

  testWidgets('**the guard**: the star opens the repository and ends it', (
    tester,
  ) async {
    final (h, opened) = await open(tester);
    await finish(tester, h, 3);
    await tester.tap(find.text(l.starAskStar));
    await tester.pumpAndSettle();
    expect(opened, [StarAsk.repoUrl]);
    expect(find.byType(MTStarAsk), findsNothing);
    // Ended for good, not only put off for a month.
    expect(await h.store.getBool('star_ask_done'), isTrue);
    expect(await askOf(h).isDue(), isFalse);
    await finish(tester, h, 25);
    expect(find.byType(MTStarAsk), findsNothing);
  });

  testWidgets('**the guard**: ideas and problems open GitHub\'s forms, and '
      'that is not a refusal', (tester) async {
    final (h, opened) = await open(tester);
    await finish(tester, h, 3);
    await tester.tap(find.text(l.starAskIdeas));
    await tester.pumpAndSettle();
    expect(opened, [StarAsk.ideasUrl]);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await h.store.getBool('star_ask_done'), isNull);
  });

  testWidgets('**the guard**: "Don\'t show this again" ends it and opens '
      'nothing', (tester) async {
    final (h, opened) = await open(tester);
    await finish(tester, h, 3);
    await tester.tap(find.text(l.starAskNever));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await h.store.getBool('star_ask_done'), isTrue);
    await finish(tester, h, 25);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await askOf(h).isDue(), isFalse);
  });

  testWidgets('**the guard**: never under a dialog, in full screen or in the '
      'listening room; it stays due for the library', (tester) async {
    final (h, _) = await open(tester);
    await finish(tester, h, 2);

    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(LibraryPage)),
        builder: (_) => const AlertDialog(title: Text('a dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await finish(tester, h, 1);
    expect(find.byType(MTStarAsk), findsNothing);
    expect(await askOf(h).isDue(), isTrue);
    Navigator.of(
      tester.element(find.text('a dialog')),
      rootNavigator: true,
    ).pop();
    await tester.pumpAndSettle();

    h.controls.fullScreen.value = true;
    await tester.pumpAndSettle();
    await finish(tester, h, 1);
    expect(find.byType(MTStarAsk), findsNothing);
    h.controls.fullScreen.value = false;
    await tester.pumpAndSettle();

    // The room opens for sound only. Paused: a playing clip's equalizer
    // never settles.
    h.player.showPlaying([clip('Night Drive')], playing: false);
    await tester.pumpAndSettle();
    final listening = containerOf(tester).read(listeningProvider.notifier);
    listening.state = true;
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(listeningProvider), isTrue);
    await finish(tester, h, 1);
    expect(find.byType(MTStarAsk), findsNothing);
    listening.state = false;
    await tester.pumpAndSettle();

    expect(await askOf(h).isDue(), isTrue);
    await finish(tester, h, 1);
    expect(find.byType(MTStarAsk), findsOneWidget);
  });

  testWidgets('**the guard**: it steps aside while clips are chosen, and Esc '
      'then clears the choice, not the card', (tester) async {
    final (h, _) = await open(tester);
    await finish(tester, h, 3);
    expect(find.byType(MTStarAsk), findsOneWidget);
    containerOf(tester)
        .read(librarySelectionProvider.notifier)
        .selectAll([library.single.canonicalUrl]);
    await tester.pumpAndSettle();
    expect(find.byType(MTStarAsk), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(librarySelectionProvider).urls, isEmpty);
    expect(find.byType(MTStarAsk), findsOneWidget);
  });

  testWidgets('**the guard**: due from an earlier run, it is there when the '
      'library opens, once', (tester) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    final h = ShellHarness(library: library, server: server);
    await h.store.setInt(StarAsk.countKey, StarAsk.first);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(find.byType(MTStarAsk), findsOneWidget);
    // Noted as put: the next run does not put it again.
    expect(await askOf(h).isDue(), isFalse);
  });

  testWidgets('**the guard**: a fault in the count or in the look only puts '
      'the question off, and is written to the log', (tester) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    final log = _Lines();
    final h = ShellHarness(
      library: library,
      server: server,
      overrides: [
        loggerProvider.overrideWithValue(log),
        starAskProvider.overrideWithValue(
          StarAsk(store: _BrokenStore(), mutex: PrefsMutex()),
        ),
      ],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    Iterable<String> faults() =>
        log.lines.where((line) => line.contains('star question failed'));
    // When the library opened, the check whether the question is due
    // could not read the store.
    expect(faults(), hasLength(1));
    // And the count of a finished download cannot be kept.
    await finish(tester, h, 1);
    expect(faults(), hasLength(2));
    expect(tester.takeException(), isNull);
    expect(find.byType(MTStarAsk), findsNothing);
  });

  // Every window at the usual size, then the interface size at both ends,
  // each in its smallest window, and the laptop that only fits at 90%.
  for (final (zoom, windows) in [
    (1.0, EmberWindowSize.all),
    (0.8, const [EmberWindowSize('smallest at 80%', Size(768, 480))]),
    (1.5, const [EmberWindowSize('smallest at 150%', Size(1440, 900))]),
    (0.9, const [EmberWindowSize('laptop 1093x566 at 90%', Size(1093, 566))]),
  ]) {
    testWidgets('**the guard**: the card fits every window, both directions '
        'and every text size, at ${(zoom * 100).round()}%', (tester) async {
      await expectNoOverflow(
        tester,
        () {
          final h = ShellHarness(
            library: library,
            server: server,
            zoom: UiZoom(zoom),
          );
          // Three downloads finished before this window opened.
          unawaited(h.store.setInt(StarAsk.countKey, StarAsk.first));
          return h.app();
        },
        windows: windows,
        then: (tester) async => expect(find.byType(MTStarAsk), findsOneWidget),
      );
    });
  }
}

/// A store that cannot be read, as a settings file gone wrong would be.
class _BrokenStore extends MemoryKeyValueStore {
  @override
  Future<Object?> get(String key) => throw StateError('unreadable');
}

/// The log held in memory, so the test needs no disk.
class _Lines extends MTLogger {
  _Lines() : super(filePath: '');

  final lines = <String>[];

  @override
  Future<void> log(
    String message, {
    LogLevel level = LogLevel.info,
    String? tag,
  }) async => lines.add(message);
}
