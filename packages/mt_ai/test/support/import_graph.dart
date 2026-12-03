import 'dart:convert';
import 'dart:io';

/// The libraries reachable from a Dart file by following its imports,
/// exports and parts, on every branch of a conditional import — a superset
/// of what any platform compiles.
class ImportGraph {
  ImportGraph._(this.files, this.packages);

  /// Every reachable library, as an absolute path.
  final Set<String> files;

  /// Every package named in a reachable import.
  final Set<String> packages;

  static final _directive = RegExp(
    r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]((?:\s+if\s*\([^)]*\)\s*['"][^'"]+['"])*)''',
    multiLine: true,
  );
  static final _conditional = RegExp(r'''if\s*\([^)]*\)\s*['"]([^'"]+)['"]''');

  static ImportGraph walk(String entry) {
    final roots = _packageRoots(File(entry).parent);
    final seen = <String>{}, packages = <String>{};
    // URIs throughout: resolving one against another normalizes the path,
    // so a file is never counted twice under two spellings.
    final stack = [File(entry).absolute.uri];
    while (stack.isNotEmpty) {
      final at = stack.removeLast();
      final file = File.fromUri(at);
      if (!seen.add(file.path) || !file.existsSync()) continue;
      for (final m in _directive.allMatches(_source(file))) {
        final uris = [
          m.group(1)!,
          ..._conditional.allMatches(m.group(2) ?? '').map((c) => c.group(1)!),
        ];
        for (final uri in uris) {
          if (uri.startsWith('dart:')) continue;
          if (uri.startsWith('package:')) {
            final name = uri.substring(8).split('/').first;
            packages.add(name);
            final root = roots[name];
            if (root != null) {
              stack.add(root.resolve(uri.substring(9 + name.length)));
            }
          } else {
            stack.add(at.resolve(uri));
          }
        }
      }
    }
    return ImportGraph._(seen, packages);
  }

  /// The source without a byte-order mark: one before the first import
  /// would hide it from the pattern, and the guard would pass by mistake.
  static String _source(File f) {
    final text = f.readAsStringSync();
    return text.startsWith('﻿') ? text.substring(1) : text;
  }

  /// Package name to its `lib` folder, from the workspace's resolution.
  static Map<String, Uri> _packageRoots(Directory from) {
    var dir = from.absolute;
    while (true) {
      final config = File('${dir.path}/.dart_tool/package_config.json');
      if (config.existsSync()) {
        final json = jsonDecode(config.readAsStringSync()) as Map;
        final base = config.parent.uri;
        Uri folder(String uri) =>
            base.resolve(uri.endsWith('/') ? uri : '$uri/');
        return {
          for (final p in json['packages'] as List)
            p['name'] as String: folder(p['rootUri'] as String)
                .resolve(p['packageUri'] as String? ?? 'lib/'),
        };
      }
      final parent = dir.parent;
      if (parent.path == dir.path) {
        throw StateError('No package_config.json above ${from.path}');
      }
      dir = parent;
    }
  }
}

/// A class or call that opens a connection. `dart:io` itself is allowed:
/// the companion needs files and stdio. Every socket class is named, not
/// only its `connect`: `Socket.startConnect`, a server socket, or a socket
/// handed in as a type reach the network as well.
final networkUse = RegExp(
  r'\b(?:HttpClient|HttpServer|HttpOverrides|WebSocket|WebSocketTransformer|'
  r'(?:Raw)?(?:Secure)?(?:Server)?Socket|RawDatagramSocket|'
  r'RawSynchronousSocket|ConnectionTask|NetworkInterface|'
  r'InternetAddress\s*\.\s*(?:lookup|reverse))\b',
);

/// Packages whose purpose is the network.
const networkPackages = {
  'http',
  'dio',
  'web_socket_channel',
  'shelf',
  'http2',
  'grpc',
  'socket_io_client',
};

/// The reachable libraries that name a [networkUse], outside comments.
List<String> networkUsers(ImportGraph g) => [
  for (final path in g.files)
    if (networkUse.hasMatch(
      File(path).readAsStringSync().replaceAll(RegExp(r'//.*'), ''),
    ))
      path,
];
