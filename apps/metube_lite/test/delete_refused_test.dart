import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_lite/di.dart';
import 'package:metube_lite/features/downloads_library/library_actions.dart';
import 'package:metube_lite/features/downloads_library/library_providers.dart';
import 'package:metube_lite/features/downloads_library/local_item.dart';
import 'package:metube_lite/features/settings/settings_state.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart';

/// A download Android stopped counting as the app's, after its data was
/// cleared or it was installed again, could be played and not deleted.
void main() {
  // Deleting rescans the gallery through a platform channel.
  TestWidgetsFlutterBinding.ensureInitialized();
  const mine = 'https://www.youtube.com/watch?v=aaaaaaaaaaa';
  const old = 'https://www.youtube.com/watch?v=bbbbbbbbbbb';

  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('mtf_lite_refused'));
  tearDown(() => temp.deleteSync(recursive: true));

  LocalItem clip(String url) {
    final file = File('${temp.path}/${url.substring(url.length - 3)}.mp4')
      ..writeAsBytesSync(const [0]);
    return LocalItem(
      key: url,
      path: file.path,
      canonicalUrl: url,
      title: url,
      sizeBytes: 1,
      modified: DateTime(2026, 10, 20),
    );
  }

  /// Android refusing the file of an earlier install, and the user keeping
  /// it in Android's dialog.
  ProviderContainer container(List<LocalItem> items, Set<String> notOurs) {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const LiteSettings()),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${Directory.systemTemp.path}/mtf_lite.log'),
        ),
        localMediaProvider.overrideWith((ref) async => items),
        mediaRemoverProvider.overrideWithValue(
          MTMediaRemover(
            deleteFile: (f) async {
              if (notOurs.contains(f.path)) {
                throw const FileSystemException('No such file or directory');
              }
              await f.delete();
            },
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('**the guard**: a file Android keeps stops nothing: the others go '
      'with all they had, it stays with its own, and the user is told how '
      'many stayed', () async {
    final a = clip(mine);
    final b = clip(old);
    final c = container([a, b], {b.path});
    final tags = c.read(tagsIndexProvider);
    await tags.put(mine, const ['وثائقي']);
    await tags.put(old, const ['وثائقي']);

    await expectLater(
      c.read(libraryActionsProvider).deleteFiles([b, a]),
      throwsA(
        isA<MediaDeleteRefusedException>()
            .having((e) => e.left, 'left', 1)
            .having((e) => e.deleted, 'deleted', 1),
      ),
    );
    expect(File(a.path).existsSync(), isFalse);
    expect(File(b.path).existsSync(), isTrue);
    expect(await tags.tagsOf(mine), isEmpty);
    expect(await tags.tagsOf(old), ['وثائقي']);
  });

  test('every file the app owns: deleted, and nothing said', () async {
    final a = clip(mine);
    final c = container([a], const {});
    expect(await c.read(libraryActionsProvider).deleteFiles([a]), 1);
    expect(File(a.path).existsSync(), isFalse);
  });
}
