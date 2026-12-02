import 'dart:convert';

import 'package:mt_core/mt_core.dart';
import 'package:test/test.dart';

/// The rules of the "a newer version is out" notification, shared by the
/// three apps: once per version, never without leave to notify, and a
/// record that stays with the install.
void main() {
  late MemoryKeyValueStore store;
  late UpdatePrefs prefs;
  late List<String> posted;
  late int withdrawn;
  late bool allowed;

  UpdateNotice notice({bool canWithdraw = true}) => UpdateNotice(
    prefs: prefs,
    allowed: () async => allowed,
    post: (version) async => posted.add(version),
    withdraw: canWithdraw ? () async => withdrawn++ : null,
  );

  setUp(() {
    store = MemoryKeyValueStore();
    prefs = UpdatePrefs(store: store, mutex: PrefsMutex());
    posted = [];
    withdrawn = 0;
    allowed = true;
  });

  test('**the guard**: a version is told of once, however many checks find '
      'it, and a newer one is told of again', () async {
    expect(await notice().tell('2.9.0'), isTrue);
    expect(await notice().tell('2.9.0'), isFalse);
    // A new run of the app: the record is in the store, not in memory.
    prefs = UpdatePrefs(store: store, mutex: PrefsMutex());
    expect(await notice().tell('2.9.0'), isFalse);
    expect(posted, ['2.9.0']);

    expect(await notice().tell('2.10.0'), isTrue);
    expect(posted, ['2.9.0', '2.10.0']);
    expect(await prefs.notifiedVersion(), '2.10.0');
  });

  test('**the guard**: two checks finishing together post one notification, '
      'not two', () async {
    final both = await Future.wait([
      notice().tell('2.9.0'),
      notice().tell('2.9.0'),
    ]);
    expect(both.where((told) => told), hasLength(1));
    expect(posted, ['2.9.0']);
  });

  test('**the guard**: without leave to notify nothing is posted and nothing '
      'is remembered, so leave given later still gets this version', () async {
    allowed = false;
    expect(await notice().tell('2.9.0'), isFalse);
    expect(posted, isEmpty);
    expect(await prefs.notifiedVersion(), isNull);

    allowed = true;
    expect(await notice().tell('2.9.0'), isTrue);
    expect(posted, ['2.9.0']);
  });

  test(
    'retracting takes the notification down where the platform can',
    () async {
      await notice().retract();
      expect(withdrawn, 1);
      // Windows cannot take one back: nothing to call, and nothing thrown.
      await notice(canWithdraw: false).retract();
      expect(withdrawn, 1);
    },
  );

  group('what stays on offer after the sheet is closed', () {
    test('**the guard**: "Later" keeps the version on offer', () {
      expect(
        updateStillOffered(
          pending: '2.9.0',
          skipped: null,
          nothingNewer: false,
        ),
        '2.9.0',
      );
      // An older skip mutes its own version, not this one.
      expect(
        updateStillOffered(
          pending: '2.9.0',
          skipped: '2.8.0',
          nothingNewer: false,
        ),
        '2.9.0',
      );
    });

    test('**the guard**: skipping that version ends the offer', () {
      expect(
        updateStillOffered(
          pending: '2.9.0',
          skipped: '2.9.0',
          nothingNewer: false,
        ),
        isNull,
      );
    });

    test('a check asked for that finds nothing newer ends it too', () {
      expect(
        updateStillOffered(pending: '2.9.0', skipped: null, nothingNewer: true),
        isNull,
      );
    });

    test('nothing on offer stays nothing', () {
      expect(
        updateStillOffered(pending: null, skipped: null, nothingNewer: false),
        isNull,
      );
    });
  });

  test('**the guard**: which version this install was told of stays out of a '
      'backup, and is not restored from one', () async {
    await store.setString('server_url', 'https://metube.example.com');
    await prefs.claimNotice('2.9.0');
    final service = BackupService(
      store: store,
      secrets: MemorySecretStore(),
      mutex: PrefsMutex(),
      variant: 'super',
    );
    final exported = await service.exportToString();
    expect(exported, isNot(contains(UpdatePrefs.notifiedVersionKey)));

    // A file from elsewhere that carries the record all the same.
    final planted = json.decode(exported) as Map<String, dynamic>;
    (planted['prefs'] as Map<String, dynamic>)[UpdatePrefs.notifiedVersionKey] =
        {'t': 's', 'v': '2.9.0'};
    final fresh = MemoryKeyValueStore();
    await BackupService(
      store: fresh,
      secrets: MemorySecretStore(),
      mutex: PrefsMutex(),
      variant: 'lite',
    ).importFromString(json.encode(planted));
    expect(await fresh.getString(UpdatePrefs.notifiedVersionKey), isNull);
    expect(
      await UpdateNotice(
        prefs: UpdatePrefs(store: fresh, mutex: PrefsMutex()),
        allowed: () async => true,
        post: (_) async {},
      ).tell('2.9.0'),
      isTrue,
    );
  });
}
