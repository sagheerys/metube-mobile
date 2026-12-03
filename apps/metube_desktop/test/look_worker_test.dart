import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/link_snapshot.dart';
import 'package:metube_desktop/data/link/look_worker.dart';
import 'package:metube_desktop/data/link/prepare_worker.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/data/transcripts_data.dart';
import 'package:metube_desktop/di.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';

import 'speech_test.dart' show until;

const _kids = 'https://www.youtube.com/watch?v=kids0001';
const _talk = 'https://www.youtube.com/watch?v=talk0001';

List<int> _frame(int shade) {
  final picture = img.Image(width: 64, height: 36);
  img.fill(picture, color: img.ColorRgb8(shade, shade, shade));
  return img.encodeJpg(picture);
}

/// The closer looks an assistant asks for: frames Ember takes from one
/// second to another of a clip, on one sheet.
void main() {
  late Directory dir, data;
  late LookFiles looks;
  late List<(Duration, Duration, Duration)> taken;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ember_look_');
    data = Directory('${dir.path}/data')..createSync();
    looks = LookFiles(data);
    taken = [];
  });
  tearDown(() async {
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

  ProviderContainer make(LinkSettings settings, {KeyValueStore? store}) {
    final library = [
      for (final (url, folder) in [(_kids, 'Kids'), (_talk, 'Talks')])
        LibraryItem(
          canonicalUrl: url,
          title: folder,
          onServer: false,
          localPath: (File(
            '${dir.path}/$folder.mp4',
          )..writeAsStringSync('x')).path,
          serverFilename: '$folder/$folder.mp4',
        ),
    ];
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(store ?? MemoryKeyValueStore()),
        libraryItemsProvider.overrideWith((ref) async => library),
        playlistsProvider.overrideWith((ref) async => const []),
        transcriptStoreProvider.overrideWithValue(null),
        apiClientProvider.overrideWithValue(null),
        linkDataFolderProvider.overrideWithValue(data),
        initialLinkSettingsProvider.overrideWithValue(settings),
        loggerProvider.overrideWithValue(
          MTLogger(filePath: '${dir.path}/log.txt'),
        ),
        lookTakerProvider.overrideWithValue(({
          required source,
          required headers,
          required into,
          required stop,
          required from,
          required to,
          required step,
        }) async {
          taken.add((from, to, step));
          await into.create(recursive: true);
          for (var t = from; t <= to; t += step) {
            File('${into.path}/${'${t.inMilliseconds}'.padLeft(9, '0')}.jpg')
                .writeAsBytesSync(_frame(40 + t.inSeconds));
          }
          return FrameOutcome.done;
        }),
      ],
    );
    addTearDown(c.dispose);
    c.listen(linkSnapshotWriterProvider, (_, _) {});
    c.listen(lookWorkerProvider, (_, _) {});
    return c;
  }

  const allowed = LinkSettings(on: true, whole: true, prepare: true);

  Future<void> ask(String url, int fromMs, int toMs) =>
      looks.request(clipIdFor(url), fromMs, toMs, DateTime.now().toUtc());

  test('**the guard**: a look asked for while the preparing worker watches '
      'its own inbox is taken, and leaves a sheet and a status', () async {
    final c = make(allowed);
    // The preparing worker removes whatever it does not know from its
    // inbox: a look written there would be gone before anyone took it.
    c.listen(prepareWorkerProvider, (_, _) {});
    await c.read(linkEntriesProvider.future);
    await ask(_kids, 60000, 75000);
    final id = clipIdFor(_kids);
    await until(() => c.read(lookWorkerProvider)[id]?.state == LookState.ready);
    final s = (await looks.readStatus(id))!;
    expect(s.state, LookState.ready);
    expect(s.frames, lookMoments(60000, 75000));
    expect(looks.sheetOf(id).existsSync(), isTrue);
    expect(taken.single, (
      const Duration(seconds: 60),
      const Duration(seconds: 75),
      const Duration(milliseconds: 1875),
    ));
    expect(looks.requestOf(id).existsSync(), isFalse);
    // The frames it took are not kept beside the sheet.
    expect(Directory('${looks.folderOf(id).path}/raw').existsSync(), isFalse);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('**the guard**: a part of one frame is taken as that frame alone, '
      'and cut at its own size', () async {
    final c = make(allowed);
    await c.read(linkEntriesProvider.future);
    final id = clipIdFor(_kids);
    await looks.request(
      id,
      30000,
      30000,
      DateTime.now().toUtc(),
      region: LookRegion.bottomRight,
    );
    await until(() => c.read(lookWorkerProvider)[id]?.state == LookState.ready);
    final s = (await looks.readStatus(id))!;
    expect(s.region, LookRegion.bottomRight);
    expect(s.frames, [30000]);
    expect((s.sourceWidth, s.sourceHeight), (64, 36));
    expect(taken.single, (
      const Duration(seconds: 30),
      const Duration(seconds: 30),
      LookLimits.finest,
    ));
    final part = img.decodeJpg(looks.zoomOf(id).readAsBytesSync())!;
    expect((part.width, part.height), (32, 18));
    expect(looks.sheetOf(id).existsSync(), isFalse);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('a look at a clip outside the scope is dropped unanswered', () async {
    final c = make(
      const LinkSettings(on: true, folders: {'Kids'}, prepare: true),
    );
    await c.read(linkEntriesProvider.future);
    await ask(_talk, 0, 5000);
    await until(() => !looks.requestOf(clipIdFor(_talk)).existsSync());
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(await looks.readStatus(clipIdFor(_talk)), isNull);
    expect(taken, isEmpty);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('**the guard**: a look at a private clip is dropped unanswered, '
      'though the clip is in the scope: the companion never sees it, so '
      'the request comes from some other program', () async {
    final store = MemoryKeyValueStore();
    await store.setString(
      PrivateList.prefsKey,
      PrivateList.encode({
        PrivateList.folderKey('Kids'): const Stamped(true, 1),
      }),
    );
    final c = make(allowed, store: store);
    await c.read(linkEntriesProvider.future);
    await ask(_kids, 0, 5000);
    await until(() => !looks.requestOf(clipIdFor(_kids)).existsSync());
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(await looks.readStatus(clipIdFor(_kids)), isNull);
    expect(taken, isEmpty);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('with preparing off, a look is dropped unread', () async {
    final c = make(const LinkSettings(on: true, whole: true));
    await c.read(linkEntriesProvider.future);
    await ask(_kids, 0, 5000);
    await until(() => !looks.requestOf(clipIdFor(_kids)).existsSync());
    expect(await looks.readStatus(clipIdFor(_kids)), isNull);
    expect(taken, isEmpty);
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('erasing frames erases the looks too', () async {
    final c = make(allowed);
    await c.read(linkEntriesProvider.future);
    await ask(_kids, 0, 5000);
    final id = clipIdFor(_kids);
    await until(() => c.read(lookWorkerProvider)[id]?.state == LookState.ready);
    // Done once the frames it took are cleared away.
    await until(
      () => !Directory('${looks.folderOf(id).path}/raw').existsSync(),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await c.read(lookWorkerProvider.notifier).erase();
    expect(looks.folderOf(id).existsSync(), isFalse);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
