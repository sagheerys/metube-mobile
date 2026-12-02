import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/notices.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/settings/updates_pane.dart';
import 'package:metube_desktop/shell/shell_layout.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:metube_desktop/shell/sidebar_items.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

/// **A newer version says so twice**: a dot on Settings in the sidebar
/// until it is installed or skipped, and a Windows notification, once per
/// version, when the window is not there to show its own notice.
String _latest(String version) => jsonEncode({
  'tag_name': 'v$version',
  'body': '## Fixed\n- Faster start.',
  'assets': [
    {
      'name': installerNameFor(version),
      'browser_download_url':
          'https://github.com/x/y/releases/download/v1/setup.exe',
      'size': 28000000,
    },
  ],
});

/// Windows' notifications, recording what they were asked to show.
class _Notices implements NoticePort {
  final shown = <EmberNotice>[];

  @override
  Future<void> show(EmberNotice notice) async => shown.add(notice);
}

/// A version already found, for a window that opens with the dot showing.
class _Found extends UpdateNotifier {
  @override
  UpdateState build() => UpdateState(
    phase: UpdatePhase.available,
    release: UpdateRelease.tryParse(
      _latest('0.2.0'),
      assetMarker: 'ember',
      extension: '.exe',
    ),
  );
}

void main() {
  late _Notices notices;
  late bool inFront;
  late int broughtBack;

  setUp(() {
    notices = _Notices();
    inFront = false;
    broughtBack = 0;
  });

  /// The app as it starts, with 0.1.0 running and [latest] published.
  ShellHarness harness({
    String latest = '0.2.0',
    bool atStart = false,
    ShellLayout layout = const ShellLayout(),
    List<Override> overrides = const [],
  }) => ShellHarness(
    library: const [],
    layout: layout,
    server: ServerConfig(baseUrl: 'http://nas:8081'),
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      offerWhatsNewProvider.overrideWithValue(atStart),
      noticePortProvider.overrideWithValue(notices),
      windowInFrontProvider.overrideWithValue(() async => inFront),
      bringWindowBackProvider.overrideWithValue(() async => broughtBack++),
      updateCheckerProvider.overrideWithValue(
        UpdateChecker(
          assetMarker: 'ember',
          assetExtension: '.exe',
          fetch: (_) async => _latest(latest),
        ),
      ),
      ...overrides,
    ],
  );

  Future<void> start(WidgetTester tester, ShellHarness h) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
  }

  /// Lets the start-up check, which reads the store, finish between frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  SidebarItem settings(WidgetTester tester) => tester.widget<SidebarItem>(
    find.byWidgetPredicate(
      (w) => w is SidebarItem && w.icon == MTIcons.settings,
    ),
  );

  Finder dot() => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is SidebarItem && w.icon == MTIcons.settings,
    ),
    matching: find.byKey(MTNavDot.dotKey),
  );

  group('the dot on Settings', () {
    testWidgets('**the guard**: a version found keeps a dot on Settings until '
        'it is skipped, in the accent, and on no other place', (tester) async {
      final h = harness();
      await start(tester, h);
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/updates');
      await tester.pumpAndSettle();
      expect(settings(tester).dot, isNull);
      expect(find.byKey(MTNavDot.dotKey), findsNothing);

      await tester.tap(find.text('Check now'));
      await settle(tester);
      expect(settings(tester).dot, 'Version 0.2.0 is available');
      expect(dot(), findsOneWidget);
      expect(find.byKey(MTNavDot.dotKey), findsOneWidget);
      final palette = MTThemeX.of(tester.element(find.byType(EmberSidebar)))
          .palette;
      final mark = tester.widget<DecoratedBox>(
        find.descendant(of: dot(), matching: find.byType(DecoratedBox)),
      );
      expect((mark.decoration as ShapeDecoration).color, palette.accent);
      // On the chosen place's filled face: Settings is where we are.
      expect(
        find.descendant(
          of: find.byType(EmberSidebar),
          matching: find.byWidgetPredicate(
            (w) => w is MTIcon && w.icon == MTIcons.settingsFill,
          ),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Skip this version'));
      await settle(tester);
      expect(settings(tester).dot, isNull);
      expect(find.byKey(MTNavDot.dotKey), findsNothing);
    });

    testWidgets('**the guard**: the narrow sidebar shows the dot too, and a '
        'screen reader hears which version waits', (tester) async {
      final handle = tester.ensureSemantics();
      final h = harness(
        layout: const ShellLayout(sidebarNarrow: true),
        overrides: [updateProvider.overrideWith(_Found.new)],
      );
      await start(tester, h);
      expect(dot(), findsOneWidget);
      final place = tester.getSemantics(
        find.byWidgetPredicate(
          (w) => w is SidebarItem && w.icon == MTIcons.settings,
        ),
      );
      expect(place.label, contains('Settings'));
      expect(place.value, 'Version 0.2.0 is available');
      handle.dispose();
    });

    testWidgets('**window matrix**: the dot overflows nothing at any window '
        'size, language or text size', (tester) async {
      await expectNoOverflow(
        tester,
        () =>
            harness(overrides: [updateProvider.overrideWith(_Found.new)]).app(),
        then: (tester) async => expect(dot(), findsOneWidget),
      );
    });
  });

  group('the Windows notification', () {
    testWidgets('**the guard**: found at start with the window away, it is '
        'said once, and a click opens the Updates section', (tester) async {
      final h = harness(atStart: true);
      await start(tester, h);
      await settle(tester);
      expect(notices.shown, hasLength(1));
      expect(notices.shown.single.title, 'Version 0.2.0 is available');
      expect(notices.shown.single.body, 'Open the app to install it.');
      expect(await h.store.getString(UpdatePrefs.notifiedVersionKey), '0.2.0');
      expect(settings(tester).dot, 'Version 0.2.0 is available');

      notices.shown.single.onClick!();
      await settle(tester);
      expect(broughtBack, 1);
      expect(find.byType(UpdatesPane), findsOneWidget);
      // The notice inside the window, left to run out.
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
    });

    testWidgets('**the guard**: the next start finds the same version and '
        'says nothing more; a newer one is said again', (tester) async {
      final again = harness(atStart: true);
      await again.store.setString(UpdatePrefs.notifiedVersionKey, '0.2.0');
      await start(tester, again);
      await settle(tester);
      expect(notices.shown, isEmpty);
      expect(settings(tester).dot, 'Version 0.2.0 is available');
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();

      final newer = harness(atStart: true, latest: '0.3.0');
      await newer.store.setString(UpdatePrefs.notifiedVersionKey, '0.2.0');
      await tester.pumpWidget(
        KeyedSubtree(key: UniqueKey(), child: newer.app()),
      );
      await tester.pumpAndSettle();
      await settle(tester);
      expect(notices.shown.single.title, 'Version 0.3.0 is available');
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
    });

    testWidgets('**the guard**: with the window in front its own notice says '
        'it, and Windows is not asked to', (tester) async {
      inFront = true;
      final h = harness(atStart: true);
      await start(tester, h);
      await settle(tester);
      expect(notices.shown, isEmpty);
      // Not counted as told: a start into the tray still gets it.
      expect(await h.store.getString(UpdatePrefs.notifiedVersionKey), isNull);
      expect(find.text('Version 0.2.0 is available'), findsOneWidget);
      expect(settings(tester).dot, 'Version 0.2.0 is available');
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
    });

    testWidgets('the notification speaks the app\'s language', (tester) async {
      ShellHarness.useArabic(tester);
      final h = harness(atStart: true);
      await start(tester, h);
      await settle(tester);
      final ar = lookupMTLocalizations(const Locale('ar'));
      expect(notices.shown.single.title, ar.updateVersionAvailable('0.2.0'));
      expect(notices.shown.single.body, ar.updateNoticeBody);
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
    });

    testWidgets('a check asked for from the Updates section asks nothing of '
        'Windows', (tester) async {
      final h = harness();
      await start(tester, h);
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/updates');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check now'));
      await settle(tester);
      expect(settings(tester).dot, isNotNull);
      expect(notices.shown, isEmpty);
    });
  });
}
