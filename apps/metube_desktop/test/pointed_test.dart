import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/link/point_worker.dart';
import 'package:metube_desktop/data/notices.dart';
import 'package:metube_desktop/features/library/library_item_view.dart';
import 'package:metube_desktop/features/library/library_page.dart';
import 'package:metube_desktop/features/library/library_state.dart';
import 'package:metube_desktop/features/library/pointed.dart';
import 'package:metube_desktop/shell/ember_shell.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'support/shell_harness.dart';

LibraryItem _clip(String id, String title, {List<String> tags = const []}) =>
    LibraryItem(
      canonicalUrl: 'https://youtu.be/$id',
      title: title,
      onServer: true,
      tags: tags,
      timestamp: DateTime(2026, 10, 20),
    );

final _library = [
  _clip('aaaaaaaaaaa', 'Amber Skies', tags: const ['sky']),
  _clip('bbbbbbbbbbb', 'Blue Hour'),
  _clip('ccccccccccc', 'Cedar Trail'),
  _clip('ddddddddddd', 'Dune Song'),
];

/// The worker, holding what a test gives it instead of reading a folder.
class FakePointing extends PointWorker {
  FakePointing([this.initial]);

  final PointedClips? initial;

  @override
  PointedClips? build() => initial;

  void point(PointedClips p) => state = p;
}

/// Two clips pointed at by Claude Desktop, as the worker hands them on.
final pointedTwo = PointedClips(
  urls: [_library[1].canonicalUrl, _library[3].canonicalUrl],
  serial: 1,
  assistant: 'Claude Desktop',
);

/// Three of the four clips, for the arrows to step through.
final pointedThree = PointedClips(
  urls: [
    _library[3].canonicalUrl,
    _library[0].canonicalUrl,
    _library[1].canonicalUrl,
  ],
  serial: 2,
  assistant: 'Claude Desktop',
);

/// The bar's line, whose parts are set apart for either direction.
Finder _bar(String who, String count) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final text = (w.data ?? '').replaceAll(RegExp('[\u2066-\u2069]'), '');
  return text == '$who · $count';
});

void main() {
  late int broughtBack;
  setUp(() => broughtBack = 0);

  Future<ProviderContainer> open(
    WidgetTester tester, {
    PointedClips? pointed,
    bool still = false,
    LibraryViewMode? mode,
  }) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    if (still) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    final h = ShellHarness(
      library: _library,
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        pointWorkerProvider.overrideWith(() => FakePointing(pointed)),
        bringWindowBackProvider.overrideWithValue(() async => broughtBack++),
      ],
    );
    if (mode != null) {
      await h.store.setString(EmberLibraryNotifier.modeKey, mode.name);
    }
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(EmberShell)));
  }

  Finder glowOn(String title) => find.ancestor(
    of: find.text(title).first,
    matching: find.byType(PointedGlow),
  );

  testWidgets('**the guard**: the clips pointed at glow, the bar names the '
      'assistant and the count, and Clear lets go of both', (tester) async {
    await open(tester, pointed: pointedTwo);
    expect(_bar('Pointed out by Claude Desktop', '2 clips'), findsOneWidget);
    expect(find.byType(PointedGlow), findsNWidgets(2));
    expect(glowOn('Blue Hour'), findsOneWidget);
    expect(glowOn('Dune Song'), findsOneWidget);
    expect(glowOn('Amber Skies'), findsNothing);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pointed out by'), findsNothing);
    expect(find.byType(PointedGlow), findsNothing);
    // Clearing the marks touches nothing in the library.
    expect(find.text('Blue Hour'), findsOneWidget);
  });

  testWidgets('an assistant that gave no name is "your assistant"', (
    tester,
  ) async {
    await open(
      tester,
      pointed: PointedClips(urls: [_library[0].canonicalUrl], serial: 1),
    );
    expect(_bar('Pointed out by your assistant', '1 clip'), findsOneWidget);
  });

  testWidgets('the glow breathes, then rests', (tester) async {
    final c = await open(tester);
    (c.read(pointWorkerProvider.notifier) as FakePointing).point(pointedTwo);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(PointedGlow), findsNWidgets(2));
  });

  testWidgets('**the guard**: the glow is still from the start when the '
      'system asks for less motion', (tester) async {
    final c = await open(tester, still: true);
    (c.read(pointWorkerProvider.notifier) as FakePointing).point(pointedTwo);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(PointedGlow), findsNWidgets(2));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('**the guard**: a pointing brings the window forward to the '
      'library, letting go of a filter that hid every clip pointed at', (
    tester,
  ) async {
    final c = await open(tester);
    c.read(libraryViewProvider.notifier).showTag('sky');
    GoRouter.of(tester.element(find.byType(EmberSidebar))).go('/settings');
    await tester.pumpAndSettle();
    expect(find.byType(LibraryPage), findsNothing);

    (c.read(pointWorkerProvider.notifier) as FakePointing).point(pointedTwo);
    await tester.pumpAndSettle();
    expect(find.byType(LibraryPage), findsOneWidget);
    expect(broughtBack, 1);
    expect(c.read(libraryViewProvider).tags, isEmpty);
    expect(find.byType(PointedGlow), findsNWidgets(2));
  });

  /// The ring around [title]'s glow, and the clip it rings.
  (Rect, Rect) ringOf(WidgetTester tester, String title) => (
    tester.getRect(
      find.descendant(
        of: glowOn(title),
        matching: find.byKey(PointedGlow.ringKey),
      ),
    ),
    tester.getRect(glowOn(title)),
  );

  /// How far [text] stands inside the ring's inner edge, on each side.
  List<double> roomInside(Rect ring, Rect text) {
    final inner = ring.deflate(PointedGlow.ringWidth);
    return [
      text.left - inner.left,
      text.top - inner.top,
      inner.right - text.right,
      inner.bottom - text.bottom,
    ];
  }

  testWidgets('**the guard**: in the grid the ring stands outside the card, '
      'clear of its title, and never reaches the next card', (tester) async {
    await open(tester, pointed: pointedTwo, mode: LibraryViewMode.grid);
    final (ring, card) = ringOf(tester, 'Blue Hour');
    final title = tester.getRect(
      find.descendant(
        of: glowOn('Blue Hour'),
        matching: find.text('Blue Hour'),
      ),
    );
    for (final room in roomInside(ring, title)) {
      expect(room, greaterThanOrEqualTo(MTSpace.xs));
    }
    expect(ring.left, lessThan(card.left));
    expect(ring.right, greaterThan(card.right));
    // Within half the gutter, so two neighbours' rings never meet.
    expect(card.left - ring.left, lessThan(MTSpace.md / 2));
    // Drawn over the gap, not laid out: the card keeps its cell.
    final plain = tester.getRect(
      find.ancestor(
        of: find.text('Amber Skies'),
        matching: find.byType(LibraryItemView),
      ),
    );
    expect(card.size, plain.size);
  });

  testWidgets('**the guard**: in the list the ring stands out to the sides '
      'and leaves room around the title', (tester) async {
    await open(tester, pointed: pointedTwo, mode: LibraryViewMode.list);
    final (ring, row) = ringOf(tester, 'Dune Song');
    final title = tester.getRect(
      find.descendant(
        of: glowOn('Dune Song'),
        matching: find.text('Dune Song'),
      ),
    );
    for (final room in roomInside(ring, title)) {
      expect(room, greaterThanOrEqualTo(MTSpace.xs));
    }
    expect(ring.left, lessThan(row.left));
    expect(ring.right, greaterThan(row.right));
  });

  Finder arrow(String label) =>
      find.byWidgetPredicate((w) => w is MTIcon && w.semanticLabel == label);

  /// Which of the glows, in the order the list shows them, is the one the
  /// arrows stand on.
  List<bool> marks(WidgetTester tester) => [
    for (final g in tester.widgetList<PointedGlow>(find.byType(PointedGlow)))
      g.current,
  ];

  testWidgets('**the guard**: the arrows step through the clips pointed at '
      'in the order shown, marking the one they stand on, and go round '
      'past either end', (tester) async {
    await open(tester, pointed: pointedThree);
    expect(_bar('Pointed out by Claude Desktop', '3 clips'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(marks(tester), [true, false, false]);

    await tester.tap(arrow('Next clip'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    expect(marks(tester), [false, true, false]);

    await tester.tap(arrow('Next clip'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(marks(tester), [false, false, true]);

    // Past the last comes the first again, as in a find bar.
    await tester.tap(arrow('Next clip'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
    expect(marks(tester), [true, false, false]);

    await tester.tap(arrow('Previous clip'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(marks(tester), [false, false, true]);
  });

  testWidgets('**the guard**: one clip pointed at has no arrows and no '
      'place, and glows at full strength', (tester) async {
    await open(
      tester,
      pointed: PointedClips(urls: [_library[2].canonicalUrl], serial: 1),
    );
    expect(arrow('Next clip'), findsNothing);
    expect(arrow('Previous clip'), findsNothing);
    expect(find.textContaining(' of '), findsNothing);
    expect(marks(tester), [true]);
  });

  testWidgets('F3 steps on and Shift+F3 back from within the library', (
    tester,
  ) async {
    await open(tester, pointed: pointedThree);
    Focus.of(tester.element(arrow('Next clip'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
  });

  testWidgets('stepping keeps still when the system asks for less motion', (
    tester,
  ) async {
    await open(tester, pointed: pointedThree, still: true);
    await tester.tap(arrow('Next clip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(marks(tester), [false, true, false]);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a new pointing starts again from its first clip', (
    tester,
  ) async {
    final c = await open(tester, pointed: pointedThree);
    await tester.tap(arrow('Next clip'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    (c.read(pointWorkerProvider.notifier) as FakePointing).point(
      PointedClips(urls: pointedThree.urls, serial: 3),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
  });
}
