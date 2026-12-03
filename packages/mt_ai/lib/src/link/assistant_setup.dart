import 'dart:convert';
import 'dart:io';
import 'dart:math';

part 'settings_shape.dart';

/// The assistants the link page can set up by itself, by editing their
/// MCP settings file. Others get the setup text to paste.
enum LinkedAssistant { claudeDesktop, lmStudio }

/// The name the companion is listed under in an assistant's settings.
const linkServerName = 'metube';

/// Where an assistant keeps its MCP settings on this computer, and whether
/// it seems to be installed at all.
class AssistantPlace {
  const AssistantPlace(
    this.settings, {
    required this.installed,
    this.shape = SettingsShape.serverMap,
  });
  final File settings;
  final bool installed;
  final SettingsShape shape;
}

/// Finds [a]'s settings file from the environment ([env] is
/// `Platform.environment`).
///
/// Claude Desktop from the Microsoft Store does not read the documented
/// `%APPDATA%\Claude` file: it keeps its settings, MCP servers included,
/// in `%LOCALAPPDATA%\Claude-Data\claude_<package id>`. LM Studio's Bionic
/// app does not read the documented `.lmstudio\mcp.json` either: its MCP
/// page lists the servers in a file of its own, in another shape.
AssistantPlace? placeOf(LinkedAssistant a, Map<String, String> env) {
  String? dir(String key) {
    final v = env[key];
    return v == null || v.isEmpty ? null : v;
  }

  switch (a) {
    case LinkedAssistant.claudeDesktop:
      final local = dir('LOCALAPPDATA');
      if (local != null) {
        final store = _newestChild(
          Directory(_join([local, 'Claude-Data'])),
          'claude_',
        );
        if (store != null) {
          return AssistantPlace(
            File(_join([store.path, 'claude_desktop_config.json'])),
            installed: true,
          );
        }
      }
      final roaming = dir('APPDATA');
      if (roaming == null) return null;
      final folder = Directory(_join([roaming, 'Claude']));
      return AssistantPlace(
        File(_join([folder.path, 'claude_desktop_config.json'])),
        installed: folder.existsSync(),
      );
    case LinkedAssistant.lmStudio:
      final home = dir('USERPROFILE');
      if (home == null) return null;
      final folder = Directory(_join([home, '.lmstudio']));
      final bionic = Directory(_join([folder.path, 'apps', 'bionic']));
      if (bionic.existsSync()) {
        return AssistantPlace(
          File(_join([bionic.path, '.internal', 'ng-mcp.json'])),
          installed: true,
          shape: SettingsShape.serverList,
        );
      }
      return AssistantPlace(
        File(_join([folder.path, 'mcp.json'])),
        installed: folder.existsSync(),
      );
  }
}

/// How [settings] relates to the companion at [exe].
enum LinkState { notLinked, linked, otherPath, unreadable }

/// The JSON an assistant needs to start the companion. No arguments: the
/// companion finds Ember's data folder by itself.
Map<String, Object?> serverEntry(String exe) => {'command': exe, 'args': []};

/// The text "copy MCP setup" puts on the clipboard, with the full path, for
/// an assistant the page cannot set up by itself; and, in [shape], what the
/// link dialog shows will be written.
String setupText(String exe, {SettingsShape shape = SettingsShape.serverMap}) =>
    const JsonEncoder.withIndent('  ').convert(_setupJson(exe, shape));

/// Reads [settings] and says whether it starts the companion at [exe].
Future<LinkState> linkStateOf(
  File settings,
  String exe, {
  SettingsShape shape = SettingsShape.serverMap,
}) async {
  final Map<String, Object?> json;
  try {
    if (!await settings.exists()) return LinkState.notLinked;
    final read = _decode(await settings.readAsString());
    if (read == null) return LinkState.unreadable;
    json = read;
  } on FileSystemException {
    return LinkState.unreadable;
  }
  final entry = _entryOf(json, shape);
  if (entry == null) return LinkState.notLinked;
  final command = _commandOf(entry, shape);
  return command is String && _samePath(command, exe)
      ? LinkState.linked
      : LinkState.otherPath;
}

/// Why a settings file was left as it was.
class SetupRefused implements Exception {
  const SetupRefused(this.reason);
  final String reason;
  @override
  String toString() => reason;
}

/// Adds the companion at [exe] to [settings], or points the existing entry
/// at [exe], keeping everything else in the file. Copies of the file are
/// kept next to it first (see [originalCopyOf] and [latestCopyOf]). A file
/// that is not valid JSON is not touched: rewriting it would lose what the
/// user had in it.
Future<void> linkAssistant(
  File settings,
  String exe, {
  SettingsShape shape = SettingsShape.serverMap,
}) async {
  final json = await _readForEdit(settings, shape);
  _putOurs(json, exe, shape);
  await _write(settings, json);
}

/// Removes the companion from [settings], keeping everything else.
Future<void> unlinkAssistant(
  File settings, {
  SettingsShape shape = SettingsShape.serverMap,
}) async {
  if (!await settings.exists()) return;
  final json = await _readForEdit(settings, shape);
  if (_entryOf(json, shape) == null) return;
  _removeOurs(json, shape);
  await _write(settings, json);
}

/// The copy of [settings] as it was before MeTube first changed it, kept
/// so that every link and unlink can be undone by hand. Written once and
/// never replaced.
File originalCopyOf(File settings) => File('${settings.path}.metube-original');

/// The copy of [settings] as it was before MeTube's most recent change.
/// Its name is the one the single copy of earlier versions had, so a copy
/// already on disk keeps its meaning.
File latestCopyOf(File settings) => File('${settings.path}.metube-backup');

/// Reads [settings] for an edit and keeps its copies. Only two: the file
/// may hold other MCP servers' keys and passwords, and every further copy
/// is one more copy of them on disk. A file that does not exist yet, or is
/// empty, has nothing of the user's in it to keep.
Future<Map<String, Object?>> _readForEdit(
  File settings,
  SettingsShape shape,
) async {
  if (!await settings.exists()) return {};
  final text = await settings.readAsString();
  if (text.trim().isEmpty) return {};
  final json = _decode(text);
  if (json == null) {
    throw const SetupRefused('settings file is not valid JSON');
  }
  await _keepOriginal(settings, json, shape);
  await settings.copy(latestCopyOf(settings).path);
  return json;
}

/// Writes the original copy when there is none yet. The file holds the
/// user's own settings only while it has no entry of ours; once it has
/// one (linked by a version that kept a single copy), the earlier copy is
/// the user's own file if it has no entry of ours either.
Future<void> _keepOriginal(
  File settings,
  Map<String, Object?> json,
  SettingsShape shape,
) async {
  final original = originalCopyOf(settings);
  if (await original.exists()) return;
  if (_entryOf(json, shape) == null) {
    await settings.copy(original.path);
    return;
  }
  final latest = latestCopyOf(settings);
  try {
    if (!await latest.exists()) return;
    final kept = _decode(await latest.readAsString());
    if (kept != null && _entryOf(kept, shape) == null) {
      await latest.copy(original.path);
    }
  } on FileSystemException {
    // An old copy that cannot be read is no reason to refuse the link.
  }
}

Future<void> _write(File settings, Map<String, Object?> json) async {
  await settings.parent.create(recursive: true);
  final side = File('${settings.path}.metube-new');
  await side.writeAsString(
    '${const JsonEncoder.withIndent('  ').convert(json)}\n',
    flush: true,
  );
  await side.rename(settings.path);
}

Map<String, Object?>? _decode(String text) {
  try {
    // Some editors save JSON with a byte order mark.
    final json = jsonDecode(text.replaceFirst('﻿', ''));
    return json is Map<String, Object?> ? json : null;
  } on FormatException {
    return null;
  }
}

bool _samePath(String a, String b) =>
    a.replaceAll('/', r'\').toLowerCase() ==
    b.replaceAll('/', r'\').toLowerCase();

Directory? _newestChild(Directory parent, String prefix) {
  try {
    if (!parent.existsSync()) return null;
    final dirs =
        parent
            .listSync()
            .whereType<Directory>()
            .where(
              (d) => d.uri.pathSegments
                  .where((s) => s.isNotEmpty)
                  .last
                  .toLowerCase()
                  .startsWith(prefix),
            )
            .toList()
          ..sort(
            (x, y) => y.statSync().modified.compareTo(x.statSync().modified),
          );
    return dirs.isEmpty ? null : dirs.first;
  } on FileSystemException {
    return null;
  }
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);
