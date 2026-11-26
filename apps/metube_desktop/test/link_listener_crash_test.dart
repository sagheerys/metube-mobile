import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/save_requests_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart' show clipIdFor;
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'speech_test.dart' show until;

final _itemsTick = StateProvider((ref) => 0);
final _indexTick = StateProvider((ref) => 0);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_listen_'));
  tearDown(() async {
    // The log file is let go a moment after the container closes.
    for (var tries = 0; ; tries++) {
      try {
        dir.deleteSync(recursive: true);
        return;
      } on FileSystemException {
        if (tries >= 20) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  // The window went grey on the owner's computer two seconds after the
  // automatic tags of a new clip were saved: the save requests read the
  // link's scope from inside a library listener, and that read rebuilt the
  // link's view of the library while it was itself refreshing what it
  // reads, which Riverpod refuses ("Concurrent modification during
  // iteration").
  test('**the guard**: the library changing while the link reads it does '
      'not break the window', () async {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        libraryItemsProvider.overrideWith((ref) async {
          final tick = ref.watch(_itemsTick);
          return [
            LibraryItem(
              canonicalUrl: 'https://www.youtube.com/watch?v=tags$tick',
              title: 'Tagged $tick',
              onServer: true,
              serverFilename: 'Tagged $tick.mp4',
            ),
          ];
        }),
        transcriptIndexProvider.overrideWith((ref) async {
          ref.watch(_indexTick);
          return TranscriptIndex();
        }),
        playlistsProvider.overrideWith((ref) async => const []),
        transcriptStoreProvider.overrideWithValue(null),
        apiClientProvider.overrideWithValue(null),
        linkDataFolderProvider.overrideWithValue(dir),
        initialLinkSettingsProvider.overrideWithValue(
          const LinkSettings(on: true, whole: true, save: true),
        ),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}/log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    // Watched as the shell and the link page watch them.
    c
      ..listen(pendingSavesProvider, (_, _) {})
      ..listen(linkEntriesProvider, (_, _) {})
      ..listen(linkScopeIdsProvider, (_, _) {});
    await until(() => c.read(linkScopeIdsProvider) != null);

    // New transcripts arrive (the link's view must be made again), then
    // the tags are saved (the library must be read again), and the link's
    // view is read before either was.
    c.read(_indexTick.notifier).state++;
    await c.read(transcriptIndexProvider.future);
    c.read(_itemsTick.notifier).state++;
    expect(() => c.read(linkEntriesProvider), returnsNormally);

    await until(
      () =>
          c
              .read(linkScopeIdsProvider)
              ?.contains(clipIdFor('https://www.youtube.com/watch?v=tags1')) ??
          false,
    );
  });
}
