/// The parts of the transcripts package that never touch the network:
/// the transcript model, its search, chapters and reading view, and the
/// text read off a clip's screen.
///
/// A narrow entry point beside `mt_transcripts.dart`, which also exports the
/// subtitle fetcher and through it the server client. The companion MCP
/// executable imports this one, and a guard test fails if anything it can
/// reach opens a socket.
library;

export 'src/chapters.dart';
export 'src/reading.dart';
export 'src/screen_text.dart' show ScreenLine, ScreenText;
export 'src/search_text.dart';
export 'src/source_choice.dart';
export 'src/transcript.dart';
export 'src/transcript_index.dart';
