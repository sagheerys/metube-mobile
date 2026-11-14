// The companion MCP server for MeTube Ember. An assistant on the same
// computer starts it and talks to it over stdin and stdout; it reads the
// library snapshot Ember wrote and the transcripts it names, and nothing
// else. It has no network access and knows no server address or password.
// The one thing it starts is Ember itself, to play a clip the user asked
// for.
//
// Usage: metube-mcp [--data <folder>]
// The folder defaults to Ember's data folder, %APPDATA%\MeTube Ember.
import 'dart:io';

import 'package:mt_ai/companion.dart';

Future<void> main(List<String> args) async {
  final data = _dataFolder(args);
  final log = CompanionLog(
    data == null
        ? null
        : File(
            [data.path, 'link', 'companion.log'].join(Platform.pathSeparator),
          ),
  );
  if (data == null) {
    log.write('no data folder: APPDATA is not set and --data was not given');
    exitCode = 64;
    return;
  }
  log.write('started, version $companionVersion, pid $pid');
  await serveOverStdio(
    LibraryTools(LinkedLibrary(data), launch: launchEmber),
    log,
  );
}

Directory? _dataFolder(List<String> args) {
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (a.startsWith('--data=')) return Directory(a.substring(7));
    if (a == '--data' && i + 1 < args.length) return Directory(args[i + 1]);
  }
  final appData = Platform.environment['APPDATA'];
  if (appData == null || appData.isEmpty) return null;
  return Directory([appData, 'MeTube Ember'].join(Platform.pathSeparator));
}
