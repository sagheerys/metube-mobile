part of 'assistant_setup.dart';

/// How an assistant's settings file lists its MCP servers.
enum SettingsShape {
  /// `{"mcpServers": {"<name>": {"command", "args"}}}`: Claude Desktop,
  /// and LM Studio before its Bionic app.
  serverMap,

  /// `{"servers": [{"id", "name", "enabled", "connection": {"type",
  /// "command", "args", "env"}}]}`: LM Studio's Bionic app.
  serverList,
}

/// The connection a [SettingsShape.serverList] entry starts the companion
/// with.
Map<String, Object?> _listConnection(String exe) => {
  'type': 'stdio',
  'command': exe,
  'args': <String>[],
  'env': <String, String>{},
};

/// The settings that would start the companion at [exe], written in [shape].
Map<String, Object?> _setupJson(String exe, SettingsShape shape) =>
    switch (shape) {
      SettingsShape.serverMap => {
        'mcpServers': {linkServerName: serverEntry(exe)},
      },
      SettingsShape.serverList => {
        'servers': [
          {
            'name': linkServerName,
            'enabled': true,
            'connection': _listConnection(exe),
          },
        ],
      },
    };

/// Our entry in [json], however it is written; null when there is none.
Object? _entryOf(Map<String, Object?> json, SettingsShape shape) =>
    switch (shape) {
      SettingsShape.serverMap => switch (json['mcpServers']) {
        final Map servers => servers[linkServerName],
        _ => null,
      },
      SettingsShape.serverList => switch (json['servers']) {
        final List servers =>
          servers.whereType<Map>().where(_isOurs).firstOrNull,
        _ => null,
      },
    };

/// The command our [entry] starts, if it can be read.
Object? _commandOf(Object entry, SettingsShape shape) => switch (shape) {
  SettingsShape.serverMap => entry is Map ? entry['command'] : null,
  SettingsShape.serverList => switch (entry) {
    {'connection': final Map c} => c['command'],
    _ => null,
  },
};

bool _isOurs(Map entry) => entry['name'] == linkServerName;

/// Adds our entry to [json] or points the existing one at [exe].
///
/// In a [SettingsShape.serverList] file an entry already named for the
/// companion keeps its id, so relinking does not leave the assistant a
/// second server; a new one gets a random id like the ones it writes.
void _putOurs(Map<String, Object?> json, String exe, SettingsShape shape) {
  switch (shape) {
    case SettingsShape.serverMap:
      final servers = json['mcpServers'];
      json['mcpServers'] = {
        if (servers is Map) ...servers.cast<String, Object?>(),
        linkServerName: serverEntry(exe),
      };
    case SettingsShape.serverList:
      final servers = [
        ...switch (json['servers']) {
          final List list => list,
          _ => const [],
        },
      ];
      final at = servers.indexWhere((s) => s is Map && _isOurs(s));
      final old = at < 0 ? null : servers[at] as Map;
      final entry = <String, Object?>{
        ...?old?.cast<String, Object?>(),
        'id': old?['id'] ?? _newId(),
        'name': linkServerName,
        'enabled': true,
        'connection': _listConnection(exe),
      };
      if (at < 0) {
        servers.add(entry);
      } else {
        servers[at] = entry;
      }
      json['servers'] = servers;
  }
}

/// Removes our entry from [json], which has one.
void _removeOurs(Map<String, Object?> json, SettingsShape shape) {
  switch (shape) {
    case SettingsShape.serverMap:
      json['mcpServers'] = {...(json['mcpServers']! as Map).cast()}
        ..remove(linkServerName);
    case SettingsShape.serverList:
      json['servers'] = [
        for (final s in json['servers']! as List)
          if (s is! Map || !_isOurs(s)) s,
      ];
  }
}

/// A random version 4 UUID, the form Bionic gives its own entries.
String _newId() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
