import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

const _url = 'https://www.youtube.com/watch?v=talk0000000';

Artifact _card(
  String summary, {
  int day = 20,
  bool edited = false,
  String url = _url,
}) => Artifact(
  id: ArtifactId(ClipCard.kind, url, 'ar'),
  model: 'm',
  createdAt: DateTime.utc(2026, 11, day),
  edited: edited,
  data: ClipCard(
    summary: summary,
    basis: const CardBasis(source: 'captions', language: 'en'),
  ).toJson(),
);

void main() {
  late Directory root;
  late SyncFolder folder;
  late ArtifactStore phoneLocal;
  late ArtifactStore emberLocal;
  late SyncResults phone;
  late SyncResults ember;

  Future<List<SyncDevice>> othersOf(String id) async {
    for (final other in ['phone-a1b2', 'ember-c3d4']) {
      await folder.write(SyncSnapshot(deviceId: other, deviceKind: 'x'));
    }
    return folder.others(id);
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync('mt_sync_r_');
    folder = SyncFolder.at('${root.path}/chosen');
    phoneLocal = ArtifactStore(Directory('${root.path}/phone'));
    emberLocal = ArtifactStore(Directory('${root.path}/ember'));
    phone = SyncResults(folder: folder, myId: 'phone-a1b2', local: phoneLocal);
    ember = SyncResults(folder: folder, myId: 'ember-c3d4', local: emberLocal);
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<String?> summaryOn(ArtifactStore store) async =>
      switch (await store.read(_card('').id)) {
        final a? => ClipCard.fromJson(a.data)?.summary,
        null => null,
      };

  test('**the guard**: a summary made on the computer reaches the phone, '
      'and one taken is not written out again', () async {
    await emberLocal.write(_card('made on the computer'));
    await ember.publish(_card('made on the computer'));
    expect(await phone.collect(await othersOf('phone-a1b2')), hasLength(1));
    expect(await summaryOn(phoneLocal), 'made on the computer');
    expect(await folder.resultFiles('phone-a1b2', ClipCard.kind), isEmpty);
  });

  test('**the guard**: two devices that made one each end with the same '
      'one, either way round: edited by hand, then the newer', () async {
    Future<void> both(Artifact onPhone, Artifact onEmber) async {
      await phoneLocal.write(onPhone, replaceEdited: true);
      await emberLocal.write(onEmber, replaceEdited: true);
      await phone.publish(onPhone);
      await ember.publish(onEmber);
      await phone.collect(await othersOf('phone-a1b2'));
      await ember.collect(await othersOf('ember-c3d4'));
    }

    await both(_card('older', day: 1), _card('newer', day: 9));
    expect(await summaryOn(phoneLocal), 'newer');
    expect(await summaryOn(emberLocal), 'newer');

    await both(_card('mine by hand', day: 1, edited: true), _card('newest'));
    expect(await summaryOn(phoneLocal), 'mine by hand');
    expect(await summaryOn(emberLocal), 'mine by hand');

    await both(_card('one tie'), _card('another tie'));
    expect(await summaryOn(phoneLocal), await summaryOn(emberLocal));
  });

  test('**the guard**: a summary deleted on one device is not handed back, '
      'and goes from the other; one made after the deletion travels', () async {
    await emberLocal.write(_card('to delete', day: 5));
    await ember.publish(_card('to delete', day: 5));
    await phoneLocal.write(_card('to delete', day: 5));
    final gone = {
      SyncResults.goneKey(_card('').id): DateTime.utc(
        2026,
        11,
        10,
      ).millisecondsSinceEpoch,
    };
    await phoneLocal.removeWhere((_) => true);
    expect(
      await phone.collect(await othersOf('phone-a1b2'), gone: gone),
      isEmpty,
    );
    expect(await phoneLocal.readAll().toList(), isEmpty);
    expect(await ember.dropGone(gone), hasLength(1));
    expect(await emberLocal.readAll().toList(), isEmpty);
    expect(await folder.resultFiles('ember-c3d4', ClipCard.kind), isEmpty);

    await ember.publish(_card('made again', day: 12));
    await phone.collect(await othersOf('phone-a1b2'), gone: gone);
    expect(await summaryOn(phoneLocal), 'made again');
  });

  test('**the guard**: a file from another device is not trusted: one '
      'misnamed, too large or not a summary is left', () async {
    final good = _card('fine');
    final misnamed = jsonEncode(
      _card('other clip', url: 'https://youtu.be/x').toJson(),
    );
    await folder.writeResult(
      'ember-c3d4',
      ClipCard.kind,
      good.id.fileName,
      misnamed,
    );
    await folder.writeResult(
      'ember-c3d4',
      ClipCard.kind,
      '0000000000000000.json',
      'x' * (ArtifactStore.largestFile + 1),
    );
    final notCard = Artifact(
      id: ArtifactId(ClipCard.kind, 'https://youtu.be/y', 'ar'),
      model: 'm',
      createdAt: DateTime.utc(2026, 11, 20),
      data: {'nothing': 'here'},
    );
    await folder.writeResult(
      'ember-c3d4',
      ClipCard.kind,
      notCard.id.fileName,
      jsonEncode(notCard.toJson()),
    );
    expect(await phone.collect(await othersOf('phone-a1b2')), isEmpty);
    expect(await phoneLocal.readAll().toList(), isEmpty);
  });

  test('what a model made before "erase everything" is not taken', () async {
    await ember.publish(_card('before', day: 5));
    final erased = DateTime.utc(2026, 11, 10).millisecondsSinceEpoch;
    await phone.collect(await othersOf('phone-a1b2'), aiErasedAt: erased);
    expect(await phoneLocal.readAll().toList(), isEmpty);
  });

  test('what this device made before sync was on is published once, and '
      '"erase everything" takes it back out', () async {
    await emberLocal.write(_card('old one', day: 5));
    expect(await ember.publishMissing(await othersOf('ember-c3d4')), 1);
    expect(await ember.publishMissing(await othersOf('ember-c3d4')), 0);
    await ember.unpublishErased(
      DateTime.utc(2026, 11, 10).millisecondsSinceEpoch,
    );
    expect(await folder.resultFiles('ember-c3d4', ClipCard.kind), isEmpty);
  });
}
