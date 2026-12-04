import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/settings/setting_line.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart' show MTSwitch;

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
    expect(find.text('What you can do with the link'), findsOneWidget);
    expect(find.text('Ready prompts'), findsOneWidget);

    await copy(tester, "Analyse a clip's style");
    expect(
      copied,
      startsWith(
        'From my MeTube library, take the clips I selected in MeTube '
        'Ember (if none is selected, the clip [its name])',
      ),
    );
    expect(copied, endsWith('a clip in the same style.'));
    expect(find.text('Prompt copied'), findsOneWidget);

    await copy(tester, 'Make a video in the style of selected clips');
    expect(copied, contains('the clips I selected in MeTube Ember'));
    expect(copied, contains('tagged [the tag]'));
    expect(copied, contains('Remotion or HyperFrames'));
    expect(copied, contains('does not make the video'));

    await copy(tester, 'Summarize it and save the summary');
    expect(copied, contains('the clips I selected in MeTube Ember'));
    expect(copied, endsWith('then save it in MeTube.'));

    await copy(tester, 'Where was it said?');
    expect(copied, contains('where was [the phrase] said?'));
  });

  testWidgets('**the guard**: the card of uses says what the assistant cannot '
      'do, and its two new prompts work on the selected clips', (tester) async {
    await open(tester, save: false);
    expect(find.textContaining('does not hear the sound'), findsOneWidget);
    expect(find.textContaining('watch the whole video'), findsOneWidget);

    await copy(tester, 'Extract the steps');
    expect(copied, contains('the tutorial I selected in MeTube Ember'));
    expect(copied, contains('[its name]'));
    expect(copied, contains('checklist'));
    expect(copied, contains('written on screen'));

    await copy(tester, 'Study the series');
    expect(copied, contains('the clips I selected in MeTube Ember'));
    expect(copied, contains('flash cards'));
    expect(copied, contains('questions'));
  });

  testWidgets('the prompt that saves a summary is not offered while saving '
      'is not allowed', (tester) async {
    await open(tester, save: false);
    expect(find.text("Analyse a clip's style"), findsOneWidget);
    expect(find.text('Where was it said?'), findsOneWidget);
    expect(find.text('Extract the steps'), findsOneWidget);
    expect(find.text('Study the series'), findsOneWidget);
    expect(find.text('Summarize it and save the summary'), findsNothing);
  });

  testWidgets('the switch to point at clips is on by default, says what it '
      'does, and is kept when turned off', (tester) async {
    await open(tester, save: false);
    final title = find.text('Let the assistant point at clips');
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    expect(find.textContaining('It only points'), findsOneWidget);
    expect(find.textContaining('Private clips never reach it'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: title, matching: find.byType(SwitchLine)),
        matching: find.byType(MTSwitch),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('names clips in its answers only'),
      findsOneWidget,
    );
    final c = ProviderScope.containerOf(tester.element(title));
    expect(c.read(linkSettingsProvider).point, isFalse);
  });

  testWidgets('the page with its prompts fits every window, text size and '
      'language', (tester) async {
    await expectNoOverflow(tester, () => harness(save: true).app(), then: go);
  });
}
