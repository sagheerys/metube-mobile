import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/link/point_worker.dart';
import 'package:metube_desktop/data/notices.dart';
import 'package:metube_desktop/features/library/library_page.dart';
import 'package:metube_desktop/features/library/library_state.dart';
import 'package:metube_desktop/features/library/pointed.dart';
import 'package:metube_desktop/shell/ember_shell.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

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
}
