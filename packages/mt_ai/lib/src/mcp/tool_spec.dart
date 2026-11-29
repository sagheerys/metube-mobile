part of 'tool_catalog.dart';

/// One tool as the assistant sees it.
class ToolSpec {
  const ToolSpec(
    this.name,
    this.title,
    this.description,
    this.input, {
    this.readOnly = true,
    this.saving = false,
  });
  final String name;
  final String title;
  final String description;
  final ToolInputSchema input;

  /// False for the one tool that does something on the computer, so the
  /// assistant can ask the user before calling it.
  final bool readOnly;

  /// One of the tools that ask to save into the library: listed only when
  /// the user allows saving, so an assistant without leave never sees it.
  final bool saving;
}

/// Where a clip is kept on this computer, listed after opening one: only
/// an assistant that can run commands can use the path.
final _localFileTool = ToolSpec(
  Tools.localFile,
  'Find a clip\'s file',
  'The full path of one shared clip\'s copy on the user\'s computer, for an '
      'assistant that can run commands there, as in Claude Code, to read '
      'or make new files from instead of fetching the clip from the internet. A clip '
      'that plays only from the user\'s server has none. Never change, '
      'move or delete the file.$_trailer',
  JsonSchema.object(
    properties: {'clip': _clip},
    required: ['clip'],
    additionalProperties: false,
  ),
);
