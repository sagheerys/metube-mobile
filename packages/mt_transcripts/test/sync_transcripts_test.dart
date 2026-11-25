import 'dart:convert';
import 'dart:io';

import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

Transcript _t(String id, String text, {String language = 'en'}) => Transcript(
  canonicalUrl: 'https://www.youtube.com/watch?v=$id',
  language: language,
  source: 'captions',
  fetchedAt: DateTime.utc(2026, 10, 25),
  segments: [
    TranscriptSegment(
      start: Duration.zero,
      end: const Duration(seconds: 3),
      text: text,
    ),
  ],
);

/// The folder of one device, on disk.
Directory _device(SyncFolder folder, String id) =>
    Directory('${(folder.storage as IoSyncStorage).root.path}/$id');

/// The files under one device's transcripts folder.
List<String> _files(SyncFolder folder, String id) {
  final dir = Directory('${_device(folder, id).path}/transcripts');
  return dir.existsSync()
      ? [for (final f in dir.listSync()) f.uri.pathSegments.last]
      : const [];
}

void main() {
  late Directory root;
  late SyncFolder folder;
  late TranscriptStore phoneLocal;
  late TranscriptStore emberLocal;
  late SyncTranscripts phone;
  late SyncTranscripts ember;

  Future<List<SyncDevice>> othersOf(String id) async {
    // A device needs its file to be seen; the transcripts ride beside it.
    for (final other in ['phone-a1b2', 'ember-c3d4']) {
      await folder.write(SyncSnapshot(deviceId: other, deviceKind: 'x'));
    }
    return folder.others(id);
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync('mt_sync_t_');
    folder = SyncFolder.at('${root.path}/chosen');
    phoneLocal = TranscriptStore(Directory('${root.path}/phone'));
    emberLocal = TranscriptStore(Directory('${root.path}/ember'));
    phone = SyncTranscripts(
      folder: folder,
      myId: 'phone-a1b2',
      local: phoneLocal,
    );
    ember = SyncTranscripts(
      folder: folder,
      myId: 'ember-c3d4',
      local: emberLocal,
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('**the guard**: what one device fetched reaches the other, and is '
      'not written out again by it', () async {
    final talk = _t('talk0000000', 'snapshots are not backups');
    await phoneLocal.write(talk);
    await phone.publish(talk);

    final added = await ember.collect(await othersOf('ember-c3d4'));
    expect(added.single.canonicalUrl, talk.canonicalUrl);
    expect(await emberLocal.read(talk.canonicalUrl, 'en'), isNotNull);
    expect(_files(folder, 'ember-c3d4'), isEmpty);
    expect(_files(folder, 'phone-a1b2'), hasLength(1));
  });

  test('**the guard**: what a model wrote before an erase is not handed '
      'back by a device that has not erased it yet', () async {
    final erasedAt = DateTime.utc(2026, 11, 1).millisecondsSinceEpoch;
    final heard = Transcript(
      canonicalUrl: 'https://www.youtube.com/watch?v=heard000000',
      language: 'ar',
      source: Transcript.speech,
      fetchedAt: DateTime.utc(2026, 10, 25),
      segments: _t('x', 'heard').segments,
    );
    final later = Transcript(
      canonicalUrl: 'https://www.youtube.com/watch?v=later000000',
      language: 'ar',
      source: Transcript.speech,
      fetchedAt: DateTime.utc(2026, 11, 2),
      segments: _t('x', 'later').segments,
    );
    final platform = _t('talk0000000', 'captions stay');
    for (final t in [heard, later, platform]) {
      await phone.publish(t);
    }

    final added = await ember.collect(
      await othersOf('ember-c3d4'),
      aiErasedAt: erasedAt,
    );
    expect(
      added.map((t) => t.canonicalUrl),
      unorderedEquals([later.canonicalUrl, platform.canonicalUrl]),
    );
    expect(heard.machineMade, isTrue);
    expect(platform.machineMade, isFalse);

    // The device that erased takes its own copy out of the folder.
    expect(await phone.unpublishErased(erasedAt), 1);
    expect(_files(folder, 'phone-a1b2'), hasLength(2));
  });

  test(
    'a transcript deleted where it was made is not handed out after',
    () async {
      final thanks = _t('reel0000000', 'Thank you.');
      await emberLocal.write(thanks);
      await ember.publish(thanks);
      await ember.unpublish(thanks);
      expect(_files(folder, 'ember-c3d4'), isEmpty);
      expect(await phone.collect(await othersOf('phone-a1b2')), isEmpty);
    },
  );

  test('a transcript already here is never replaced', () async {
    await emberLocal.write(_t('talk0000000', 'mine'));
    await phone.publish(_t('talk0000000', 'theirs'));
    expect(await ember.collect(await othersOf('ember-c3d4')), isEmpty);
    final kept = await emberLocal.read(
      'https://www.youtube.com/watch?v=talk0000000',
      'en',
    );
    expect(kept!.segments.single.text, 'mine');
  });

  test(
    'on turning sync on, only what no device holds yet is published',
    () async {
      await phone.publish(_t('shared00000', 'held by the phone'));
      await emberLocal.write(_t('shared00000', 'held by the phone'));
      await emberLocal.write(_t('own00000000', 'only here'));
      expect(await ember.publishMissing(await othersOf('ember-c3d4')), 1);
      expect(_files(folder, 'ember-c3d4'), hasLength(1));
    },
  );

  test("**the guard**: forgetting a device keeps the transcripts only it "
      'held', () async {
    await phone.publish(_t('only0000000', 'only the phone had this'));
    await phone.publish(_t('both0000000', 'both'));
    await ember.publish(_t('both0000000', 'both'));
    await ember.adopt('phone-a1b2');
    expect(_device(folder, 'phone-a1b2').existsSync(), isFalse);
    expect(_files(folder, 'ember-c3d4'), hasLength(2));
  });

  test("a sync program's conflict copy is not read", () async {
    await phone.publish(_t('talk0000000', 'real'));
    final dir = Directory('${_device(folder, 'phone-a1b2').path}/transcripts');
    final real = dir.listSync().single as File;
    await real.copy(
      real.path.replaceFirst('.json', '.sync-conflict-20261025-1.json'),
    );
    await File('${dir.path}/half.json.tmp').writeAsString('{');
    expect(await ember.collect(await othersOf('ember-c3d4')), hasLength(1));
  });

  group('what the user deleted', () {
    final deletedAt = DateTime.utc(2026, 10, 26).millisecondsSinceEpoch;
    String nameOf(Transcript t) =>
        TranscriptStore.nameFor(t.canonicalUrl, t.language);

    test('**the guard**: a transcript deleted on the phone is not collected '
        'back from the computer, and the phone drops its copy', () async {
      final talk = _t('aaa', 'Hello');
      await emberLocal.write(talk);
      await ember.publish(talk);
      final others = await othersOf('phone-a1b2');
      await phone.collect(others);
      expect(await phoneLocal.read(talk.canonicalUrl, 'en'), isNotNull);
      final gone = {nameOf(talk): deletedAt};
      final dropped = await phone.dropGone(gone);
      expect(dropped.single.canonicalUrl, talk.canonicalUrl);
      expect(await phoneLocal.read(talk.canonicalUrl, 'en'), isNull);
      await phone.collect(others, gone: gone);
      expect(
        await phoneLocal.read(talk.canonicalUrl, 'en'),
        isNull,
        reason: 'the sync would bring it back',
      );
    });

    test('**the guard**: the device that fetched it takes it out of its own '
        'folder too, so a third device never collects it', () async {
      final talk = _t('aaa', 'Hello');
      await emberLocal.write(talk);
      await ember.publish(talk);
      await ember.dropGone({nameOf(talk): deletedAt});
      expect(_files(folder, 'ember-c3d4'), isEmpty);
      expect(await emberLocal.read(talk.canonicalUrl, 'en'), isNull);
    });

    test('**the guard**: a copy fetched after the deletion is kept and '
        'collected', () async {
      final again = Transcript(
        canonicalUrl: _t('aaa', '').canonicalUrl,
        language: 'en',
        source: 'captions',
        fetchedAt: DateTime.utc(2026, 10, 27),
        segments: _t('aaa', 'Hello again').segments,
      );
      await emberLocal.write(again);
      await ember.publish(again);
      final gone = {nameOf(again): deletedAt};
      expect(await ember.dropGone(gone), isEmpty);
      await phone.collect(await othersOf('phone-a1b2'), gone: gone);
      expect(await phoneLocal.read(again.canonicalUrl, 'en'), isNotNull);
    });

    test('**the guard**: a name from another device that is not a '
        "transcript's never reaches a path", () async {
      final outside = File('${root.path}/phone/../victim.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(_t('zzz', 'x').toJson()));
      expect(
        await phone.dropGone({'../victim.json': deletedAt, '': deletedAt}),
        isEmpty,
      );
      expect(outside.existsSync(), isTrue);
      expect(TranscriptStore.isName(nameOf(_t('aaa', ''))), isTrue);
      expect(TranscriptStore.isName('../victim.json'), isFalse);
    });

    test('another language of the same clip is untouched', () async {
      final en = _t('aaa', 'Hello');
      final ar = _t('aaa', 'مرحبا', language: 'ar');
      await phoneLocal.write(en);
      await phoneLocal.write(ar);
      await phone.dropGone({nameOf(en): deletedAt});
      expect(await phoneLocal.read(en.canonicalUrl, 'en'), isNull);
      expect(await phoneLocal.read(ar.canonicalUrl, 'ar'), isNotNull);
    });
  });
}
