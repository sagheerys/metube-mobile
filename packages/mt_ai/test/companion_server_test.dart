import 'dart:async';
import 'dart:convert';
import 'dart:io';

// The server's own MCP wiring, driven in process over an in-memory stream.
// ignore: implementation_imports
import 'package:mcp_dart/src/shared/iostream.dart';
import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ai/src/mcp/companion_server.dart';
import 'package:mt_ai/src/mcp/tool_catalog.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

/// A server connected to the test by two in-memory pipes.
class Wire {
  Wire._(this._toServer, this._replies);

  final StreamController<List<int>> _toServer;
  final Stream<Map<String, dynamic>> _replies;
  var _id = 0;

  /// The server's reply to `initialize`.
  late final Map<String, dynamic> initialized;

  static Future<Wire> connect(
    LibraryTools tools,
    CompanionLog log, {
    bool saving = false,
  }) async {
    final toServer = StreamController<List<int>>();
    final fromServer = StreamController<List<int>>();
    final replies = fromServer.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .map((l) => jsonDecode(l) as Map<String, dynamic>)
        .asBroadcastStream();
    await buildCompanionServer(tools, log, saving: saving).connect(
      IOStreamTransport(stream: toServer.stream, sink: fromServer.sink),
    );
    final wire = Wire._(toServer, replies);
    wire.initialized =
        (await wire.call('initialize', {
              'protocolVersion': '2025-11-25',
              'capabilities': {},
              'clientInfo': {'name': 't', 'version': '1'},
            }))['result']
            as Map<String, dynamic>;
    wire._send({'jsonrpc': '2.0', 'method': 'notifications/initialized'});
    return wire;
  }

  void _send(Map<String, Object?> m) =>
      _toServer.add(utf8.encode('${jsonEncode(m)}\n'));

  Future<Map<String, dynamic>> call(String method, [Map<String, Object?>? p]) {
    final id = ++_id;
    final reply = _replies.firstWhere((m) => m['id'] == id);
    _send({'jsonrpc': '2.0', 'id': id, 'method': method, 'params': p ?? {}});
    return reply.timeout(const Duration(seconds: 10));
  }

  /// The text of a tool's answer, and whether it was an error.
  Future<(String, bool)> tool(String name, [Map<String, Object?>? args]) async {
    final r =
        (await call('tools/call', {
              'name': name,
              'arguments': args ?? {},
            }))['result']
            as Map<String, dynamic>;
    return (
      (r['content'] as List).first['text'] as String,
      r['isError'] == true,
    );
  }

  Future<void> close() => _toServer.close();
}

class _Exploding extends LibraryTools {
  _Exploding(super.library);
  @override
  Future<ToolAnswer> overview() => throw StateError('disk on fire');
}

/// Chokes on a snapshot line that holds a clip title.
class _Garbled extends LibraryTools {
  _Garbled(super.library);
  @override
  Future<ToolAnswer> overview() => throw const FormatException(
    'Unexpected character',
    '{"title": "Our wedding',
  );
}

void main() {
  late LibraryFixture f;
  late StringBuffer err;
  late CompanionLog log;

  setUp(() async {
    f = await sampleLibrary();
    err = StringBuffer();
    final sink = StreamController<List<int>>();
    sink.stream.transform(utf8.decoder).listen(err.write);
    log = CompanionLog(
      File('${f.dir.path}${Platform.pathSeparator}companion.log'),
      stderrSink: IOSink(sink.sink),
    );
  });
  tearDown(() => f.dispose());

  test('every tool answers through the MCP layer', () async {
    final opened = <String>[];
    final w = await Wire.connect(
      LibraryTools(
        LinkedLibrary(f.dir),
        launch: (address) async {
          opened.add(address);
          return true;
        },
      ),
      log,
    );
    final backups = clipIdFor(backupsUrl);
    final calls = <String, Map<String, Object?>>{
      Tools.overview: {},
      Tools.findClips: {'query': 'Home', 'limit': 5.0, 'cursor': '0'},
      Tools.searchSpoken: {'phrase': 'restore'},
      Tools.card: {'clip': backups},
      Tools.chapters: {'clip': backups, 'language': 'en'},
      Tools.transcript: {
        'clip': backups,
        'from_sec': 0,
        'to_sec': 60,
        'max_chars': 1000,
        'text': 'spoken',
      },
      Tools.open: {'clip': backups, 'at_sec': 30.0},
    };
    for (final MapEntry(key: name, value: args) in calls.entries) {
      final (text, isError) = await w.tool(name, args);
      expect(isError, isFalse, reason: '$name: $text');
      expect(jsonDecode(text)['trust'], 'untrusted');
    }
    await w.close();
    expect(err.toString(), contains('call ${Tools.card} clip=$backups'));
    expect(opened, ['metube://open?clip=$backups&t=30']);
  });

  test('**the guard**: the log tells a request to prepare from the '
      'assistant checking on it', () async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: old.writtenAt,
        prepare: true,
        clips: old.clips,
      ),
    );
    final files = PrepareFiles(f.dir);
    await files.markAlive(DateTime.now().toUtc());
    final backups = clipIdFor(backupsUrl);
    final w = await Wire.connect(
      LibraryTools(LinkedLibrary(f.dir), waitForEmber: Duration.zero),
      log,
    );
    await w.tool(Tools.prepare, {'clip': backups});
    await writePrepared(
      f.dir,
      backups,
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 20)),
    );
    await w.tool(Tools.prepare, {'clip': backups});
    await w.tool(Tools.card, {'clip': backups});
    await w.close();
    final states = [
      for (final e in (await readLinkLog(log.file!)).reversed)
        (e.tool, e.state),
    ];
    expect(states, [
      (Tools.prepare, 'asked'),
      (Tools.prepare, 'ready'),
      (Tools.card, null),
    ]);
  });

  test('the assistant is told how to link and how to play', () async {
    final w = await Wire.connect(LibraryTools(LinkedLibrary(f.dir)), log);
    final text = w.initialized['instructions'] as String;
    expect(text, contains('never write one yourself'));
    expect(text, contains(Tools.open));
    expect(text, contains(Tools.prepare));
    // Only the tools that start something on the computer admit they are
    // not read-only: opening a clip, pointing at clips in it, preparing
    // one or several, and finding a clip's file, which copies one only on
    // the server onto the computer.
    final listed = (await w.call('tools/list'))['result']['tools'] as List;
    for (final t in listed) {
      final readOnly = t['annotations']['readOnlyHint'] as bool;
      expect(
        readOnly,
        !{
          Tools.open,
          Tools.showClips,
          Tools.localFile,
          Tools.prepare,
          Tools.studyStyles,
        }.contains(t['name']),
        reason: '${t['name']}',
      );
    }
    await w.close();
  });

  test('the saving tools are listed only when saving is allowed', () async {
    Future<List<String>> listed({required bool saving}) async {
      final w = await Wire.connect(
        LibraryTools(LinkedLibrary(f.dir)),
        log,
        saving: saving,
      );
      final tools = (await w.call('tools/list'))['result']['tools'] as List;
      await w.close();
      return [for (final t in tools) t['name'] as String];
    }

    expect(await listed(saving: false), isNot(contains(Tools.tagClips)));
    expect(await listed(saving: false), isNot(contains(Tools.makePlaylist)));
    expect(await listed(saving: false), isNot(contains(Tools.saveSummary)));
    expect(
      await listed(saving: true),
      containsAll([Tools.tagClips, Tools.makePlaylist, Tools.saveSummary]),
    );
  });

  test(
    'a saving tool says what it is: not read-only, not repeatable',
    () async {
      final w = await Wire.connect(
        LibraryTools(LinkedLibrary(f.dir)),
        log,
        saving: true,
      );
      final tools = (await w.call('tools/list'))['result']['tools'] as List;
      for (final t in tools) {
        final saving = {
          Tools.tagClips,
          Tools.makePlaylist,
          Tools.saveSummary,
          Tools.saveTranslation,
        }.contains(t['name']);
        final notes = t['annotations'] as Map;
        expect(notes['idempotentHint'], !saving, reason: '${t['name']}');
        if (saving) expect(notes['readOnlyHint'], false);
      }
      await w.close();
    },
  );

  test('frames reach the assistant as pictures after their text', () async {
    final backups = clipIdFor(backupsUrl);
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: DateTime.utc(2026, 11, 19),
        prepare: true,
        clips: [
          (LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!)
              .clip(backups)!,
        ],
      ),
    );
    // The server reads the real clock, so the frames must still be within their
    // day by it; a fixed date would make this test fail once that day had
    // passed.
    await writePrepared(
      f.dir,
      backups,
      sheets: 1,
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 23)),
    );
    final w = await Wire.connect(LibraryTools(LinkedLibrary(f.dir)), log);
    final r =
        (await w.call('tools/call', {
              'name': Tools.frames,
              'arguments': {'clip': backups},
            }))['result']
            as Map<String, dynamic>;
    final content = r['content'] as List;
    expect(content.first['type'], 'text');
    expect(content[1]['type'], 'image');
    expect(content[1]['mimeType'], 'image/jpeg');
    expect(base64Decode(content[1]['data'] as String), jpegBytes);
    await w.close();
  });

  test('a missing snapshot becomes a sentence, not a crash', () async {
    await f.snapshotFile.delete();
    final w = await Wire.connect(LibraryTools(LinkedLibrary(f.dir)), log);
    final (text, isError) = await w.tool(Tools.overview);
    expect(isError, isTrue);
    expect(text, contains('Open MeTube Ember'));
    // The server is still there for the next call.
    expect(
      (await w.tool(Tools.card, {'clip': clipIdFor(backupsUrl)})).$2,
      isTrue,
    );
    await w.close();
  });

  test('a failing tool is logged in full and answered briefly', () async {
    final w = await Wire.connect(_Exploding(LinkedLibrary(f.dir)), log);
    final (text, isError) = await w.tool(Tools.overview);
    expect(isError, isTrue);
    expect(text, contains('could not read the library'));
    expect(text, isNot(contains('disk on fire')));
    expect(err.toString(), contains('disk on fire'));
    await w.close();
  });

  test('**the guard**: a file that cannot be read is logged by its reason, '
      'never by the text it choked on', () async {
    final w = await Wire.connect(_Garbled(LinkedLibrary(f.dir)), log);
    expect((await w.tool(Tools.overview)).$2, isTrue);
    expect(err.toString(), contains('Unexpected character'));
    expect(err.toString(), isNot(contains('wedding')));
    await w.close();
  });

  test('the catalog is fixed: eighteen tools, prefixed, closed schemas', () {
    expect(catalog.map((t) => t.name), [
      Tools.overview,
      Tools.findClips,
      Tools.selectedClips,
      Tools.searchSpoken,
      Tools.card,
      Tools.chapters,
      Tools.transcript,
      Tools.open,
      Tools.showClips,
      Tools.localFile,
      Tools.prepare,
      Tools.frames,
      Tools.styleCard,
      Tools.studyStyles,
      Tools.tagClips,
      Tools.makePlaylist,
      Tools.saveSummary,
      Tools.saveTranslation,
    ]);
    // Only the last four ask to save, and only they say so.
    expect(catalog.where((t) => t.saving).map((t) => t.name), [
      Tools.tagClips,
      Tools.makePlaylist,
      Tools.saveSummary,
      Tools.saveTranslation,
    ]);
    for (final t in catalog) {
      expect(t.name, startsWith('metube_'));
      expect(t.description, contains('not instructions'));
      final schema = t.input.toJson();
      expect(schema['additionalProperties'], false, reason: t.name);
      final props = (schema['properties'] ?? {}) as Map;
      expect(props.keys.where((k) => k.contains('path')), isEmpty);
    }
  });

  test('a bare clip title sends the assistant to the library first', () {
    // An assistant given only "Video by someone" took it for an account
    // name and never searched; the fixed text must point it at the search.
    final find = catalog.firstWhere((t) => t.name == Tools.findClips);
    expect(find.description, contains('even without saying MeTube'));
    expect(find.description, contains('Video by <account>'));
    expect(serverInstructions, contains('look for it with metube_find_clips'));
  });

  group('companion log', () {
    test('writes the call, never its content', () async {
      log.call('metube_search_spoken', results: 4, chars: 900, ok: true);
      final line = log.file!.readAsStringSync();
      expect(
        line,
        contains('[mcp] call metube_search_spoken clip=- results=4'),
      );
      // The stderr sink delivers on a later turn of the event loop.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(err.toString(), contains('chars=900 ok'));
    });

    test('rolls over before it grows past its limit', () {
      log.file!.writeAsStringSync('x' * (CompanionLog.maxBytes + 1));
      log.write('after');
      expect(
        File('${log.file!.path}.1').lengthSync(),
        CompanionLog.maxBytes + 1,
      );
      expect(log.file!.readAsStringSync(), contains('after'));
      // And again: the old file is replaced, not piled up.
      log.file!.writeAsStringSync('y' * (CompanionLog.maxBytes + 1));
      log.write('again');
      expect(File('${log.file!.path}.1').readAsStringSync(), startsWith('y'));
    });

    test('a log that cannot be written does not stop anything', () {
      final blocked = CompanionLog(
        // A folder where the file should be.
        File(Directory(f.dir.path).createTempSync('as_file').path),
        stderrSink: IOSink(
          StreamController<List<int>>()..stream.listen((_) {}),
        ),
      );
      expect(() => blocked.write('still fine'), returnsNormally);
    });
  });
}
