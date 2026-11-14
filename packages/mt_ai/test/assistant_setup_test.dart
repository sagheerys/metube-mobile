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

  test('the setup text names the companion by its full path', () {
    final json = jsonDecode(setupText(exe)) as Map;
    expect(json['mcpServers'][linkServerName]['command'], exe);
  });
}
