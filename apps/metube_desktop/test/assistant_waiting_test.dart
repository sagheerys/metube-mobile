import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/link/link_assistants.dart';
import 'package:metube_desktop/data/link/link_settings.dart';
import 'package:metube_desktop/data/link/save_pending.dart';
import 'package:metube_desktop/data/link/save_requests_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/notices.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/notices/assistant_waiting.dart';
import 'package:metube_desktop/shell/ember_shell.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'support/shell_harness.dart';

const _kids = 'https://www.youtube.com/watch?v=kids1';
const _home = 'https://www.youtube.com/watch?v=home1';

final _kidsItem = LibraryItem(
  canonicalUrl: _kids,
  title: 'Kids',
  onServer: true,
  serverFilename: 'Kids.mp4',
);
final _homeItem = LibraryItem(
  canonicalUrl: _home,
  title: 'Home',
  onServer: true,
  serverFilename: 'Home.mp4',
);

/// A save request as the link page shows it, from Claude Desktop unless
/// [assistant] says otherwise.
PendingSave pendingSave(
  SaveKind kind,
  String name, {
  String? assistant = 'claude-ai',
}) => PendingSave(
  request: SaveRequest(
    id: SaveRequest.newId(DateTime.now().toUtc()),
    kind: kind,
    name: name,
    clips: [clipIdFor(_kids), clipIdFor(_home)],
    askedAt: DateTime.now().toUtc(),
    assistant: assistant,
  ),
  items: [_kidsItem, _homeItem],
);

/// The requests waiting, set by the test; declining takes one away as
/// the real list does.
class HeldSaves extends PendingSaves {
  HeldSaves([this.initial = const []]);

  final List<PendingSave> initial;

  @override
  List<PendingSave> build() => initial;

  void hold(List<PendingSave> saves) => state = saves;

  @override
  Future<void> decline(String id) async =>
      state = [...state.where((s) => s.id != id)];
}

class _Notices implements NoticePort {
  final shown = <EmberNotice>[];

  @override
  Future<void> show(EmberNotice notice) async => shown.add(notice);
}

/// What the link page needs to open in a test, and the requests held.
List<Override> waitingOverrides(
  HeldSaves held, {
  LinkSettings settings = const LinkSettings(on: true, whole: true, save: true),
}) => [
  installedVersionProvider.overrideWith((ref) async => '0.1.0'),
  channelsProvider.overrideWith((ref) async => const ChannelsState([])),
  initialLinkSettingsProvider.overrideWithValue(settings),
  assistantStatusProvider.overrideWith((ref) async => const []),
  companionPresentProvider.overrideWith((ref) async => true),
  companionExeProvider.overrideWithValue(File(r'C:\Ember\metube-mcp.exe')),
  linkLogProvider.overrideWith((ref) async => const []),
  playlistsProvider.overrideWith((ref) async => const []),
  pendingSavesProvider.overrideWith(() => held),
];

void main() {
  late _Notices notices;
  late bool inFront;
  late int broughtBack;
  setUp(() {
    notices = _Notices();
    inFront = true;
    broughtBack = 0;
  });

  final tag = pendingSave(SaveKind.tag, 'home lab');
  final list = pendingSave(SaveKind.playlist, 'Bread recipes');

  Future<HeldSaves> open(
    WidgetTester tester, {
    List<PendingSave> waiting = const [],
    LinkSettings settings = const LinkSettings(
      on: true,
      whole: true,
      save: true,
    ),
  }) async {
    ShellHarness.useWindow(tester, const Size(1440, 900));
    final held = HeldSaves(waiting);
    final h = ShellHarness(
      library: [_kidsItem, _homeItem],
      server: ServerConfig(baseUrl: 'http://nas:8081'),
      overrides: [
        ...waitingOverrides(held, settings: settings),
        noticePortProvider.overrideWithValue(notices),
        windowInFrontProvider.overrideWithValue(() async => inFront),
        bringWindowBackProvider.overrideWithValue(() async => broughtBack++),
      ],
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    return held;
  }

  Finder bar() => find.byType(AssistantWaitingBar);
  Finder dismiss() => find.byWidgetPredicate(
    (w) => w is MTIcon && w.semanticLabel == 'Dismiss',
  );
  String? path(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .routerDelegate
          .currentConfiguration
          .uri
          .path;

  testWidgets('**the guard**: a new request brings the bar, and it stays '
      'however long the user looks away', (tester) async {
    final held = await open(tester);
    expect(bar(), findsNothing);
    held.hold([tag]);
    await tester.pumpAndSettle();
    expect(
      find.text('A request from Claude Desktop awaits your approval'),
      findsOneWidget,
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(minutes: 5));
    }
    await tester.pumpAndSettle();
    expect(bar(), findsOneWidget);
  });

  testWidgets('several requests are counted', (tester) async {
    await open(tester, waiting: [tag, list]);
    expect(
      find.text('2 requests from Claude Desktop await your approval'),
      findsOneWidget,
    );
  });

  testWidgets('requests from more than one assistant name none', (
    tester,
  ) async {
    await open(
      tester,
      waiting: [tag, pendingSave(SaveKind.tag, 'later', assistant: null)],
    );
    expect(
      find.text('2 requests from your assistant await your approval'),
      findsOneWidget,
    );
  });

  testWidgets('**the guard**: the bar goes when the request is answered', (
    tester,
  ) async {
    final held = await open(tester, waiting: [tag]);
    expect(bar(), findsOneWidget);
    await held.decline(tag.id);
    await tester.pumpAndSettle();
    expect(bar(), findsNothing);
  });

  testWidgets('**the guard**: set aside, the bar goes, and only a new '
      'request brings it back', (tester) async {
    final held = await open(tester, waiting: [tag]);
    await tester.tap(dismiss());
    await tester.pumpAndSettle();
    expect(bar(), findsNothing);
    await tester.pump(const Duration(minutes: 5));
    expect(bar(), findsNothing);

    held.hold([tag, list]);
    await tester.pumpAndSettle();
    // Only the one it has not told of yet.
    expect(
      find.text('A request from Claude Desktop awaits your approval'),
      findsOneWidget,
    );
  });

  testWidgets('Open goes to the link page, where the request waits, and the '
      'bar does not come back', (tester) async {
    await open(tester, waiting: [tag]);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(path(tester), '/settings/assistant');
    expect(find.text('Requests waiting for your approval'), findsOneWidget);
    expect(bar(), findsNothing);
    GoRouter.of(tester.element(find.byType(EmberSidebar))).go('/library');
    await tester.pumpAndSettle();
    expect(bar(), findsNothing);
  });

  testWidgets('on the link page the bar is not shown, and having been '
      'there counts as opened', (tester) async {
    final held = await open(tester);
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go('/settings/assistant');
    await tester.pumpAndSettle();
    held.hold([tag]);
    await tester.pumpAndSettle();
    expect(bar(), findsNothing);
    GoRouter.of(tester.element(find.byType(EmberSidebar))).go('/library');
    await tester.pumpAndSettle();
    expect(bar(), findsNothing);
  });

  testWidgets('**the guard**: no bar while saving is off', (tester) async {
    await open(
      tester,
      waiting: [tag],
      settings: const LinkSettings(on: true, whole: true),
    );
    expect(bar(), findsNothing);
  });

  testWidgets('no bar while the link is off', (tester) async {
    await open(
      tester,
      waiting: [tag],
      settings: const LinkSettings(whole: true, save: true),
    );
    expect(bar(), findsNothing);
  });

  group('the Windows notification', () {
    testWidgets('**the guard**: a new request, with the window away, '
        'asks for approval and opens the link page', (tester) async {
      inFront = false;
      final held = await open(tester);
      held.hold([tag]);
      await tester.pumpAndSettle();
      final notice = notices.shown.single;
      expect(notice.title, 'Claude Desktop asks you to approve');
      expect(notice.body, 'Tag “\u2068home lab\u2069”');

      // The same request again is not news.
      held.hold([tag]);
      await tester.pumpAndSettle();
      expect(notices.shown, hasLength(1));

      notice.onClick!();
      await tester.pumpAndSettle();
      expect(broughtBack, 1);
      expect(path(tester), '/settings/assistant');
      expect(find.byType(EmberShell), findsOneWidget);
    });

    testWidgets('several at once are counted', (tester) async {
      inFront = false;
      final held = await open(tester);
      held.hold([tag, list]);
      await tester.pumpAndSettle();
      expect(notices.shown.single.body, '2 requests wait on the link page');
    });

    testWidgets('nothing while the window is in front: the bar says it', (
      tester,
    ) async {
      final held = await open(tester);
      held.hold([tag]);
      await tester.pumpAndSettle();
      expect(notices.shown, isEmpty);
      expect(bar(), findsOneWidget);
    });

    testWidgets('**the guard**: nothing while saving is off', (tester) async {
      inFront = false;
      final held = await open(
        tester,
        settings: const LinkSettings(on: true, whole: true),
      );
      held.hold([tag]);
      await tester.pumpAndSettle();
      expect(notices.shown, isEmpty);
    });
  });
}
