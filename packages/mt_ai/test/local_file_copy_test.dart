import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

const _remote = 'https://www.youtube.com/watch?v=remote01';

/// A clip only on the user's server: the companion asks Ember to copy it
/// here, and hands on the path once the snapshot lists the copy. It never
/// reaches the server itself.
void main() {
  late LibraryFixture f;
  late CopyFiles files;
  final remote = clipIdFor(_remote);

  /// The library shared with the clip on the server only, or kept at
  /// [keptAt]; preparing allowed or not.
  Future<void> share({bool prepare = true, String? keptAt}) => f.writeSnapshot(
    buildSnapshot(
      entries: [
        LibraryEntry(
          canonicalUrl: _remote,
          title: 'On the server only',
          platform: 'YouTube',
          localFile: keptAt,
        ),
        const LibraryEntry(
          canonicalUrl: privateUrl,
          title: 'Secret plan',
          platform: 'YouTube',
          folder: 'Private',
        ),
      ],
      scope: const LinkScope.wholeLibrary(),
      privateFolders: const {'Private'},
      serverHosts: const {},
      now: DateTime.utc(2026, 12, 4),
      prepare: prepare,
    ),
  );

  LibraryTools tools({Duration wait = Duration.zero, DateTime? at}) =>
      LibraryTools(
        LinkedLibrary(f.dir),
        clock: () => at ?? DateTime.now().toUtc(),
        waitForEmber: wait,
      );

  Future<void> emberOpen() =>
      PrepareFiles(f.dir).markAlive(DateTime.now().toUtc());

  Map<String, dynamic> body(ToolAnswer a) {
    expect(a.isError, isFalse, reason: a.text);
    return jsonDecode(a.text) as Map<String, dynamic>;
  }

  CopyStatus status(
    CopyState state, {
    DateTime? asked,
    DateTime? changed,
    int percent = 0,
    CopyFailure? failure,
  }) {
    final now = DateTime.now().toUtc();
    return CopyStatus(
      clip: remote,
      state: state,
      askedAt: asked ?? now,
      changedAt: changed ?? now,
      percent: percent,
      failure: failure,
    );
  }

  setUp(() async {
    f = await LibraryFixture.create();
    files = CopyFiles(f.dir);
    await share();
  });
  tearDown(() => f.dispose());

  test('**the guard**: with preparing off, nothing is asked, and the '
      'answer says how the user can allow it', () async {
    await share(prepare: false);
    await emberOpen();
    final a = await tools().localFile(remote);
    expect(a.isError, isTrue);
    expect(a.text, contains('Allow preparing clips'));
    expect(a.text, contains('available offline'));
    expect(files.inbox.existsSync(), isFalse);
  });

  test('**the guard**: with Ember closed, no request is written and the '
      'user is asked to open it', () async {
    final a = await tools().localFile(remote);
    expect(a.isError, isTrue);
    expect(a.text, contains('open MeTube Ember'));
    expect(files.inbox.existsSync(), isFalse);
  });

  test('**the guard**: a private clip is never asked for', () async {
    await emberOpen();
    final a = await tools().localFile(clipIdFor(privateUrl));
    expect(a.refused, isTrue);
    expect(files.inbox.existsSync(), isFalse);
  });

  test('with Ember open, one request is written and the answer says the '
      'copy is asked for', () async {
    await emberOpen();
    final b = body(await tools().localFile(remote));
    expect(b['state'], 'asked');
    expect(b['next'], contains('call metube_get_local_file again'));
    expect(b, isNot(contains('path')));
    final asked = await CopyFiles.readRequest(files.requestOf(remote), remote);
    expect(asked, isNotNull);
    expect(files.inbox.listSync(), hasLength(1));
  });

  test('a copy under way is reported with its progress, not asked '
      'again', () async {
    await emberOpen();
    await files.writeStatus(status(CopyState.fetching, percent: 40));
    final b = body(await tools().localFile(remote));
    expect(b['state'], 'fetching');
    expect(b['percent'], 40);
    expect(files.inbox.existsSync(), isFalse);
  });

  test('**the guard**: the answer is fetching first, then the path once '
      'the snapshot lists the copy', () async {
    await emberOpen();
    expect(body(await tools().localFile(remote))['state'], 'asked');
    // Ember: copies the clip, lists it, and says it is ready.
    final copy = File('${f.dir.path}${Platform.pathSeparator}remote.mp4')
      ..writeAsBytesSync(List.filled(1000, 1));
    await files.writeStatus(status(CopyState.ready));
    expect(body(await tools().localFile(remote))['state'], 'fetching');
    await share(keptAt: copy.path);
    final b = body(await tools().localFile(remote));
    expect(b['state'], 'ready');
    expect(b['path'], copy.path);
    expect(b['size_bytes'], 1000);
  });

  test('a copy that arrives while the call waits is answered at once, '
      'and an earlier answer is not taken for it', () async {
    await emberOpen();
    // Left from an earlier request: a failure that must not be read as
    // the answer to this one.
    await files.writeStatus(
      status(
        CopyState.failed,
        failure: CopyFailure.failed,
        asked: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
        changed: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
      ),
    );
    final copy = File('${f.dir.path}${Platform.pathSeparator}remote.webm')
      ..writeAsBytesSync([1, 2, 3]);
    final ember = Timer.periodic(const Duration(milliseconds: 50), (t) async {
      final request = files.requestOf(remote);
      if (!request.existsSync()) return;
      final at = (await CopyFiles.readRequest(request, remote))!;
      request.deleteSync();
      t.cancel();
      // Slower than the companion's first look, which finds only the
      // earlier failure.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await share(keptAt: copy.path);
      await files.writeStatus(status(CopyState.ready, asked: at));
    });
    addTearDown(ember.cancel);
    final b = body(
      await tools(wait: const Duration(seconds: 5)).localFile(remote),
    );
    expect(b['state'], 'fetched');
    expect(b['path'], copy.path);
  });

  test('a failure is told with its reason; a passing one is asked again '
      'after a while', () async {
    await emberOpen();
    await files.writeStatus(
      status(CopyState.failed, failure: CopyFailure.tooLarge),
    );
    final big = await tools().localFile(remote);
    expect(big.isError, isTrue);
    expect(big.text, contains('4 GB'));
    expect(files.inbox.existsSync(), isFalse);

    final old = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
    await files.writeStatus(
      status(
        CopyState.failed,
        failure: CopyFailure.failed,
        asked: old,
        changed: old,
      ),
    );
    expect(body(await tools().localFile(remote))['state'], 'asked');
  });

  test('a status planted by another program is not read', () async {
    await files.statuses.create(recursive: true);
    for (final bad in [
      '{"schema":1,"clip":"$remote","state":"failed"}',
      '{"schema":2,"clip":"$remote","state":"ready"}',
      'not json',
    ]) {
      files.statusOf(remote).writeAsStringSync(bad);
      expect(await files.readStatus(remote), isNull, reason: bad);
    }
  });
}
