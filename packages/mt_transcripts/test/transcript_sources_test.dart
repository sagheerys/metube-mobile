import 'dart:convert';
import 'dart:io';

import 'package:mt_core/mt_core.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:test/test.dart';

import 'released/released_store.dart';
import 'released/released_sync.dart';

const _url = 'https://www.youtube.com/watch?v=src1';

Transcript _t(String source, String text, {String language = 'en'}) =>
    Transcript(
      canonicalUrl: _url,
      language: language,
      source: source,
      fetchedAt: DateTime.utc(2026, 11, 20),
      model: Transcript.modelWrote(source) ? 'medium' : null,
      segments: [
        TranscriptSegment(
          start: Duration.zero,
          end: const Duration(seconds: 2),
          text: text,
        ),
      ],
    );

/// What the name of a clip's file was before a source was part of it.
String _plainName(String url, String language) {
  var hash = (0xcbf29ce4 << 32) | 0x84222325;
  for (final byte in utf8.encode('$url\n$language')) {
    hash ^= byte;
    hash *= 0x100000001b3;
  }
  String half(int v) => v.toRadixString(16).padLeft(8, '0');
  return '${half(hash >>> 32)}${half(hash & 0xFFFFFFFF)}.json';
}

void main() {
  late Directory temp;
  late TranscriptStore store;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('mtf_sources');
    store = TranscriptStore(Directory('${temp.path}/transcripts'));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  List<String> files() =>
      [for (final f in store.root.listSync()) f.uri.pathSegments.last]..sort();

  test('**the guard**: the platform text and a speech transcript of the '
      'same language are kept side by side, and neither replaces the '
      'other', () async {
    await store.write(_t(Transcript.captions, 'from the platform'));
    await store.write(_t(Transcript.speech, 'heard by a model'));
    await store.write(_t(Transcript.translation, 'translated'));
    final kept = await store.readLanguage(_url, 'en');
    expect(kept.map((t) => t.source), [
      Transcript.captions,
      Transcript.speech,
      Transcript.translation,
    ]);
    expect(files(), hasLength(3));
    final speech = await store.read(_url, 'en', source: Transcript.speech);
    expect(speech?.segments.single.text, 'heard by a model');
  });

  test('with no source asked for, the platform text is read first', () async {
    await store.write(_t(Transcript.speech, 'heard'));
    expect((await store.read(_url, 'en'))?.source, Transcript.speech);
    await store.write(_t(Transcript.captions, 'platform'));
    expect((await store.read(_url, 'en'))?.source, Transcript.captions);
  });

  test('**the guard**: the platform text keeps the file name it always had, '
      'under any name older code gave its source', () async {
    await store.write(_t('captions', 'platform'));
    expect(files(), [_plainName(_url, 'en')]);
    expect(TranscriptStore.nameFor(_url, 'en'), _plainName(_url, 'en'));
    final odd = _t('subtitles', 'platform, as an old build named it');
    expect(TranscriptStore.nameOf(odd), _plainName(_url, 'en'));
    expect(
      TranscriptStore.nameOf(_t(Transcript.speech, 'x')),
      isNot(_plainName(_url, 'en')),
    );
  });

  test('**the guard**: a speech transcript written under the platform '
      "text's name before sources had names is read, moved aside when the "
      'platform text arrives, and not written over', () async {
    store.root.createSync(recursive: true);
    final old = _t(Transcript.speech, 'heard before names');
    File('${store.root.path}/${_plainName(_url, 'en')}')
        .writeAsStringSync(jsonEncode(old.toJson()));
    expect(
      (await store.read(_url, 'en', source: Transcript.speech))?.segments,
      hasLength(1),
    );
    await store.write(_t(Transcript.captions, 'platform'));
    final kept = await store.readLanguage(_url, 'en');
    expect(kept.map((t) => t.segments.single.text), [
      'platform',
      'heard before names',
    ]);
    expect(
      files(),
      [
        TranscriptStore.nameOf(_t(Transcript.speech, 'x')),
        _plainName(_url, 'en'),
      ]..sort(),
    );
  });

  test('reading every transcript moves a speech file left under the old '
      'name to its own, once', () async {
    store.root.createSync(recursive: true);
    File('${store.root.path}/${_plainName(_url, 'en')}')
        .writeAsStringSync(jsonEncode(_t(Transcript.speech, 'heard').toJson()));
    expect(await store.readAll().toList(), hasLength(1));
    expect(files(), [TranscriptStore.nameOf(_t(Transcript.speech, 'x'))]);
    expect(await store.readAll().toList(), hasLength(1));
  });

  test('**the guard**: a clip read while the whole folder is read, and its '
      'file moved to its own name, is still found', () async {
    // At start-up the panel reads the clip playing while the search index
    // reads the folder, each of them moving older files to their own
    // names; one reader's move must not hide a file from another.
    final urls = [for (var i = 0; i < 300; i++) '$_url-$i'];
    for (var round = 0; round < 6; round++) {
      if (store.root.existsSync()) store.root.deleteSync(recursive: true);
      store.root.createSync(recursive: true);
      for (final url in urls) {
        final heard = Transcript(
          canonicalUrl: url,
          language: 'en',
          source: Transcript.speech,
          fetchedAt: DateTime.utc(2026, 11, 20),
          segments: const [],
        );
        File('${store.root.path}/${_plainName(url, 'en')}')
            .writeAsStringSync(jsonEncode(heard.toJson()));
      }
      final everything = store.readAll().toList();
      final again = store.readAll().toList();
      final third = store.readAll().toList();
      final one = store.readFor(urls[150]);
      final each = Future.wait([
        for (final url in urls.reversed)
          store.read(url, 'en', source: Transcript.speech),
      ]);
      expect((await each).where((t) => t == null), isEmpty);
      expect(await everything, hasLength(urls.length));
      expect(await again, hasLength(urls.length));
      expect(await third, hasLength(urls.length));
      expect(await one, hasLength(1));
    }
  });

  group('sync', () {
    late Directory root;
    late SyncFolder folder;

    setUp(() async {
      root = Directory.systemTemp.createTempSync('mt_sources_sync_');
      folder = SyncFolder.at('${root.path}/chosen');
      for (final id in ['phone-a1b2', 'ember-c3d4']) {
        await folder.write(SyncSnapshot(deviceId: id, deviceKind: 'x'));
      }
    });
    tearDown(() => root.deleteSync(recursive: true));

    test('**the guard**: a device on the published version 2.7.1 that '
        'holds the platform text never takes the speech transcript in its '
        'place', () async {
      final computer = SyncTranscripts(
        folder: folder,
        myId: 'ember-c3d4',
        local: store,
      );
      // Only the speech: the phone fetched the platform text itself.
      await computer.publish(_t(Transcript.speech, 'heard'));
      final phoneStore = ReleasedTranscriptStore(
        Directory('${root.path}/old-phone'),
      );
      await phoneStore.write(_t(Transcript.captions, 'platform'));
      final phone = ReleasedSyncTranscripts(
        folder: folder,
        myId: 'phone-a1b2',
        local: phoneStore,
      );
      await phone.collect(await folder.others('phone-a1b2'));
      final kept = await phoneStore.readAll().toList();
      expect(kept.map((t) => t.source), [Transcript.captions]);
      expect(kept.single.segments.single.text, 'platform');
    });

    test('a device on this version takes each source it lacks, and keeps '
        'its own', () async {
      final computer = SyncTranscripts(
        folder: folder,
        myId: 'ember-c3d4',
        local: store,
      );
      await computer.publish(_t(Transcript.captions, 'platform'));
      await computer.publish(_t(Transcript.speech, 'heard'));
      final phoneStore = TranscriptStore(Directory('${root.path}/phone'));
      await phoneStore.write(_t(Transcript.captions, 'my own platform copy'));
      final phone = SyncTranscripts(
        folder: folder,
        myId: 'phone-a1b2',
        local: phoneStore,
      );
      final added = await phone.collect(await folder.others('phone-a1b2'));
      expect(added.map((t) => t.source), [Transcript.speech]);
      final kept = await phoneStore.readLanguage(_url, 'en');
      expect(kept.map((t) => t.segments.single.text), [
        'my own platform copy',
        'heard',
      ]);
    });

    test('**the guard**: a deleted speech transcript is not taken back from '
        'a copy still under its old name', () async {
      final old = _t(Transcript.speech, 'heard');
      // A copy an earlier build published under the platform text's name.
      await folder.writeTranscript(
        'ember-c3d4',
        _plainName(_url, 'en'),
        jsonEncode(old.toJson()),
      );
      final phone = SyncTranscripts(
        folder: folder,
        myId: 'phone-a1b2',
        local: store,
      );
      final gone = {
        TranscriptStore.nameOf(old): DateTime.utc(
          2026,
          11,
          21,
        ).millisecondsSinceEpoch,
      };
      final added = await phone.collect(
        await folder.others('phone-a1b2'),
        gone: gone,
      );
      expect(added, isEmpty);
    });
  });

  test('**the guard**: deleting one source on the manage page leaves the '
      'others of that language', () async {
    final gone = TranscriptsGone(
      store: MemoryKeyValueStore(),
      mutex: PrefsMutex(),
    );
    await store.write(_t(Transcript.captions, 'platform'));
    await store.write(_t(Transcript.speech, 'heard'));
    final speech = [
      await for (final e in store.entries())
        if (e.source == Transcript.speech) e,
    ];
    expect(await store.removeEntriesEverywhere(speech, gone), 1);
    final kept = await store.readLanguage(_url, 'en');
    expect(kept.map((t) => t.source), [Transcript.captions]);
    expect((await gone.since()).keys, [
      TranscriptStore.nameOf(_t(Transcript.speech, 'x')),
    ]);
  });

  group('search', () {
    test('**the guard**: both sources of one language are searched, and a '
        'moment said in both shows once', () {
      final index = TranscriptIndex()
        ..add(_t(Transcript.captions, 'the nightly backup job'))
        ..add(_t(Transcript.speech, 'the nightly backup job runs'));
      expect(index.transcriptsFor(_url), hasLength(2));
      final hits = index.search('nightly backup').single.hits;
      expect(hits, hasLength(1));
      expect(hits.single.source, Transcript.captions);
      expect(index.search('runs').single.hits.single.source, Transcript.speech);
    });

    test('**the guard**: the moment is shown from the source the user '
        'chose', () {
      final index = TranscriptIndex()
        ..add(_t(Transcript.captions, 'the nightly backup job'))
        ..add(_t(Transcript.speech, 'the nightly backup job'))
        ..chosenSource = (url, language) => Transcript.speech;
      final hit = index.search('nightly backup').single.hits.single;
      expect(hit.source, Transcript.speech);
    });

    test('**the guard**: what a clip shows is one transcript a language, '
        'in the chosen source', () {
      final index = TranscriptIndex()
        ..add(_t(Transcript.captions, 'platform'))
        ..add(_t(Transcript.speech, 'heard'))
        ..add(_t(Transcript.captions, 'منصة', language: 'ar'));
      expect(index.shownFor(_url).map((t) => (t.language, t.source)), [
        ('en', 'captions'),
        ('ar', 'captions'),
      ]);
      index.chosenSource = (url, language) =>
          language == 'en' ? Transcript.speech : null;
      expect(index.shownFor(_url).first.source, Transcript.speech);
      index
        ..chosenSource = null
        ..preferAi = true;
      expect(index.shownFor(_url).first.source, Transcript.speech);
    });

    test('an empty transcript takes only its own source out', () {
      final index = TranscriptIndex()
        ..add(_t(Transcript.captions, 'the nightly backup job'))
        ..add(_t(Transcript.speech, 'heard'))
        ..add(
          Transcript(
            canonicalUrl: _url,
            language: 'en',
            source: Transcript.speech,
            fetchedAt: DateTime.utc(2026, 11, 22),
            segments: const [],
          ),
        );
      expect(index.transcriptsFor(_url).map((t) => t.source), [
        Transcript.captions,
      ]);
    });
  });

  group('which one is shown', () {
    final platform = _t(Transcript.captions, 'platform');
    final heard = _t(Transcript.speech, 'heard');
    final translated = _t(Transcript.translation, 'translated');

    test('**the guard**: the platform text by default, whatever the order '
        'they were read in', () {
      expect(SourceChoice.pick([heard, platform])?.source, 'captions');
      expect(SourceChoice.pick([translated, heard])?.source, 'asr');
      expect(SourceChoice.pick(const []), isNull);
    });

    test('**the guard**: the chosen source when it is still kept, the '
        'default when it is not', () {
      expect(
        SourceChoice.pick([platform, heard], chosen: 'asr')?.source,
        'asr',
      );
      expect(SourceChoice.pick([platform], chosen: 'asr')?.source, 'captions');
    });

    test('"prefer AI text" takes what a model wrote, and a choice still '
        'beats it', () {
      expect(
        SourceChoice.pick([platform, heard], preferAi: true)?.source,
        'asr',
      );
      expect(
        SourceChoice.pick(
          [platform, heard],
          chosen: 'captions',
          preferAi: true,
        )?.source,
        'captions',
      );
      expect(SourceChoice.pick([platform], preferAi: true)?.source, 'captions');
    });

    test('one for each language', () {
      final arabic = _t(Transcript.captions, 'منصة', language: 'ar');
      final shown = SourceChoice.pickEach([
        heard,
        arabic,
        platform,
      ], chosenFor: (language) => language == 'en' ? 'asr' : null);
      expect(shown.map((t) => (t.language, t.source)), [
        ('en', 'asr'),
        ('ar', 'captions'),
      ]);
    });
  });
}
