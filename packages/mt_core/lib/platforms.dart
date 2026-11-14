/// Which platform a link belongs to, and nothing else.
///
/// A narrow entry point beside `mt_core.dart` for code that must stay off
/// the network: the full library also exports the server client, so
/// importing it pulls an HTTP stack into the import graph. The companion
/// MCP executable reads transcripts through `mt_transcripts`, and a guard
/// test fails if anything it imports can open a socket.
library;

export 'src/urls/platform_detector.dart';
