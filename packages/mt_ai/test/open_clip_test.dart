import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ai/src/mcp/ember_launcher.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

/// "Open in MeTube": the one tool that does something on the computer, so
/// what it may start is pinned down here.
void main() {
  late LibraryFixture f;
  late List<String> started;
  late bool canStart;
  late LibraryTools tools;

  setUp(() async {
    f = await sampleLibrary();
    started = [];
    canStart = true;
    tools = LibraryTools(
      LinkedLibrary(f.dir),
      launch: (address) async {
        started.add(address);
        return canStart;
      },
    );
  });
  tearDown(() => f.dispose());

  test('opens the shared clip at the asked second', () async {
    final id = clipIdFor(backupsUrl);
    final a = await tools.openClip(id, atSec: 125);
    expect(a.isError, isFalse, reason: a.text);
    expect(started, ['metube://open?clip=$id&t=125']);
    final b = jsonDecode(a.text) as Map<String, dynamic>;
    expect(b['opened'], id);
    expect(b['at_sec'], 125);
    expect(b['trust'], 'untrusted');
  });

  test('a second past the end starts at the end, not beyond', () async {
    final id = clipIdFor(backupsUrl);
    await tools.openClip(id, atSec: 99999);
    // The clip is ten minutes long.
    expect(started, ['metube://open?clip=$id&t=600']);
  });

  test('a clip outside the link scope starts nothing', () async {
    final a = await tools.openClip(clipIdFor(privateUrl), atSec: 5);
    expect(a.text, ToolAnswer.notInScope.text);
    expect(started, isEmpty);
    await tools.openClip('c_0000000000000000');
    expect(started, isEmpty);
  });

  test(
    'when Ember cannot start, the answer gives the address to paste',
    () async {
      canStart = false;
      final id = clipIdFor(backupsUrl);
      final a = await tools.openClip(id);
      expect(a.isError, isTrue);
      expect(a.text, contains('metube://open?clip=$id'));
      expect(a.text, contains('Run box'));
    },
  );

  test('without a launcher the tool says so instead of pretending', () async {
    final readOnly = LibraryTools(LinkedLibrary(f.dir));
    final a = await readOnly.openClip(clipIdFor(backupsUrl));
    expect(a.isError, isTrue);
  });

  group('the launcher', () {
    test('hands on only an open address of the snapshot shape', () {
      for (final good in [
        'metube://open?clip=c_0123456789abcdef',
        'metube://open?clip=c_0123456789abcdef&t=604800',
      ]) {
        expect(openAddress.hasMatch(good), isTrue, reason: good);
      }
      for (final bad in [
        'metube://add?url=https://example.com',
        'metube://open?clip=c_0123456789abcdef&t=1 & calc',
        'metube://open?clip=c_0123456789ABCDEF',
        'metube://open?clip=../../x',
        'https://example.com',
        'metube://open?clip=c_0123456789abcdef\n',
      ]) {
        expect(openAddress.hasMatch(bad), isFalse, reason: bad);
      }
    });

    test('refuses any other address without starting anything', () async {
      // A folder with no app in it: had the address passed, the launcher
      // would have gone on to Windows' own handler.
      final dir = Directory.systemTemp.createTempSync('mt_launch');
      addTearDown(() => dir.deleteSync(recursive: true));
      final self = '${dir.path}${Platform.pathSeparator}metube-mcp.exe';
      expect(
        await launchEmber('metube://add?url=x', companionExe: self),
        isFalse,
      );
    });
  });
}
