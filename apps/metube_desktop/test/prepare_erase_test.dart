import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/prepare_worker.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import 'speech_test.dart' show until;
import 'support/temp_dir.dart';

const _kids = 'https://www.youtube.com/watch?v=kids0001';
const _talk = 'https://www.youtube.com/watch?v=talk0001';

/// "Erase frames" erases the prepared clips on disk. The companion would
/// keep answering from a ready status left behind for a day, so preparing
/// the clip again would do nothing.
void main() {
  late Directory dir, data;
  late PrepareFiles files;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_erase_');
    data = Directory('${dir.path}/data')..createSync();
    files = PrepareFiles(data);
  });
  tearDown(() => removeTempDir(dir));

  ProviderContainer make() {
    final library = [
      for (final (url, folder) in [(_kids, 'Kids'), (_talk, 'Talks')])
        LibraryItem(
          canonicalUrl: url,
          title: folder,
          onServer: false,
          localPath: '${dir.path}/$folder.mp4',
          serverFilename: '$folder/$folder.mp4',
        ),
    ];
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        libraryItemsProvider.overrideWith((ref) async => library),
        playlistsProvider.overrideWith((ref) async => const []),
        transcriptStoreProvider.overrideWithValue(null),
        apiClientProvider.overrideWithValue(null),
        linkDataFolderProvider.overrideWithValue(data),
        initialLinkSettingsProvider.overrideWithValue(
          const LinkSettings(on: true, whole: true, prepare: true),
        ),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}/log.txt'),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(prepareWorkerProvider, (_, _) {});
    return c;
  }

  /// A clip prepared and ready until tomorrow, as its folder holds it.
  Future<String> ready(String url) async {
    final id = clipIdFor(url);
    final now = DateTime.now().toUtc();
    await files.writeStatus(
      PrepareStatus(
        clip: id,
        state: PrepareState.ready,
        askedAt: now,
        preparedAt: now,
        expiresAt: now.add(PrepareLimits.frameLife),
        frames: const [0],
      ),
    );
    File('${files.folderOf(id).path}/000000000.jpg').writeAsBytesSync([1]);
    return id;
  }

  test('**the guard**: a clip this window does not show is erased too, '
      'so preparing it again prepares it', () async {
    final shown = await ready(_talk);
    final c = make();
    // The worker has looked once, and shows the clip it found.
    await until(() => c.read(prepareWorkerProvider).containsKey(shown));
    // Prepared since by another Ember window, so not shown in this one.
    final unseen = await ready(_kids);
    expect(c.read(prepareWorkerProvider).containsKey(unseen), isFalse);
    await c.read(prepareWorkerProvider.notifier).eraseFrames();
    expect(files.folderOf(unseen).existsSync(), isFalse);
    expect(files.folderOf(shown).existsSync(), isFalse);
    expect(c.read(prepareWorkerProvider), isEmpty);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('what is not a clip folder is left alone', () async {
    final c = make();
    await until(() => files.alive.existsSync());
    final other = Directory('${files.prepared.path}/notes')
      ..createSync(recursive: true);
    await c.read(prepareWorkerProvider.notifier).eraseFrames();
    expect(other.existsSync(), isTrue);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
