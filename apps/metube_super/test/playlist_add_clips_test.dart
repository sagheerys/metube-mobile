import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/playlists/playlist_add_clips.dart';
import 'package:metube_super/features/playlists/playlist_add_clips_screen.dart';
import 'package:metube_super/features/playlists/playlist_details_screen.dart';
import 'package:metube_super/features/playlists/playlists_providers.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_media/mt_media.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';
import 'playback_test_doubles.dart';

/// **A + on a playlist opens the unified library to choose clips from**:
/// what the playlist holds is marked and cannot be ticked, the rest is
/// added in the order ticked, and the undo takes out exactly what was
/// added.
void main() {
  late MemoryKeyValueStore kv;
  late PrefsMutex mutex;
  late PlaylistsStore store;
  late MTAudioHandler handler;

  LibraryItem clip(
    String key,
    String title, {
    bool audio = false,
    int day = 1,
  }) => LibraryItem(
    canonicalUrl: 'https://v/$key',
    title: title,
    uploader: 'Field Notes',
    onServer: true,
    isAudio: audio,
    timestamp: DateTime(2026, 11, day),
  );

  final library = [
    clip('a', 'Amber Skies', day: 4),
    clip('b', 'Blue Hour', audio: true, day: 3),
    clip('c', 'Cold Harbour', audio: true, day: 2),
    clip('d', 'Dune Road', day: 1),
  ];

  // Outside the test body: the handler starts a periodic save timer in its
  // constructor, and one created inside the test's fake clock outlives it.
  setUp(() {
    kv = MemoryKeyValueStore();
    mutex = PrefsMutex();
    store = PlaylistsStore(store: kv, mutex: mutex);
    handler = MTAudioHandler(
      player: FakeMediaPlayer(),
      resolver: PlaybackSourceResolver(
        endpoint: ServerStreamEndpoint.none,
        fileExists: (_) => false,
      ),
      positions: PlaybackPositionStore(store: kv, mutex: mutex),
      prefs: PlaybackPrefs(store: kv, mutex: mutex),
      stateStore: AudioStateStore(store: kv, mutex: mutex),
      saveInterval: const Duration(hours: 1),
    );
  });

  tearDown(() => handler.dispose());

  List<Override> overrides(List<LibraryItem> items) => [
    audioHandlerProvider.overrideWithValue(handler),
    keyValueStoreProvider.overrideWithValue(kv),
    secretStoreProvider.overrideWithValue(MemorySecretStore()),
    prefsMutexProvider.overrideWithValue(mutex),
    initialSettingsProvider.overrideWithValue(const SuperSettings()),
    playlistsStoreProvider.overrideWithValue(store),
    libraryItemsProvider.overrideWith((ref) async => items),
  ];

  Future<String> openPlaylist(
    WidgetTester tester, {
    List<LibraryItem> holding = const [],
  }) async {
    tester.view.physicalSize = const Size(411, 914);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final playlist = await store.create(
      'Drive',
      items: [for (final item in holding) toPlaylistEntry(item)],
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => PlaylistDetailsScreen(playlistId: playlist.id),
        ),
        GoRoute(
          path: playlistAddClipsRoute,
          builder: (_, state) =>
              PlaylistAddClipsScreen(playlistId: state.pathParameters['id']!),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(library),
        child: MaterialApp.router(
          routerConfig: router,
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return playlist.id;
  }

  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add clips'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistAddClipsScreen), findsOneWidget);
  }

  MTPickMark markOf(WidgetTester tester, String title) =>
      tester.widget<MTPickMark>(
        find.descendant(
          of: find.widgetWithText(MTMediaCard, title),
          matching: find.byType(MTPickMark),
        ),
      );

  /// Long enough for the picker to leave, short of the notice's own time:
  /// settling would run its countdown out and take it away.
  Future<void> settleUnderNotice(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<List<String>> stored(String id) async => [
    for (final entry in (await store.byId(id))!.items) entry.canonicalUrl,
  ];

  testWidgets('**the guard**: what the playlist holds is marked and cannot '
      'be ticked again', (tester) async {
    await openPlaylist(tester, holding: [library[0]]);
    await openPicker(tester);

    expect(markOf(tester, 'Amber Skies').already, isTrue);
    expect(
      find.descendant(
        of: find.widgetWithText(MTMediaCard, 'Amber Skies'),
        matching: find.text('Already added'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Amber Skies'));
    await tester.pumpAndSettle();
    expect(markOf(tester, 'Amber Skies').order, isNull);
    expect(find.text('Add clips'), findsOneWidget);
    expect(markOf(tester, 'Blue Hour').already, isFalse);
  });

  testWidgets('**the guard**: the ticked clips are added in the order '
      'ticked, and a clip ticked again goes to the end', (tester) async {
    final id = await openPlaylist(tester, holding: [library[0]]);
    await openPicker(tester);

    for (final title in ['Cold Harbour', 'Dune Road', 'Blue Hour']) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }
    // Dune Road out and in again: now the last.
    await tester.tap(find.text('Dune Road'));
    await tester.pumpAndSettle();
    expect(markOf(tester, 'Dune Road').order, isNull);
    await tester.tap(find.text('Dune Road'));
    await tester.pumpAndSettle();
    expect(markOf(tester, 'Cold Harbour').order, 1);
    expect(markOf(tester, 'Blue Hour').order, 2);
    expect(markOf(tester, 'Dune Road').order, 3);

    await tester.tap(find.text('Add 3 clips'));
    await settleUnderNotice(tester);
    expect(find.byType(PlaylistAddClipsScreen), findsNothing);
    expect(await stored(id), [
      'https://v/a',
      'https://v/c',
      'https://v/b',
      'https://v/d',
    ]);
    expect(find.text('3 added to the playlist'), findsOneWidget);
    // The page shows them at once.
    expect(find.text('Dune Road'), findsOneWidget);
  });

  testWidgets('**the guard**: undo takes out exactly what was added, not a '
      'clip that reached the playlist meanwhile', (tester) async {
    final id = await openPlaylist(tester, holding: [library[0]]);
    await openPicker(tester);
    await tester.tap(find.text('Cold Harbour'));
    await tester.tap(find.text('Blue Hour'));
    await tester.pumpAndSettle();
    // Another way in while the picker is open (another device's sync):
    // the playlist now holds Cold Harbour of its own.
    await tester.runAsync(
      () => store.addItems(id, [toPlaylistEntry(library[2])]),
    );

    await tester.tap(find.text('Add 2 clips'));
    await settleUnderNotice(tester);
    expect(await stored(id), ['https://v/a', 'https://v/c', 'https://v/b']);
    // One added, so one is named.
    expect(find.text('Added to playlist'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await stored(id), ['https://v/a', 'https://v/c']);
  });

  testWidgets('search and the type narrow the list', (tester) async {
    await openPlaylist(tester);
    await openPicker(tester);
    expect(find.byType(MTMediaCard), findsNWidgets(4));

    await tester.enterText(find.byType(TextField), 'harb');
    await tester.pumpAndSettle();
    expect(find.byType(MTMediaCard), findsOneWidget);
    expect(find.text('Cold Harbour'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Audio'));
    await tester.pumpAndSettle();
    expect(find.text('Blue Hour'), findsOneWidget);
    expect(find.text('Cold Harbour'), findsOneWidget);
    expect(find.text('Amber Skies'), findsNothing);
    expect(find.text('Dune Road'), findsNothing);

    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    expect(find.text('Amber Skies'), findsOneWidget);
    expect(find.text('Blue Hour'), findsNothing);
  });

  testWidgets('an empty playlist offers the picker in its empty state', (
    tester,
  ) async {
    await openPlaylist(tester);
    expect(find.text('Empty playlist'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Add clips'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistAddClipsScreen), findsOneWidget);
  });

  testWidgets('the picker fits every device and text size', (tester) async {
    final long = [
      for (var i = 0; i < 12; i++)
        clip(
          'long$i',
          i.isEven
              ? 'A very long clip title that runs well past one line on a '
                    'small phone, number $i'
              : 'عنوان مقطع طويل جداً يتجاوز سطراً واحداً على جوال صغير، '
                    'رقم $i',
          audio: i.isOdd,
        ),
    ];
    final playlist = await tester.runAsync(
      () => store.create(
        'An evening playlist with a name long enough to be cut short',
        items: [toPlaylistEntry(long.first)],
      ),
    );
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await expectNoOverflow(
        tester,
        () => ProviderScope(
          overrides: overrides(long),
          child: MaterialApp(
            locale: locale,
            theme: mtTheme(MTVariant.superApp, Brightness.light),
            localizationsDelegates: MTLocalizations.localizationsDelegates,
            supportedLocales: MTLocalizations.supportedLocales,
            home: PlaylistAddClipsScreen(playlistId: playlist!.id),
          ),
        ),
      );
    }
  });
}
