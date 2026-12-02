import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/library/library_screen.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:mt_media/library.dart';

import 'device_matrix.dart';

/// **The whole library on every shape (2026-10-10)**: each view mode, in
/// both languages, across the device matrix's phones, tablets and
/// foldables and its three font scales. The tablet layouts change with the
/// width, so a shape nobody here owns is where they would break first.
void main() {
  const titles = [
    'Homelab Hour — Ep. 12: Backups that actually restore, and the ones that do not',
    'رحلة إلى جبال السروات في موسم الضباب مع عدسة الجنوب',
    'Amber Skies',
    'القهوة السعودية: الطريقة الكاملة من التحميص إلى التقديم',
    'Mechanical Keyboards, Explained',
    'Night Drive Through the Old City',
  ];

  HistoryResponse history() => HistoryResponse(
    done: [
      for (var i = 0; i < 12; i++)
        HistoryItem(
          id: '$i',
          canonicalUrl: 'https://www.youtube.com/watch?v=item$i',
          title: titles[i % titles.length],
          uploader: i.isEven ? 'Homelab Hour' : 'عدسة الجنوب',
          filename: 'item$i.${i % 3 == 0 ? 'mp3' : 'mp4'}',
          status: ItemStatus.completed,
          timestamp: DateTime(2026, 10, 10).subtract(Duration(hours: i * 7)),
          sizeBytes: 1000000 * (i + 1) * 37,
        ),
    ],
  );

  Future<Widget Function()> hostFor(LibraryViewMode mode, Locale locale) async {
    final store = MemoryKeyValueStore();
    await store.setString('library_view_mode', mode.name);
    return () {
      final container = ProviderContainer(
        overrides: [
          keyValueStoreProvider.overrideWithValue(store),
          secretStoreProvider.overrideWithValue(MemorySecretStore()),
          prefsMutexProvider.overrideWithValue(PrefsMutex()),
          initialSettingsProvider.overrideWithValue(
            const SuperSettings(activeUrl: 'http://nas.local:8081'),
          ),
          historyProvider.overrideWith((ref) async => history()),
        ],
      );
      addTearDown(container.dispose);
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          home: const LibraryScreen(),
        ),
      );
    };
  }

  testWidgets('**the guard**: back during a selection undoes the selection '
      'and stays, rather than leaving the app', (tester) async {
    final host = await hostFor(LibraryViewMode.list, const Locale('en'));
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(LibraryScreen)),
    );
    c
        .read(libraryViewProvider.notifier)
        .toggleSelected('https://www.youtube.com/watch?v=item0');
    await tester.pumpAndSettle();
    expect(c.read(libraryViewProvider).selecting, isTrue);
    // The system back button; true when the app kept it.
    final kept = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(kept, isTrue);
    expect(c.read(libraryViewProvider).selecting, isFalse);
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  for (final mode in LibraryViewMode.values) {
    testWidgets('**device matrix**: the ${mode.name} mode never overflows', (
      tester,
    ) async {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        final host = await tester.runAsync(() => hostFor(mode, locale));
        await expectNoOverflow(tester, host!);
      }
    });
  }

  testWidgets('the items really are on screen, not an empty state', (
    tester,
  ) async {
    final host = await tester.runAsync(
      () => hostFor(LibraryViewMode.list, const Locale('en')),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host!());
    await tester.pumpAndSettle();
    expect(find.byType(MTMediaRow), findsWidgets);
  });
}
