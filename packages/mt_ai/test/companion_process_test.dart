@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

// The tool list itself, to count what the process lists.
// ignore: implementation_imports
import 'package:mt_ai/src/mcp/tool_catalog.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

/// The companion as an assistant runs it: a separate process spoken to in
/// MCP over stdin and stdout, in both eras of the protocol.
class Companion {
  Companion._(this._process) {
    _process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          _lines.add(line);
          final msg = jsonDecode(line) as Map<String, dynamic>;
          if (_waiting.remove(msg['id']) case final c?) c.complete(msg);
        });
    _process.stderr.transform(utf8.decoder).listen(_stderr.write);
  }

  final Process _process;
  final _lines = <String>[];
  final _stderr = StringBuffer();
  final _waiting = <int, Completer<Map<String, dynamic>>>{};
  var _id = 0;

  static Future<Companion> start(Directory data) async => Companion._(
    await Process.start(Platform.resolvedExecutable, [
      'run',
      'bin/metube_mcp.dart',
      '--data',
      data.path,
    ]),
  );

  Future<Map<String, dynamic>> request(
    String method, [
    Map<String, Object?> params = const {},
  ]) {
    final id = ++_id;
    final c = _waiting[id] = Completer();
    _send({'jsonrpc': '2.0', 'id': id, 'method': method, 'params': params});
    return c.future.timeout(const Duration(seconds: 60));
  }

  void notify(String method) =>
      _send({'jsonrpc': '2.0', 'method': method, 'params': {}});

  void _send(Map<String, Object?> m) => _process.stdin.writeln(jsonEncode(m));

  /// Every line the companion wrote to stdout, which must all be protocol.
  List<String> get stdoutLines => _lines;
  String get stderrText => _stderr.toString();

  Future<int> close() async {
    await _process.stdin.close();
    return _process.exitCode.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _process.kill();
        return -1;
      },
    );
  }
}

const _client = {'name': 'test-client', 'version': '1.0.0'};

Map<String, dynamic> _toolBody(Map<String, dynamic> response) {
  final result = response['result'] as Map<String, dynamic>;
  expect(result['isError'], isNot(true), reason: '$result');
  final text = (result['content'] as List).single['text'] as String;
  return jsonDecode(text) as Map<String, dynamic>;
}

void main() {
  late LibraryFixture f;
  setUpAll(() async => f = await sampleLibrary());
  tearDownAll(() => f.dispose());

  test('the initialize era: tools listed and answered', () async {
    final c = await Companion.start(f.dir);
    final init = await c.request('initialize', {
      'protocolVersion': '2025-11-25',
      'capabilities': {},
      'clientInfo': _client,
    });
    expect(init['result']['protocolVersion'], '2025-11-25');
    expect(init['result']['serverInfo']['name'], 'metube');
    c.notify('notifications/initialized');

    final tools = (await c.request('tools/list'))['result']['tools'] as List;
    expect(
      [for (final t in tools) t['name']],
      [
        'metube_library_overview',
        'metube_find_clips',
        'metube_selected_clips',
        'metube_search_spoken',
        'metube_get_card',
        'metube_get_chapters',
        'metube_get_transcript',
        'metube_open_clip',
        'metube_show_clips',
        'metube_get_local_file',
        'metube_prepare_clip',
        'metube_get_frames',
        'metube_get_style_card',
        'metube_study_styles',
      ],
    );
    expect(init['result']['instructions'], contains('metube_open_clip'));
    for (final t in tools) {
      expect(t['annotations'], {
        'title': t['title'],
        // Opening a clip, preparing one or several and finding a clip's
        // file (which copies one only on the server) are not reading.
        'readOnlyHint': !{
          'metube_open_clip',
          'metube_show_clips',
          'metube_get_local_file',
          'metube_prepare_clip',
          'metube_study_styles',
        }.contains(t['name']),
        'destructiveHint': false,
        'idempotentHint': true,
        'openWorldHint': false,
      });
      final props = (t['inputSchema']['properties'] ?? {}) as Map;
      // No tool takes a path: every handle is a clip id from the snapshot.
      expect(
        props.keys.where(
          (k) => RegExp('path|file|dir|folder_path').hasMatch(k),
        ),
        isEmpty,
      );
      expect(t['inputSchema']['additionalProperties'], false);
    }

    final overview = _toolBody(
      await c.request('tools/call', {
        'name': 'metube_library_overview',
        'arguments': {},
      }),
    );
    expect(overview['clips'], 3);

    final found = _toolBody(
      await c.request('tools/call', {
        'name': 'metube_search_spoken',
        'arguments': {'phrase': 'test the restore'},
      }),
    );
    expect(found['total'], 2);

    // A made-up argument is refused by the schema, and the server stays up.
    final bad = await c.request('tools/call', {
      'name': 'metube_get_card',
      'arguments': {'clip': 'c_0000000000000000', 'path': r'C:\x'},
    });
    expect(bad['result']['isError'], true);
    final again = await c.request('tools/call', {
      'name': 'metube_get_card',
      'arguments': {'clip': 'c_0000000000000000'},
    });
    expect(again['result']['isError'], true);
    expect(again['result']['content'][0]['text'], contains('link scope'));

    expect(await c.close(), 0);
    for (final line in c.stdoutLines) {
      expect(jsonDecode(line)['jsonrpc'], '2.0', reason: line);
    }
    // The log names tools and clips, never what was searched for.
    expect(c.stderrText, contains('call metube_search_spoken'));
    expect(c.stderrText, isNot(contains('restore')));
  });

  test('the 2026-07-28 era: discover, then stateless calls', () async {
    final c = await Companion.start(f.dir);
    const meta = {
      'io.modelcontextprotocol/protocolVersion': '2026-07-28',
      'io.modelcontextprotocol/clientInfo': _client,
      'io.modelcontextprotocol/clientCapabilities': <String, Object>{},
    };
    final discover = await c.request('server/discover', {'_meta': meta});
    expect(
      discover['result']['supportedVersions'] as List,
      contains('2026-07-28'),
    );
    final tools = await c.request('tools/list', {'_meta': meta});
    // Saving is not allowed in the sample, so its two tools are not listed.
    expect(
      (tools['result']['tools'] as List),
      hasLength(catalog.where((t) => !t.saving).length),
    );
    final card = _toolBody(
      await c.request('tools/call', {
        '_meta': meta,
        'name': 'metube_find_clips',
        'arguments': {'query': 'Home Lab'},
      }),
    );
    expect(
      (card['clips'] as List).single['title'],
      'Home Lab Hour, episode 12',
    );
    expect(await c.close(), 0);
    for (final line in c.stdoutLines) {
      expect(jsonDecode(line)['jsonrpc'], '2.0', reason: line);
    }
  });
}
