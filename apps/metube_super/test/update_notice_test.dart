import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/home/download_watcher.dart';
import 'package:metube_super/features/home/notifications.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/shell/shell_nav_items.dart';
import 'package:metube_super/features/update/update_pending.dart';
import 'package:metube_super/features/update/update_sheet.dart';
import 'package:metube_super/features/update/update_state.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'device_matrix.dart';

/// **A newer version says so twice**: a notification, once per version,
/// and a dot on Settings until that version is installed or skipped.
const _variant = MTVariant.superApp;
const _marker = 'super';

String _release(String version) => json.encode({
  'tag_name': 'v$version',
  'draft': false,
  'prerelease': false,
  'body': 'Fixes',
  'html_url': 'https://github.com/x/y/releases/tag/v$version',
  'assets': [
    {
      'name': 'MeTube-Lite-v$version.apk',
      'browser_download_url': 'https://github.com/x/y/releases/lite.apk',
      'size': 12582912,
    },
    {
      'name': 'MeTube-Super-v$version.apk',
      'browser_download_url': 'https://github.com/x/y/releases/super.apk',
      'size': 12582912,
    },
  ],
});

typedef _Posted = ({String title, String body, String channelName});

/// Posts nothing; remembers what it was asked to.
class _Notices extends DownloadNotifications {
  var permitted = true;
  final posted = <_Posted>[];
  final cancelled = <int>[];
  String? launch;
  void Function(String payload)? onTap;

  @override
  Future<void> init({void Function(String itemKey)? onOpenItem}) async =>
      onTap = onOpenItem;

  @override
  Future<void> requestPermission() async {}

  @override
  Future<bool> allowed() async => permitted;

  @override
  Future<void> showUpdate({
    required String title,
    required String body,
    required String channelName,
  }) async => posted.add((title: title, body: body, channelName: channelName));

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  Future<String?> launchPayload() async => launch;
}

void main() {
  late MemoryKeyValueStore store;
  late _Notices notices;
  late String latest;

  setUp(() {
    store = MemoryKeyValueStore();
    notices = _Notices();
    latest = '9.9.9';
    PackageInfo.setMockInitialValues(
      appName: 'MeTube',
      packageName: 'com.yasir.test',
      version: '2.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  /// One run of the app over the same storage. Watching the pending version
  /// is what the shell does from its first frame.
  ProviderContainer run({String locale = 'en'}) {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(store),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(
          SuperSettings(localeCode: locale),
        ),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
        notificationsProvider.overrideWithValue(notices),
        updateCacheDirProvider.overrideWith((ref) => Directory.systemTemp.path),
        updateCheckerProvider.overrideWithValue(
          UpdateChecker(
            assetMarker: _marker,
            fetch: (_) async => _release(latest),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(updatePendingProvider, (_, _) {});
    return c;
  }

  /// The next launch is far enough on for the check to be due again.
  Future<void> aDayLater() => store.remove(UpdatePrefs.lastCheckKey);

  UpdateNotifier update(ProviderContainer c) =>
      c.read(updateControllerProvider.notifier);

  String? dotOf(ProviderContainer c, [String locale = 'en']) => shellNavItems(
    lookupMTLocalizations(Locale(locale)),
    newVersion: c.read(updatePendingProvider),
  ).last.dot;

  group('the notification', () {
    test('**the guard**: the check the app makes by itself posts one, in the '
        'app\'s language, in a channel of its own', () async {
      final c = run(locale: 'ar');
      await update(c).checkSilently();
      await pumpEventQueue();
      final ar = lookupMTLocalizations(const Locale('ar'));
      expect(notices.posted, [
        (
          title: ar.updateVersionAvailable('9.9.9'),
          body: ar.updateNoticeBody,
          channelName: ar.updates,
        ),
      ]);
      expect(
        DownloadNotifications.updatesChannelId,
        isNot(DownloadNotifications.resultChannelId),
      );
    });

    test('**the guard**: a version is told of once, however many launches '
        'find it, and a newer one is told of again', () async {
      await update(run()).checkSilently();
      await pumpEventQueue();
      expect(notices.posted, hasLength(1));

      await aDayLater();
      final second = run();
      await update(second).checkSilently();
      await pumpEventQueue();
      expect(second.read(updatePendingProvider), '9.9.9');
      expect(notices.posted, hasLength(1));

      latest = '10.0.0';
      await aDayLater();
      await update(run()).checkSilently();
      await pumpEventQueue();
      expect(notices.posted, hasLength(2));
      expect(notices.posted.last.title, 'Version 10.0.0 is available');
    });

    test('**the guard**: a check asked for by hand posts nothing, since its '
        'answer is already on screen', () async {
      final c = run();
      await update(c).checkNow();
      await pumpEventQueue();
      expect(c.read(updatePendingProvider), '9.9.9');
      expect(notices.posted, isEmpty);
    });

    test('**the guard**: without leave to notify nothing is posted and the '
        'dot alone says it; leave given later gets the notification', () async {
      notices.permitted = false;
      final c = run();
      await update(c).checkSilently();
      await pumpEventQueue();
      expect(notices.posted, isEmpty);
      expect(dotOf(c), 'Version 9.9.9 is available');

      notices.permitted = true;
      await aDayLater();
      await update(run()).checkSilently();
      await pumpEventQueue();
      expect(notices.posted, hasLength(1));
    });

    test(
      'the automatic check switched off: no notification and no dot',
      () async {
        await store.setBool(UpdatePrefs.autoCheckKey, false);
        final c = run();
        await update(c).checkSilently();
        await pumpEventQueue();
        expect(notices.posted, isEmpty);
        expect(dotOf(c), isNull);
      },
    );

    test('a skipped version is neither announced nor marked', () async {
      await store.setString(UpdatePrefs.skippedVersionKey, '9.9.9');
      final c = run();
      await update(c).checkSilently();
      await pumpEventQueue();
      expect(notices.posted, isEmpty);
      expect(dotOf(c), isNull);
    });

    test('**the guard**: a notifications plugin that throws never breaks the '
        'check that found the version', () async {
      final c = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(store),
          prefsMutexProvider.overrideWithValue(PrefsMutex()),
          initialSettingsProvider.overrideWithValue(const SuperSettings()),
          // The real one: there is no plugin under a test.
          notificationsProvider.overrideWithValue(DownloadNotifications()),
          updateCheckerProvider.overrideWithValue(
            UpdateChecker(
              assetMarker: _marker,
              fetch: (_) async => _release(latest),
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(updatePendingProvider, (_, _) {});
      await update(c).checkSilently();
      await pumpEventQueue();
      expect(c.read(updateControllerProvider).phase, UpdatePhase.available);
      expect(c.read(updatePendingProvider), '9.9.9');
    });
  });

  group('the dot on Settings', () {
    test('no update, no dot', () {
      expect(dotOf(run()), isNull);
      expect(
        shellNavItems(lookupMTLocalizations(const Locale('en'))).last.dot,
        isNull,
      );
    });

    test('**the guard**: a version found puts the dot on Settings alone, and '
        'says which version to a screen reader', () async {
      final c = run();
      await update(c).checkSilently();
      await pumpEventQueue();
      final items = shellNavItems(
        lookupMTLocalizations(const Locale('ar')),
        newVersion: c.read(updatePendingProvider),
      );
      expect(items.map((i) => i.dot), [null, null, 'الإصدار 9.9.9 متاح']);
    });

    test('**the guard**: "Later" puts the sheet away and the dot stays, with '
        'the notification', () async {
      final c = run();
      await update(c).checkSilently();
      await pumpEventQueue();
      update(c).dismiss();
      await pumpEventQueue();
      // The release is forgotten for this run, as it always was.
      expect(c.read(updateControllerProvider).release, isNull);
      expect(dotOf(c), 'Version 9.9.9 is available');
      expect(notices.cancelled, isEmpty);
    });

    test('**the guard**: skipping the version takes the dot away, and the '
        'notification with it', () async {
      final c = run();
      await update(c).checkSilently();
      await pumpEventQueue();
      await update(c).skipCurrent();
      await pumpEventQueue();
      expect(dotOf(c), isNull);
      expect(notices.cancelled, [DownloadNotifications.updateId]);
    });

    test('**the guard**: skipped after "Later" and a second look, the dot '
        'goes all the same', () async {
      final c = run();
      await update(c).checkSilently();
      update(c).dismiss();
      await pumpEventQueue();
      await update(c).checkNow();
      await pumpEventQueue();
      expect(dotOf(c), isNotNull);
      await update(c).skipCurrent();
      await pumpEventQueue();
      expect(dotOf(c), isNull);
    });

    test('a check asked for that finds nothing newer after all ends the '
        'offer', () async {
      final c = run();
      await update(c).checkSilently();
      update(c).dismiss();
      await pumpEventQueue();
      // The release was withdrawn: the newest is the one running.
      latest = '2.0.0';
      await update(c).checkNow();
      await pumpEventQueue();
      expect(dotOf(c), isNull);
      expect(notices.cancelled, [DownloadNotifications.updateId]);
    });

    test('**the guard**: the shell watches the version on offer and hands it '
        'to its places', () {
      final shell = File('lib/features/shell/shell_screen.dart')
          .readAsStringSync();
      expect(shell, contains('ref.watch(updatePendingProvider)'));
      expect(shell, contains('shellNavItems(l10n, newVersion:'));
    });

    for (final brightness in Brightness.values) {
      testWidgets('**device matrix**: the dot overflows nothing on any '
          'device, in the bar or the rail ($brightness)', (tester) async {
        for (final locale in const ['ar', 'en']) {
          final l10n = lookupMTLocalizations(Locale(locale));
          for (final chosen in const [0, 2]) {
            await expectNoOverflow(
              tester,
              () => MaterialApp(
                theme: mtTheme(_variant, brightness),
                home: Directionality(
                  textDirection: locale == 'ar'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: MTAdaptiveScaffold(
                    items: shellNavItems(l10n, newVersion: '9.9.9'),
                    selectedIndex: chosen,
                    onSelected: (_) {},
                    body: const SizedBox.expand(),
                  ),
                ),
              ),
            );
            expect(find.byKey(MTNavDot.dotKey), findsOneWidget);
          }
        }
      });
    }
  });

  group('a tap on the notification', () {
    late WidgetRef ref;
    final navigator = GlobalKey<NavigatorState>();

    /// The app with nothing above its first screen, and [c] told where its
    /// navigator is.
    Future<ProviderContainer> app(WidgetTester tester) async {
      final c = ProviderContainer(
        parent: run(),
        overrides: [
          updateNoticeNavigatorProvider.overrideWithValue(
            () => navigator.currentContext,
          ),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            navigatorKey: navigator,
            theme: mtTheme(_variant, Brightness.light),
            locale: const Locale('en'),
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, widgetRef, _) {
                ref = widgetRef;
                return const Scaffold();
              },
            ),
          ),
        ),
      );
      return c;
    }

    /// Lets the check, the frame the tap waits for, and the sheet's own
    /// arrival all pass, whichever zone each was started in.
    Future<void> settle(WidgetTester tester) async {
      for (var round = 0; round < 3; round++) {
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('**the guard**: it opens the update sheet', (tester) async {
      final c = await app(tester);
      await tester.runAsync(update(c).checkSilently);
      expect(
        openUpdateNotice(ref, DownloadNotifications.updatePayload),
        isTrue,
      );
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
      expect(find.text('Version 9.9.9 is available'), findsOneWidget);
    });

    testWidgets('**the guard**: after "Later" it looks again and then opens '
        'the sheet, without a second notification', (tester) async {
      final c = await app(tester);
      await tester.runAsync(update(c).checkSilently);
      update(c).dismiss();
      await settle(tester);
      expect(c.read(updateControllerProvider).release, isNull);
      expect(notices.posted, hasLength(1));

      openUpdateNotice(ref, DownloadNotifications.updatePayload);
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
      expect(notices.posted, hasLength(1));
    });

    testWidgets('**the guard**: a sheet already up is not raised a second '
        'time', (tester) async {
      final c = await app(tester);
      await tester.runAsync(update(c).checkSilently);
      showUpdateSheet(navigator.currentContext!);
      await tester.pumpAndSettle();
      openUpdateNotice(ref, DownloadNotifications.updatePayload);
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
    });

    testWidgets('**the guard**: one tap reported twice in the same moment '
        'raises one sheet', (tester) async {
      final c = await app(tester);
      await tester.runAsync(update(c).checkSilently);
      openUpdateNotice(ref, DownloadNotifications.updatePayload);
      openUpdateNotice(ref, DownloadNotifications.updatePayload);
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
      // And the next tap, later, is answered again.
      Navigator.of(navigator.currentContext!).pop();
      await tester.pumpAndSettle();
      expect(find.byType(UpdateSheet), findsNothing);
      openUpdateNotice(ref, DownloadNotifications.updatePayload);
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
    });

    testWidgets('any other notification is left to its own handler', (
      tester,
    ) async {
      await app(tester);
      expect(openUpdateNotice(ref, 'https://youtu.be/abc'), isFalse);
      expect(openUpdateNotice(ref, 'ai:summary:https://youtu.be/abc'), isFalse);
      await settle(tester);
      expect(find.byType(UpdateSheet), findsNothing);
    });

    testWidgets('**the guard**: starting the app wires a tap on the running '
        'app to the sheet', (tester) async {
      final c = await app(tester);
      await tester.runAsync(update(c).checkSilently);
      await tester.runAsync(() => initDownloadNotifications(ref));
      await settle(tester);
      // Opened from the launcher: nothing is raised by itself here.
      expect(find.byType(UpdateSheet), findsNothing);

      notices.onTap!(DownloadNotifications.updatePayload);
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
    });

    testWidgets('**the guard**: a tap that started the app opens the sheet '
        'too, looking for the version first', (tester) async {
      final c = await app(tester);
      notices.launch = DownloadNotifications.updatePayload;
      expect(c.read(updateControllerProvider).release, isNull);
      await tester.runAsync(() => initDownloadNotifications(ref));
      await settle(tester);
      expect(find.byType(UpdateSheet), findsOneWidget);
      expect(notices.posted, isEmpty);
    });

    testWidgets('the notification of a download that started the app raises '
        'no update sheet', (tester) async {
      await app(tester);
      notices.launch = 'https://youtu.be/abc';
      await tester.runAsync(() => initDownloadNotifications(ref));
      await settle(tester);
      expect(find.byType(UpdateSheet), findsNothing);
    });
  });
}
