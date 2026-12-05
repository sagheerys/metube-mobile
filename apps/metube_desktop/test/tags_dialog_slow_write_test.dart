import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/features/clip/tags_dialog.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

/// A store whose writes take as long as [delay]: a busy disk, or another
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

/// **A tag ticked for many clips is written one clip at a time**, and the
/// dialog can be closed before the last. Its `ref` dies with it, so the
/// clips after that point used to stay without the tag, and the library
/// never refreshed for the ones that had it.
void main() {
  testWidgets('closing the dialog mid-way still tags every chosen clip and '
      'refreshes the library', (tester) async {
    final kv = _SlowStore();
    final tags = TagsIndex(store: kv, mutex: PrefsMutex());
    await tags.put('https://x/a', ['news']);
    var libraryReads = 0;
    final container = ProviderContainer(
      overrides: [
        tagsIndexProvider.overrideWithValue(tags),
        libraryItemsProvider.overrideWith((ref) async {
          libraryReads++;
          return const <LibraryItem>[];
        }),
      ],
    );
    addTearDown(container.dispose);
    // Watched as the library page watches it, so a refresh shows.
    container.listen(libraryItemsProvider, (_, _) {});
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
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTagsDialogFor(context, urls),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final before = libraryReads;

    kv.delay = const Duration(seconds: 5);
    await tester.tap(find.text('news'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pump(const Duration(seconds: 20));
    await tester.pump();

    for (final url in urls) {
      expect(await tags.tagsOf(url), ['news'], reason: url);
    }
    expect(libraryReads, greaterThan(before));
  });
}
