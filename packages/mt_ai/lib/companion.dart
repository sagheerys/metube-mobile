/// What the companion executable is built from: the linked library, its
/// tools and the MCP server around them.
///
/// Kept apart from `mt_ai.dart`, which the apps import, so that the
/// executable's import graph holds only what it runs. A guard test walks
/// that graph and fails on anything that could open a socket.
library;

export 'src/link/library_tools.dart';
export 'src/link/linked_library.dart';
export 'src/link/local_file_tools.dart';
export 'src/link/look_tools.dart';
export 'src/link/point_tools.dart';
export 'src/link/prepare_tools.dart';
export 'src/link/references_tools.dart';
export 'src/link/save_tools.dart';
export 'src/link/spoken_tools.dart';
export 'src/link/style_tools.dart';
export 'src/link/tool_answer.dart' show ToolAnswer;
export 'src/mcp/companion_log.dart';
export 'src/mcp/companion_server.dart' show companionVersion, serveOverStdio;
export 'src/mcp/ember_launcher.dart' show launchEmber;
