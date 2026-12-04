import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

const _kept = 'https://www.youtube.com/watch?v=kept0001';
const _remote = 'https://www.youtube.com/watch?v=remote01';

void main() {
  late LibraryFixture f;
  late File video;

  LibraryTools tools() => LibraryTools(LinkedLibrary(f.dir));

  Future<void> library({String? keptAt, String? privateAt}) => f.writeSnapshot(
    buildSnapshot(
      entries: [
        LibraryEntry(
          canonicalUrl: _kept,
          title: 'Kept here',
          platform: 'YouTube',
          localFile: keptAt ?? video.path,
        ),
        const LibraryEntry(
          canonicalUrl: _remote,
          title: 'On the server only',
          platform: 'YouTube',
        ),
        LibraryEntry(
          canonicalUrl: privateUrl,
          title: 'Secret plan',
          platform: 'YouTube',
          folder: 'Private',
          localFile: privateAt,
        ),
      ],
      scope: const LinkScope.wholeLibrary(),
      privateFolders: const {'Private'},
      serverHosts: const {},
      now: DateTime.utc(2026, 11, 29),
    ),
  );

  setUp(() async {
    f = await sampleLibrary();
    video = File('${f.dir.path}${Platform.pathSeparator}clip.mp4')
      ..writeAsBytesSync(List.filled(2048, 7));
  });
  tearDown(() => f.dispose());

  test('**the guard**: a clip kept here gives its path and size, and a '
      'clip that plays from the server says so', () async {
    await library();
    final a = await tools().localFile(clipIdFor(_kept));
    expect(a.isError, isFalse, reason: a.text);
    final b = jsonDecode(a.text) as Map<String, dynamic>;
    expect(b['path'], video.path);
    expect(b['size_bytes'], 2048);
    expect(b['note'], contains('never change, move or delete'));
    final none = await tools().localFile(clipIdFor(_remote));
    expect(none.isError, isTrue);
    expect(none.text, contains('no copy on this computer'));
  });

  test('**the guard**: a private clip is not in the scope at all, so its '
      'file is never named', () async {
    final secret = File('${f.dir.path}${Platform.pathSeparator}secret.mp4')
      ..writeAsBytesSync([1]);
    await library(privateAt: secret.path);
    final a = await tools().localFile(clipIdFor(privateUrl));
    expect(a.refused, isTrue);
    expect(f.snapshotFile.readAsStringSync(), isNot(contains('secret.mp4')));
  });

  test('**the guard**: a path to anything but a video or sound file is '
      'never handed on, from the app or from a planted snapshot', () async {
    for (final bad in [
      r'C:\Users\me\keys\release.jks',
      'clip.mp4',
      '../clip.mp4',
      r'C:\Users\me\Videos\clip.mp4.lnk',
    ]) {
      expect(SnapshotClip.isMediaPath(bad), isFalse, reason: bad);
    }
    expect(SnapshotClip.isMediaPath(r'C:\Users\me\Videos\clip.MP4'), isTrue);
    expect(SnapshotClip.isMediaPath('/home/me/clip.webm'), isTrue);

    // Written by Ember with a bad path: dropped before the snapshot.
    await library(keptAt: r'C:\Users\me\keys\release.jks');
    expect((await tools().localFile(clipIdFor(_kept))).isError, isTrue);

    // Planted into the snapshot by another program: dropped on reading.
    final raw = jsonDecode(f.snapshotFile.readAsStringSync()) as Map;
    for (final c in raw['clips'] as List) {
      (c as Map)['localFile'] = r'C:\Windows\System32\config\SAM';
    }
    f.snapshotFile.writeAsStringSync(jsonEncode(raw));
    expect((await tools().localFile(clipIdFor(_kept))).isError, isTrue);
  });

  test(
    'a file gone since, or a folder named like a video, is no copy',
    () async {
      final folder = Directory('${f.dir.path}${Platform.pathSeparator}dir.mp4')
        ..createSync();
      await library(keptAt: folder.path);
      expect((await tools().localFile(clipIdFor(_kept))).isError, isTrue);
      await library();
      video.deleteSync();
      expect((await tools().localFile(clipIdFor(_kept))).isError, isTrue);
    },
  );
}
