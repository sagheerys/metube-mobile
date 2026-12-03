import 'dart:io';

import 'package:test/test.dart';

import 'support/import_graph.dart';

/// The promises about the companion executable that must hold in the code,
/// not only in its comments: it has no network, it cannot hold the app's
/// secret store, and nothing but the protocol reaches its stdout.
void main() {
  const entry = 'bin/metube_mcp.dart';

  group('no network in the companion', () {
    late ImportGraph graph;
    setUpAll(() => graph = ImportGraph.walk(entry));

    test('no reachable library opens a connection', () {
      expect(networkUsers(graph), isEmpty);
    });

    test('no network package is reachable', () {
      expect(graph.packages.intersection(networkPackages), isEmpty);
    });

    test('the walk really covers the companion', () {
      // A walk that stopped early would pass every check above.
      expect(graph.files.length, greaterThan(40));
      expect(graph.packages, containsAll(['mcp_dart', 'mt_transcripts']));
    });

    test('the guard catches the network when it is there', () {
      // The MCP package's main library exports its HTTP client: importing it
      // instead of the server libraries must fail this guard.
      // Inside the package, so the workspace resolution is found.
      final probe = File('test/support/_network_probe.dart');
      addTearDown(() {
        if (probe.existsSync()) probe.deleteSync();
      });
      // With a byte-order mark, as some editors save files on Windows.
      probe.writeAsStringSync(
        "﻿import 'package:mcp_dart/mcp_dart.dart';\nvoid main() {}\n",
      );
      final bad = ImportGraph.walk(probe.path);
      expect(bad.packages, contains('http'));
      expect(networkUsers(bad), isNotEmpty);
    });

    test('**the guard**: the pattern knows every way dart:io connects, '
        'and leaves files and processes alone', () {
      for (final code in [
        'Socket.startConnect(host, 80)',
        'await Socket.connect(host, 80)',
        'Socket . startConnect(host, 80)',
        'RawSocket.connect(host, 80)',
        'SecureSocket.startConnect(host, 443)',
        'RawSecureSocket.connect(host, 443)',
        'ServerSocket.bind(any, 0)',
        'SecureServerSocket.bind(any, 0, context)',
        'RawServerSocket.bind(any, 0)',
        'RawSecureServerSocket.bind(any, 0, context)',
        'RawDatagramSocket.bind(any, 0)',
        'RawSynchronousSocket.connectSync(host, 80)',
        'HttpClient()',
        'HttpServer.bind(any, 0)',
        'HttpOverrides.global = o',
        'WebSocket.connect(url)',
        'WebSocketTransformer.upgrade(request)',
        'ConnectionTask<Socket> task',
        'NetworkInterface.list()',
        'InternetAddress.lookup(host)',
        'InternetAddress.reverse(address)',
      ]) {
        expect(networkUse.hasMatch(code), isTrue, reason: code);
      }
      for (final code in [
        'Process.start(exe, args)',
        'on SocketException catch (e)',
        'stdin.transform(utf8.decoder)',
        'File(path).readAsString()',
        'InternetAddress.loopbackIPv4',
      ]) {
        expect(networkUse.hasMatch(code), isFalse, reason: code);
      }
    });
  });

  test('the companion cannot reach Flutter or the secret store', () {
    final g = ImportGraph.walk(entry);
    expect(
      g.packages.intersection({
        'flutter',
        'flutter_secure_storage',
        'mt_ui',
        'mt_media',
        'shared_preferences',
      }),
      isEmpty,
    );
    // The main mt_core library also exports the server client.
    final barrel = File('../mt_core/lib/mt_core.dart').absolute.uri;
    expect(g.files, isNot(contains(File.fromUri(barrel).path)));
  });

  test('nothing in the package writes to stdout by itself', () {
    final offenders = <String>[];
    for (final dir in ['lib', 'bin']) {
      for (final f in Directory(dir).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final code = f.readAsStringSync().replaceAll(RegExp(r'//.*'), '');
        if (RegExp(r'\bprint\(|\bstdout\b').hasMatch(code)) {
          offenders.add(f.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
