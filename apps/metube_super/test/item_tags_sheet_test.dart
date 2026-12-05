import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/playlists/playlists_providers.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/tags/item_tags_sheet.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

/// A store whose writes take as long as [delay]: a busy phone, or another
/// write holding the lock.
class _SlowStore extends MemoryKeyValueStore {
  Duration delay = Duration.zero;

  @override
  Future<void> setString(String key, String value) async {
    // No timer at all when not slowed: the fake clock only moves when
    // pumped.
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return super.setString(key, value);
  }
}

/// **Reported with a fix by Kasull-454 (2026-10-15).** With dozens of tags
/// the chips grew past the sheet and pushed the new-tag field and its
/// button off screen, with no way to reach them. The chips now scroll and
/// the field stays inside the sheet.
void main() {
  testWidgets('with many tags the new-tag field stays on screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 823);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.runAsync(
      () => container.read(tagsIndexProvider).put('https://x/a', [
        for (var i = 0; i < 120; i++) 'tag number $i',
      ]),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () =>
                    showItemTagsSheet(context, ref, const ['https://x/b']),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.text('# tag number 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final field = tester.getRect(find.byType(TextField));
    expect(field.bottom, lessThanOrEqualTo(823));
  });

  testWidgets('**the guard**: past the limit a new tag is refused, said in '
      'the sheet, and a name stops at its length', (tester) async {
    tester.view.physicalSize = const Size(384, 823);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.runAsync(
      () => container.read(tagsIndexProvider).put('https://x/a', [
        for (var i = 0; i < MTConstants.maxTags; i++) 't$i',
      ]),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: const Locale('en'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () =>
                    showItemTagsSheet(context, ref, const ['https://x/b']),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'x' * 40);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      hasLength(MTConstants.maxTagLength),
    );
    await tester.enterText(find.byType(TextField), 'one too many');
    await tester.tap(find.text('Create'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('up to ${MTConstants.maxTags} tags'),
      findsOneWidget,
    );
    final all = await tester.runAsync(
      () => container.read(tagsIndexProvider).allTagsWithCounts(),
    );
    expect(all!.keys, isNot(contains('one too many')));

    // A tag that already exists is still put on: the limit is on new ones.
    await tester.enterText(find.byType(TextField), 't3');
    await tester.tap(find.text('Create'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    final tagsOfB = await tester.runAsync(
      () => container.read(tagsIndexProvider).tagsOf('https://x/b'),
    );
    expect(tagsOfB, contains('t3'));
    // Writing a tag sets off the library's refresh timer; let it run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
  testWidgets('**the guard**: closing the sheet while a tag is still being '
      'written to a selection tags every clip and refreshes the library', (
    tester,
  ) async {
    final kv = _SlowStore();
    final mutex = PrefsMutex();
    final tags = TagsIndex(store: kv, mutex: mutex);
    await tags.put('https://x/a', ['news']);
    final container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(mutex),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_test.log'),
        ),
        tagsIndexProvider.overrideWithValue(tags),
      ],
    );
    addTearDown(container.dispose);
    const urls = ['https://x/b', 'https://x/c', 'https://x/d'];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: const Locale('en'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showItemTagsSheet(context, ref, urls),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // Counted once, as the tags screen does; a missed refresh keeps it.
    container.listen(tagCountsProvider, (_, _) {});
    await tester.pump();
    expect(container.read(tagCountsProvider).valueOrNull, {'news': 1});

    kv.delay = const Duration(seconds: 5);
    await tester.tap(find.text('# news'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    await tester.pump(const Duration(seconds: 20));
    await tester.pump();

    for (final url in urls) {
      expect(await tags.tagsOf(url), ['news'], reason: url);
    }
    expect(container.read(tagCountsProvider).valueOrNull, {'news': 4});
    // Writing a tag sets off the library's refresh timer; let it run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
