import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_lite/di.dart';
import 'package:metube_lite/features/downloads_library/local_item.dart';
import 'package:metube_lite/features/playlists/add_to_playlist_sheet.dart';
import 'package:metube_lite/features/playlists/playlists_providers.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

/// A store whose writes take as long as [delay]: a busy phone, or another
/// write holding the lock.
class _SlowStore extends MemoryKeyValueStore {
  Duration delay = Duration.zero;

  @override
  Future<void> setString(String key, String value) async {
    // No timer at all when not slowed: the test's fake clock only moves
    // when pumped, and setting up happens before anything is pumped.
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return super.setString(key, value);
  }
}

/// **The sheet closes before the clip is written.** Its `ref` and context
/// die with it, so a write slower than the closing animation used to end
/// in a `StateError`: the playlist kept showing its old contents and the
/// confirmation never came.
void main() {
  testWidgets('a write that outlasts the sheet still refreshes the playlists '
      'and says so', (tester) async {
    final kv = _SlowStore();
    final store = PlaylistsStore(store: kv, mutex: PrefsMutex());
    await store.create('Road trip');
    final container = ProviderContainer(
      overrides: [playlistsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    // Watched as the playlists tab watches it, so a missed refresh shows.
    container.listen(playlistsProvider, (_, _) {});
    final clip = LocalItem(
      key: 'https://v/a',
      path: '/music/a.mp4',
      title: 'Amber Skies',
      sizeBytes: 1000,
      modified: DateTime(2026, 11, 4),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: mtTheme(MTVariant.lite, Brightness.light),
          locale: const Locale('en'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showAddToPlaylistSheet(context, ref, [clip]),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    kv.delay = const Duration(seconds: 5);
    await tester.tap(find.text('Road trip'));
    // The sheet is closed and gone while the write is still on its way.
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();

    expect(find.text('Added to playlist'), findsOneWidget);
    final lists = container.read(playlistsProvider).valueOrNull;
    expect(lists!.single.items.single.canonicalUrl, 'https://v/a');
    // The notice runs out on its own.
    await tester.pump(const Duration(seconds: 10));
  });
}
