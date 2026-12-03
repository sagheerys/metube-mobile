import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;
  const exe = r'C:\Program Files\MeTube Ember\metube-mcp.exe';

  setUp(() => root = Directory.systemTemp.createTempSync('mt_ai_setup_'));
  tearDown(() => root.deleteSync(recursive: true));

  String p(List<String> parts) =>
      [root.path, ...parts].join(Platform.pathSeparator);

  group('placeOf', () {
    test('Claude Desktop from the Store uses its Claude-Data folder', () {
      Directory(p(['local', 'Claude-Data', 'claude_pzs8']))
          .createSync(recursive: true);
      final place = placeOf(LinkedAssistant.claudeDesktop, {
        'LOCALAPPDATA': p(['local']),
        'APPDATA': p(['roaming']),
      })!;
      expect(place.installed, isTrue);
      expect(
        place.settings.path,
        p([
          'local',
          'Claude-Data',
          'claude_pzs8',
          'claude_desktop_config.json',
        ]),
      );
    });

    test('the classic Claude Desktop uses %APPDATA%\\Claude', () {
      Directory(p(['roaming', 'Claude'])).createSync(recursive: true);
      final place = placeOf(LinkedAssistant.claudeDesktop, {
        'LOCALAPPDATA': p(['local']),
        'APPDATA': p(['roaming']),
      })!;
      expect(place.installed, isTrue);
      expect(
        place.settings.path,
        p(['roaming', 'Claude', 'claude_desktop_config.json']),
      );
    });

    test('LM Studio\'s Bionic app is linked through its own list', () {
      Directory(p(['home', '.lmstudio', 'apps', 'bionic']))
          .createSync(recursive: true);
      final place = placeOf(LinkedAssistant.lmStudio, {
        'USERPROFILE': p(['home']),
      })!;
      expect(place.installed, isTrue);
      expect(place.shape, SettingsShape.serverList);
      expect(
        place.settings.path,
        p(['home', '.lmstudio', 'apps', 'bionic', '.internal', 'ng-mcp.json']),
      );
    });

    test('not installed, and no environment at all', () {
      final place = placeOf(LinkedAssistant.lmStudio, {
        'USERPROFILE': p(['home']),
      })!;
      expect(place.installed, isFalse);
      expect(place.settings.path, p(['home', '.lmstudio', 'mcp.json']));
      expect(placeOf(LinkedAssistant.lmStudio, {}), isNull);
      expect(placeOf(LinkedAssistant.claudeDesktop, {}), isNull);
    });
  });

  group('link and unlink', () {
    late File settings;
    setUp(() => settings = File(p(['claude_desktop_config.json'])));

    test('adds the companion and keeps everything else', () async {
      settings.writeAsStringSync(
        jsonEncode({
          'preferences': {'a': 1},
          'mcpServers': {
            'other': {'command': 'x.exe'},
          },
        }),
      );
      expect(await linkStateOf(settings, exe), LinkState.notLinked);
      await linkAssistant(settings, exe);
      final json = jsonDecode(settings.readAsStringSync()) as Map;
      expect(json['preferences'], {'a': 1});
      expect(json['mcpServers']['other'], {'command': 'x.exe'});
      expect(json['mcpServers'][linkServerName]['command'], exe);
      expect(await linkStateOf(settings, exe), LinkState.linked);
      expect(File('${settings.path}.metube-backup').existsSync(), isTrue);
    });

    test('creates the file when the assistant has none yet', () async {
      await linkAssistant(settings, exe);
      expect(await linkStateOf(settings, exe), LinkState.linked);
    });

    test('a moved companion is seen and relinked', () async {
      await linkAssistant(settings, r'D:\old\metube-mcp.exe');
      expect(await linkStateOf(settings, exe), LinkState.otherPath);
      await linkAssistant(settings, exe);
      expect(await linkStateOf(settings, exe), LinkState.linked);
      // Paths compare without regard to case or slash direction.
      expect(
        await linkStateOf(settings, exe.toUpperCase().replaceAll(r'\', '/')),
        LinkState.linked,
      );
    });

    test('unlink removes only the companion', () async {
      settings.writeAsStringSync(
        jsonEncode({
          'mcpServers': {
            'other': {'command': 'x.exe'},
          },
        }),
      );
      await linkAssistant(settings, exe);
      await unlinkAssistant(settings);
      final json = jsonDecode(settings.readAsStringSync()) as Map;
      expect(json['mcpServers'], {
        'other': {'command': 'x.exe'},
      });
      expect(await linkStateOf(settings, exe), LinkState.notLinked);
      await unlinkAssistant(File(p(['missing.json'])));
    });

    test('a broken file is never rewritten', () async {
      settings.writeAsStringSync('{ "preferences": ');
      expect(await linkStateOf(settings, exe), LinkState.unreadable);
      await expectLater(
        linkAssistant(settings, exe),
        throwsA(isA<SetupRefused>()),
      );
      expect(settings.readAsStringSync(), '{ "preferences": ');
    });

    test('a byte order mark does not make the file unreadable', () async {
      settings.writeAsStringSync('\uFEFF{"mcpServers":{}}');
      expect(await linkStateOf(settings, exe), LinkState.notLinked);
      await linkAssistant(settings, exe);
      expect(await linkStateOf(settings, exe), LinkState.linked);
    });
  });

  group('the copies kept beside the settings file', () {
    late File settings;
    setUp(() => settings = File(p(['claude_desktop_config.json'])));

    final users = jsonEncode({
      'mcpServers': {
        'other': {
          'command': 'x.exe',
          'env': {'TOKEN': 'secret'},
        },
      },
    });
    String read(File f) => f.readAsStringSync();
    const moved = r'D:\moved\metube-mcp.exe';

    test('**the guard**: the first link keeps both the original and the '
        'latest copy, each the file as the user had it', () async {
      settings.writeAsStringSync(users);
      await linkAssistant(settings, exe);
      expect(read(originalCopyOf(settings)), users);
      expect(read(latestCopyOf(settings)), users);
    });

    test(
      '**the guard**: a second change replaces only the latest copy',
      () async {
        settings.writeAsStringSync(users);
        await linkAssistant(settings, exe);
        final linked = read(settings);
        await linkAssistant(settings, moved);
        expect(read(originalCopyOf(settings)), users);
        expect(read(latestCopyOf(settings)), linked);
      },
    );

    test(
      '**the guard**: the original outlives an unlink and a relink',
      () async {
        settings.writeAsStringSync(users);
        await linkAssistant(settings, exe);
        await unlinkAssistant(settings);
        final unlinked = read(settings);
        await linkAssistant(settings, exe);
        expect(read(originalCopyOf(settings)), users);
        expect(read(latestCopyOf(settings)), unlinked);
      },
    );

    test(
      '**the guard**: no copy at all of a file that did not exist',
      () async {
        await linkAssistant(settings, exe);
        expect(originalCopyOf(settings).existsSync(), isFalse);
        expect(latestCopyOf(settings).existsSync(), isFalse);
        // Nor any other file beside it.
        expect(root.listSync().map((e) => e.uri.pathSegments.last), [
          'claude_desktop_config.json',
        ]);
      },
    );

    test('**the guard**: two copies at most, however many changes', () async {
      settings.writeAsStringSync(users);
      for (var i = 0; i < 4; i++) {
        await linkAssistant(settings, i.isEven ? exe : moved);
        await unlinkAssistant(settings);
      }
      expect(root.listSync().map((e) => e.uri.pathSegments.last).toSet(), {
        'claude_desktop_config.json',
        'claude_desktop_config.json.metube-original',
        'claude_desktop_config.json.metube-backup',
      });
    });

    test('**the guard**: linked by a version that kept one copy, the '
        'earlier copy becomes the original, not the linked file', () async {
      final linked = jsonEncode({
        'mcpServers': {
          'other': {'command': 'x.exe'},
          linkServerName: {'command': exe, 'args': <Object?>[]},
        },
      });
      settings.writeAsStringSync(linked);
      latestCopyOf(settings).writeAsStringSync(users);
      await unlinkAssistant(settings);
      expect(read(originalCopyOf(settings)), users);
      expect(read(latestCopyOf(settings)), linked);
    });

    test('a file the link created gets no original on its next change, '
        'since nothing in it was the user\'s', () async {
      await linkAssistant(settings, exe);
      await linkAssistant(settings, moved);
      expect(originalCopyOf(settings).existsSync(), isFalse);
      expect(latestCopyOf(settings).existsSync(), isTrue);
    });
  });

  group('Bionic\'s server list', () {
    const list = SettingsShape.serverList;
    late File settings;
    // The file as Bionic 1.2 wrote it for a server added by hand, with
    // another server beside it.
    final written = {
      'servers': [
        {
          'id': '9b1c2d3e-0000-4000-8000-000000000001',
          'name': 'other',
          'enabled': false,
          'connection': {'type': 'http', 'url': 'https://example.org/mcp'},
        },
      ],
    };
    setUp(() => settings = File(p(['.internal', 'ng-mcp.json'])));

    test('adds the companion in Bionic\'s shape and keeps the rest', () async {
      settings
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(written));
      expect(
        await linkStateOf(settings, exe, shape: list),
        LinkState.notLinked,
      );
      await linkAssistant(settings, exe, shape: list);
      final servers =
          (jsonDecode(settings.readAsStringSync()) as Map)['servers'] as List;
      expect(servers, hasLength(2));
      expect(servers.first, written['servers']!.first);
      final ours = servers.last as Map;
      expect(ours['name'], linkServerName);
      expect(ours['enabled'], isTrue);
      expect(
        ours['id'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(ours['connection'], {
        'type': 'stdio',
        'command': exe,
        'args': <String>[],
        'env': <String, String>{},
      });
      expect(await linkStateOf(settings, exe, shape: list), LinkState.linked);
      // The map shape does not see an entry written in the list shape.
      expect(await linkStateOf(settings, exe), LinkState.notLinked);
    });

    test('relinking keeps one entry and its id', () async {
      settings
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'servers': [
              {
                'id': '810f5d59-73b8-4d35-ae34-13a5f8517654',
                'name': linkServerName,
                'enabled': false,
                'connection': {
                  'type': 'stdio',
                  'command': r'D:\old\metube-mcp.exe',
                  'args': [],
                  'env': {},
                },
              },
            ],
          }),
        );
      expect(
        await linkStateOf(settings, exe, shape: list),
        LinkState.otherPath,
      );
      await linkAssistant(settings, exe, shape: list);
      final servers =
          (jsonDecode(settings.readAsStringSync()) as Map)['servers'] as List;
      expect(servers, hasLength(1));
      expect(
        (servers.single as Map)['id'],
        '810f5d59-73b8-4d35-ae34-13a5f8517654',
      );
      expect((servers.single as Map)['enabled'], isTrue);
      expect(await linkStateOf(settings, exe, shape: list), LinkState.linked);
    });

    test('creates the file and its folder when there is none', () async {
      await linkAssistant(settings, exe, shape: list);
      expect(await linkStateOf(settings, exe, shape: list), LinkState.linked);
    });

    test('unlink removes only the companion', () async {
      settings
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(written));
      await linkAssistant(settings, exe, shape: list);
      await unlinkAssistant(settings, shape: list);
      expect(jsonDecode(settings.readAsStringSync()), written);
    });

    test('the dialog shows the entry in Bionic\'s shape', () {
      final json = jsonDecode(setupText(exe, shape: list)) as Map;
      final entry = (json['servers'] as List).single as Map;
      expect(entry['name'], linkServerName);
      expect((entry['connection'] as Map)['command'], exe);
    });
  });

  test('the setup text names the companion by its full path', () {
    final json = jsonDecode(setupText(exe)) as Map;
    expect(json['mcpServers'][linkServerName]['command'], exe);
  });
}
