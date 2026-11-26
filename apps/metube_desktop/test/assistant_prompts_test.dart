import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

void main() {
  late String? copied;
  setUp(() => copied = null);

  ShellHarness harness({required bool save}) => ShellHarness(
    server: ServerConfig(baseUrl: 'http://nas:8081'),
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      initialLinkSettingsProvider.overrideWithValue(
        LinkSettings(on: true, whole: true, save: save),
      ),
      assistantStatusProvider.overrideWith((ref) async => const []),
      companionPresentProvider.overrideWith((ref) async => true),
      companionExeProvider.overrideWithValue(File(r'C:\Ember\metube-mcp.exe')),
      linkLogProvider.overrideWith((ref) async => const []),
      playlistsProvider.overrideWith((ref) async => const []),
    ],
  );

  Future<void> go(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go('/settings/assistant');
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {required bool save}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    ShellHarness.useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(harness(save: save).app());
    await tester.pumpAndSettle();
    await go(tester);
  }

  Future<void> copy(WidgetTester tester, String title) async {
    final row = find.ancestor(
      of: find.text(title),
      matching: find.byType(DecoratedBox),
    );
    final button = find.descendant(of: row.first, matching: find.text('Copy'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('**the guard**: each ready prompt copies its whole text, with '
      'the blanks left for the user', (tester) async {
    await open(tester, save: true);
    expect(find.text('Ready prompts'), findsOneWidget);

    await copy(tester, "Analyse a clip's style");
    expect(copied, startsWith('From my MeTube library, open the clip [its'));
    expect(copied, endsWith('a clip in the same style.'));
    expect(find.text('Prompt copied'), findsOneWidget);

    await copy(tester, 'Make a video in the style of tagged clips');
    expect(copied, contains('tagged [the tag]'));
    expect(copied, contains('Remotion or HyperFrames'));
    expect(copied, contains('does not make the video'));

    await copy(tester, 'Summarize it and save the summary');
    expect(copied, endsWith('then save it in MeTube.'));

    await copy(tester, 'Where was it said?');
    expect(copied, contains('where was [the phrase] said?'));
  });

  testWidgets('the prompt that saves a summary is not offered while saving '
      'is not allowed', (tester) async {
    await open(tester, save: false);
    expect(find.text("Analyse a clip's style"), findsOneWidget);
    expect(find.text('Where was it said?'), findsOneWidget);
    expect(find.text('Summarize it and save the summary'), findsNothing);
  });

  testWidgets('the page with its prompts fits every window, text size and '
      'language', (tester) async {
    await expectNoOverflow(tester, () => harness(save: true).app(), then: go);
  });
}
