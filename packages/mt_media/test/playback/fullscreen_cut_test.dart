import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fake_video_platform.dart';

/// Full screen held sideways: the camera hole and the back arrow.
void main() {
  setUp(() {
    VideoPlayerPlatform.instance = FakeVideoPlatform();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );

  MTVideoSession newSession() {
    final store = MemoryKeyValueStore();
    final mutex = PrefsMutex();
    return MTVideoSession(
      resolver: PlaybackSourceResolver(
        endpoint: ServerStreamEndpoint.none,
        fileExists: (_) => true,
      ),
      positions: PlaybackPositionStore(store: store, mutex: mutex),
      prefs: PlaybackPrefs(store: store, mutex: mutex),
      saveInterval: const Duration(hours: 1),
    );
  }

  /// A phone held sideways with its camera hole on the left: 40 points the
  /// screen keeps for itself there.
  Future<MTVideoSession> show(WidgetTester tester, Locale locale) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(left: 120);
    addTearDown(tester.view.reset);
    final session = newSession();
    await tester.runAsync(
      () => session.open(const [
        PlaylistItem(
          canonicalUrl: 'https://x/a',
          title: 'a',
          localPath: '/media/a.mp4',
        ),
      ]),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        home: MTVideoFullscreenPage(session: session),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return session;
  }

  Future<void> leave(WidgetTester tester, MTVideoSession session) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(session.dispose);
  }

  Finder back(WidgetTester tester) {
    final l = MTLocalizations.of(tester.element(find.byType(Scaffold).first));
    return find.byTooltip(l.dismiss);
  }

  testWidgets('**the guard**: the back button keeps clear of the camera '
      'hole, while the picture may run under it', (tester) async {
    final session = await show(tester, const Locale('en'));
    expect(tester.getRect(back(tester)).left, greaterThanOrEqualTo(40));
    await leave(tester, session);
  });

  testWidgets('**the guard**: in Arabic the back arrow points right, the '
      'way the page goes back', (tester) async {
    final session = await show(tester, const Locale('ar'));
    final arrow = tester.widget<MTIconSwap>(
      find.descendant(of: back(tester), matching: find.byType(MTIconSwap)),
    );
    expect(arrow.matchTextDirection, isTrue);
    await leave(tester, session);
  });
}
