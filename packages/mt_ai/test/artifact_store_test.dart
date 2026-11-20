import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

const _url = 'https://www.youtube.com/watch?v=abc';

Artifact card(String summary, {bool edited = false, String lang = 'ar'}) =>
    Artifact(
      id: ArtifactId('card', _url, lang),
      model: 'deepseek-flash',
      createdAt: DateTime.utc(2026, 11, 20),
      data: {'summary': summary},
      edited: edited,
    );

void main() {
  late Directory dir;
  late ArtifactStore store;
  late List<String> damaged;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mt_ai_artifacts_');
    damaged = [];
    store = ArtifactStore(Directory('${dir.path}/ai'), onDamaged: damaged.add);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('nothing is created before the first write', () async {
    expect(await store.read(card('x').id), isNull);
    expect(await store.readAll().toList(), isEmpty);
    expect(Directory('${dir.path}/ai').existsSync(), isFalse);
  });

  test('written, read back, with the reply it came from', () async {
    await store.write(card('one'), raw: '{"reply": 1}');
    final a = await store.read(card('x').id);
    expect(a!.data['summary'], 'one');
    expect(a.model, 'deepseek-flash');
    expect(await store.readRaw(a.id), '{"reply": 1}');
  });

  test('one file per language', () async {
    await store.write(card('ar one'));
    await store.write(card('en one', lang: 'en'));
    expect(await store.readFor(_url), hasLength(2));
  });

  test('a replaced result is kept once, and undo brings it back', () async {
    await store.write(card('first'));
    await store.write(card('second'));
    await store.write(card('third'));
    expect((await store.read(card('').id))!.data['summary'], 'third');
    expect(await store.undo(card('').id), isTrue);
    expect((await store.read(card('').id))!.data['summary'], 'second');
    expect(await store.undo(card('').id), isFalse, reason: 'only one kept');
  });

  test('an edited result is not written over unasked', () async {
    await store.write(card('mine', edited: true));
    await expectLater(
      store.write(card('model')),
      throwsA(isA<ArtifactEditedError>()),
    );
    expect((await store.read(card('').id))!.data['summary'], 'mine');
    await store.write(card('model'), replaceEdited: true);
    expect((await store.read(card('').id))!.data['summary'], 'model');
  });

  test('a damaged or oversized file counts as missing, and is told', () async {
    await store.write(card('ok'));
    final f = File('${dir.path}/ai/card/${card('').id.fileName}');
    f.writeAsStringSync('{"schema": 1, "kind": "card"');
    expect(await store.read(card('').id), isNull);
    expect(damaged, hasLength(1));
    // A well-formed result, only too large: it may have come through the
    // sync folder from anywhere.
    await store.write(card('y' * (3 * 1024 * 1024)));
    damaged.clear();
    expect(await store.read(card('').id), isNull);
    expect(damaged, hasLength(1));
  });

  test(
    "a sync program's conflict copy and a newer format are ignored",
    () async {
      await store.write(card('ok'));
      final name = card('').id.fileName;
      File(
        '${dir.path}/ai/card/${name.replaceFirst('.json', '')} (conflict).json',
      ).writeAsStringSync('{}');
      final newer = File('${dir.path}/ai/card/0000000000000000.json');
      newer.writeAsStringSync(
        '{"schema": 99, "kind": "card", "canonicalUrl": "u", "language": "ar",'
        ' "model": "m", "createdAt": "2026-11-20T00:00:00Z", "data": {}}',
      );
      expect(await store.readAll().toList(), hasLength(1));
    },
  );

  test('a file under another name is not taken for this clip', () async {
    await store.write(card('ok'));
    final other = ArtifactId('card', 'https://other', 'ar');
    File('${dir.path}/ai/card/${other.fileName}').writeAsStringSync(
      File('${dir.path}/ai/card/${card('').id.fileName}').readAsStringSync(),
    );
    expect(await store.read(other), isNull);
  });

  test('removing a clip takes everything built on it', () async {
    await store.write(card('a'), raw: 'r');
    await store.write(card('b'));
    await store.write(card('en', lang: 'en'));
    await store.write(
      Artifact(
        id: ArtifactId('screen', 'https://other', 'ar'),
        model: 'ocr',
        createdAt: DateTime.utc(2026),
        data: const {},
      ),
    );
    expect(await store.removeClip(_url), 2);
    expect(await store.readFor(_url), isEmpty);
    final left = Directory('${dir.path}/ai/card').listSync();
    expect(left, isEmpty, reason: 'previous versions and replies too');
    expect(await store.clear(), 1);
  });

  test('a kind is a plain name, so it cannot climb out of the store', () {
    for (final bad in ['../x', 'Card', 'a/b', '', 'card.json']) {
      expect(
        () => ArtifactId(bad, _url, 'ar'),
        throwsArgumentError,
        reason: bad,
      );
    }
  });

  test('equal texts give equal prints', () {
    expect(printOfText('abc'), printOfText('abc'));
    expect(printOfText('abc'), isNot(printOfText('abd')));
  });
}
