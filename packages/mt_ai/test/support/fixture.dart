import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

/// A small library on disk: Ember's data folder with a snapshot and real
/// transcript files, laid out as the companion finds them.
class LibraryFixture {
  LibraryFixture._(this.dir);

  final Directory dir;

  static Future<LibraryFixture> create() async =>
      LibraryFixture._(await Directory.systemTemp.createTemp('mt_ai_test_'));

  Directory get transcripts =>
      Directory('${dir.path}${Platform.pathSeparator}transcripts');

  File get snapshotFile =>
      File([dir.path, 'link', 'library.json'].join(Platform.pathSeparator));

  /// Writes a transcript file the way the app's store names it, and returns
  /// the entry a snapshot lists for it.
  Future<SnapshotTranscript> addTranscript(
    String url,
    String language,
    List<(int, int, String)> lines,
  ) async {
    await transcripts.create(recursive: true);
    final t = Transcript(
      canonicalUrl: url,
      language: language,
      source: 'captions',
      fetchedAt: DateTime.utc(2026, 11, 1),
      segments: [
        for (final (s, e, text) in lines)
          TranscriptSegment(
            start: Duration(seconds: s),
            end: Duration(seconds: e),
            text: text,
          ),
      ],
    );
    final name = TranscriptStore.nameFor(url, language);
    await File('${transcripts.path}${Platform.pathSeparator}$name')
        .writeAsString(jsonEncode(t.toJson()));
    return SnapshotTranscript(
      language: language,
      source: 'captions',
      file: name,
    );
  }

  Future<void> writeSnapshot(LibrarySnapshot snapshot) async {
    await snapshotFile.parent.create(recursive: true);
    await snapshotFile.writeAsString(snapshot.encode());
  }

  Future<void> dispose() => dir.delete(recursive: true);
}

const backupsUrl = 'https://www.youtube.com/watch?v=backup12';
const sourdoughUrl = 'https://www.youtube.com/watch?v=bread001';
const privateUrl = 'https://www.youtube.com/watch?v=secret01';
const serverOnlyUrl = 'http://192.168.2.245:8086/download/Talks/clip.mp4';

/// Three clips in scope (one kept only on the server) and one in a private
/// folder whose transcript is on disk but must never be found.
Future<LibraryFixture> sampleLibrary() async {
  final f = await LibraryFixture.create();
  final backupsEn = await f.addTranscript(backupsUrl, 'en', [
    for (var i = 0; i < 60; i++)
      (
        i * 10,
        i * 10 + 9,
        i == 30 ? 'Test the restore. Always.' : 'Line $i about backups.',
      ),
  ]);
  final backupsAr = await f.addTranscript(backupsUrl, 'ar', [
    (0, 9, 'قبل أن نبدأ، كم نسخة عندك من صورك؟'),
    (10, 19, 'القاعدة اسمها ثلاثة، اثنان، واحد.'),
  ]);
  final bread = await f.addTranscript(sourdoughUrl, 'en', [
    (0, 9, 'Feed the starter the night before.'),
    (10, 19, 'Then test the restore of your dough? No, test the rise.'),
  ]);
  final secret = await f.addTranscript(privateUrl, 'en', [
    (0, 9, 'Test the restore of the secret plan.'),
  ]);
  final entries = [
    LibraryEntry(
      canonicalUrl: backupsUrl,
      title: 'Home Lab Hour, episode 12',
      platform: 'YouTube',
      channel: 'Lab Hour',
      folder: 'Courses',
      duration: const Duration(minutes: 10),
      addedAt: DateTime.utc(2026, 11, 10),
      tags: const ['Tech', 'Backups'],
      transcripts: [backupsEn, backupsAr],
    ),
    LibraryEntry(
      canonicalUrl: sourdoughUrl,
      title: 'وصفة خبز الساوردو من الصفر',
      platform: 'YouTube',
      channel: 'Bread Club',
      folder: 'Kitchen',
      addedAt: DateTime.utc(2026, 11, 12),
      tags: const ['Cooking'],
      transcripts: [bread],
    ),
    LibraryEntry(
      canonicalUrl: serverOnlyUrl,
      title: 'A talk kept only on the server',
      platform: 'Other',
      folder: 'Courses',
      addedAt: DateTime.utc(2026, 11, 1),
    ),
    LibraryEntry(
      canonicalUrl: privateUrl,
      title: 'Secret plan',
      platform: 'YouTube',
      folder: 'Private',
      tags: const ['Tech'],
      transcripts: [secret],
    ),
  ];
  await f.writeSnapshot(
    buildSnapshot(
      entries: entries,
      scope: const LinkScope.wholeLibrary(),
      privateFolders: const {'Private'},
      serverHosts: const {},
      now: DateTime.utc(2026, 11, 14),
    ),
  );
  return f;
}

/// Stands in for a picture: the tools pass a frame's bytes on unread.
final jpegBytes = [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 0xFF, 0xD9];

/// What Ember leaves after preparing [clip]: [sheets] sheets of nine frames
/// three seconds apart, each frame and sheet on disk, and its status.
Future<PrepareStatus> writePrepared(
  Directory data,
  String clip, {
  int sheets = 2,
  PrepareState state = PrepareState.ready,
  DateTime? askedAt,
  DateTime? expiresAt,
  PreparePart speech = PreparePart.done,
  PreparePart screen = PreparePart.none,
  bool styleAsked = false,
  PreparePart? style,
}) async {
  final files = PrepareFiles(data);
  final frames = [for (var i = 0; i < sheets * 9; i++) i * 3000];
  await files.folderOf(clip).create(recursive: true);
  for (final ms in frames) {
    await files.frameOf(clip, ms).writeAsBytes(jpegBytes);
  }
  for (var i = 0; i < sheets; i++) {
    await files.sheetOf(clip, i).writeAsBytes(jpegBytes);
  }
  final status = PrepareStatus(
    clip: clip,
    state: state,
    askedAt: askedAt ?? DateTime.utc(2026, 11, 19, 8),
    preparedAt: DateTime.utc(2026, 11, 19, 8, 1),
    expiresAt: expiresAt ?? DateTime.utc(2026, 11, 20, 8, 1),
    frames: frames,
    sheets: [for (var i = 0; i < sheets; i++) frames.sublist(i * 9, i * 9 + 9)],
    speech: speech,
    screen: screen,
    styleAsked: styleAsked,
    style: style,
  );
  await files.writeStatus(status);
  return status;
}
