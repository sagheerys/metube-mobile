// The only file that knows the MCP package, so swapping it stays a change
// in one place. It imports the server, stdio and types libraries directly:
// the package's main library also exports its client and HTTP transports,
// and the companion must have nothing in its import graph that can open a
// socket (a guard test checks this).
// ignore_for_file: implementation_imports
import 'dart:convert';

import 'package:mcp_dart/src/server/mcp_server.dart';
import 'package:mcp_dart/src/server/server.dart';
import 'package:mcp_dart/src/server/stdio.dart';
import 'package:mcp_dart/src/shared/logging.dart';
import 'package:mcp_dart/src/types.dart';

import '../link/library_tools.dart';
import '../link/linked_library.dart';
import '../link/local_file_tools.dart';
import '../link/point_tools.dart';
import '../link/prepare_tools.dart';
import '../link/references_tools.dart';
import '../link/save_tools.dart';
import '../link/spoken_tools.dart';
import '../link/style_tools.dart';
import '../link/tool_answer.dart';
import 'companion_log.dart';
import 'tool_catalog.dart';

/// The companion's version, reported to the assistant on connect.
const companionVersion = '0.1.0';

/// Builds the MCP server with the tools of [catalog], in its order,
/// answering from [tools]. The saving tools are listed only when [saving].
McpServer buildCompanionServer(
  LibraryTools tools,
  CompanionLog log, {
  bool saving = false,
}) {
  final server = McpServer(
    const Implementation(name: 'metube', version: companionVersion),
    options: const McpServerOptions(
      capabilities: ServerCapabilities(tools: ServerCapabilitiesTools()),
      instructions: serverInstructions,
    ),
  );
  for (final spec in catalog) {
    if (spec.saving && !saving) continue;
    server.registerTool(
      spec.name,
      title: spec.title,
      description: spec.description,
      inputSchema: spec.input,
      annotations: ToolAnnotations(
        title: spec.title,
        readOnlyHint: spec.readOnly,
        destructiveHint: false,
        idempotentHint: !spec.saving,
        openWorldHint: false,
      ),
      callback: (args, _) async {
        final clip = args['clip'];
        final answer = await _answer(
          spec.name,
          args,
          tools,
          log,
          assistant: server.server.getClientVersion()?.name,
        );
        log.call(
          spec.name,
          clip: clip is String && clip.length <= 32 ? clip : null,
          chars: answer.length,
          results: answer.results,
          // Asked, preparing or ready: the log tells a new request from
          // the assistant checking on one under way. Finding a clip's file
          // says the same of a copy from the server.
          state:
              (spec.name == Tools.prepare || spec.name == Tools.localFile) &&
                  !answer.isError
              ? _stateOf(answer.text)
              : null,
          ok: !answer.isError,
          refused: answer.refused,
        );
        return CallToolResult(
          content: [
            TextContent(text: answer.text),
            for (final p in answer.pictures)
              ImageContent(data: base64Encode(p), mimeType: 'image/jpeg'),
          ],
          isError: answer.isError,
        );
      },
    );
  }
  return server;
}

/// Serves [tools] over stdin and stdout until the assistant closes them.
/// Whether saving is allowed is read once, at start: an assistant asks for
/// the tool list when it connects, and a later change reaches it on the
/// next start, which is when it asks again.
Future<void> serveOverStdio(LibraryTools tools, CompanionLog log) async {
  // The package's own messages go to the companion log, warnings and up.
  setMcpLogHandler((name, level, message) {
    if (level.index >= LogLevel.warn.index) log.write('$name: $message');
  });
  final saving = await tools.library.snapshot().then(
    (s) => s.save,
    onError: (Object _) => false,
  );
  await buildCompanionServer(
    tools,
    log,
    saving: saving,
  ).connect(StdioServerTransport());
}

/// The `state` of a preparing or file answer; null when it has none.
String? _stateOf(String text) {
  try {
    return switch (jsonDecode(text)) {
      {'state': final String s} => s,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

Future<ToolAnswer> _answer(
  String tool,
  Map<String, dynamic> a,
  LibraryTools tools,
  CompanionLog log, {
  String? assistant,
}) async {
  String? text(String key) => switch (a[key]) {
    final String s when s.trim().isNotEmpty => s.trim(),
    _ => null,
  };
  int? number(String key) => switch (a[key]) {
    final int n => n,
    final double d when d.isFinite => d.round(),
    _ => null,
  };
  try {
    return switch (tool) {
      Tools.overview => await tools.overview(),
      Tools.findClips => await tools.findClips(
        query: text('query'),
        folder: text('folder'),
        tag: text('tag'),
        channel: text('channel'),
        platform: text('platform'),
        cursor: a['cursor'],
        limit: number('limit') ?? 20,
      ),
      Tools.selectedClips => await tools.selectedClips(
        cursor: a['cursor'],
        limit: number('limit') ?? 20,
      ),
      Tools.showClips => await tools.showClips(
        a['clips'],
        assistant: assistant,
      ),
      Tools.searchSpoken => await tools.searchSpoken(
        text('phrase') ?? '',
        cursor: a['cursor'],
        limit: number('limit') ?? 10,
      ),
      Tools.card => await tools.card(text('clip') ?? ''),
      Tools.chapters => await tools.chapters(
        text('clip') ?? '',
        language: text('language'),
      ),
      Tools.transcript => await tools.transcript(
        text('clip') ?? '',
        language: text('language'),
        text: text('text') ?? 'spoken',
        fromSec: number('from_sec') ?? 0,
        toSec: number('to_sec'),
        maxChars: number('max_chars') ?? 6000,
      ),
      Tools.open => await tools.openClip(
        text('clip') ?? '',
        atSec: number('at_sec') ?? 0,
      ),
      Tools.localFile => await tools.localFile(text('clip') ?? ''),
      Tools.prepare => await tools.prepareClip(
        text('clip') ?? '',
        style: a['study_style'] == true,
      ),
      Tools.studyStyles => await tools.studyStyles(
        tag: text('tag'),
        clips: a['clips'],
      ),
      Tools.styleCard => await tools.styleCard(
        text('clip') ?? '',
        fromBurst: number('from_burst') ?? 0,
      ),
      Tools.frames => await tools.frames(
        text('clip') ?? '',
        page: number('page') ?? 1,
        atSec: number('at_sec'),
        fromSec: number('from_sec'),
        toSec: number('to_sec'),
        region: text('region'),
      ),
      Tools.tagClips => await tools.tagClips(
        text('tag') ?? '',
        a['clips'],
        assistant: assistant,
      ),
      Tools.makePlaylist => await tools.makePlaylist(
        text('name') ?? '',
        a['clips'],
        assistant: assistant,
      ),
      Tools.saveSummary => await tools.saveSummary(
        text('clip') ?? '',
        a['summary'],
        points: a['points'],
        mentions: a['mentions'],
        assistant: assistant,
      ),
      Tools.saveTranslation => await tools.saveTranslation(
        text('clip') ?? '',
        text('language') ?? '',
        text('from') ?? '',
        a['lines'],
        assistant: assistant,
      ),
      _ => const ToolAnswer.error('Unknown tool.'),
    };
  } on LinkUnavailable catch (e) {
    return ToolAnswer.error(e.message);
  } catch (e, st) {
    // A bad call must never bring the companion down: the assistant would
    // lose every tool until it restarts. The details stay in the log.
    // A format error's own text quotes the file it choked on, which may be
    // a title or a transcript line: the log keeps only its reason.
    final why = e is FormatException ? 'at ${e.offset}: ${e.message}' : '$e';
    log.write('$tool failed: ${e.runtimeType}: $why\n$st');
    return const ToolAnswer.error(
      'MeTube could not read the library just now. Try again; if it keeps '
      'failing, the details are in the MeTube MCP log.',
    );
  }
}
