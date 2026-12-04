import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/features/settings/privacy/ai_off_line.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

const _talk = 'https://www.youtube.com/watch?v=talk0000000';
const _song = 'https://www.youtube.com/watch?v=song0000000';

final _library = [
  LibraryItem(
    canonicalUrl: _talk,
    title: 'Home Lab Hour, episode 12',
    onServer: true,
    serverFilename: 'Talks/episode12.mp4',
    tags: const ['Work'],
    timestamp: DateTime(2026, 11, 1),
  ),
  LibraryItem(
    canonicalUrl: _song,
    title: 'Counting songs',
    onServer: true,
    serverFilename: 'Kids/songs.mp4',
    timestamp: DateTime(2026, 11, 2),
  ),
];

final _sent = <AiSent>[
  (
    at: DateTime.now(),
    host: 'api.deepseek.com',
    task: 'summary',
    model: 'deepseek-flash',
    clip: _talk,
    input: 9000,
    output: 140,
    outcome: 'ok',
  ),
  (
    at: DateTime.now().subtract(const Duration(days: 1)),
    host: '192.168.2.87',
    task: 'translation',
    model: 'gemma3:4b',
    clip: _song,
    input: 4000,
    output: 870,
    outcome: 'malformed',
  ),
];

/// Does not erase; counts that it was asked to.
var _erased = 0;

final class _Eraser extends AiEraser {
  _Eraser(super.ref);

  @override
  Future<AiMadeCount> eraseAll() async {
    _erased++;
    return const AiMadeCount();
  }
}

/// Answers nothing: a request reaching it is the failure.
final class _Nobody implements AiTransport {
  final sent = <AiHttpRequest>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    return const AiHttpResponse(status: 500, body: '');
  }
}

void main() {
  late _Nobody transport;
  late MemorySecretStore secrets;
  setUp(() {
    _erased = 0;
    transport = _Nobody();
    secrets = MemorySecretStore();
  });

  ShellHarness harness({
    AiMadeCount made = const AiMadeCount(summaries: 2, transcriptions: 1),
    List<AiSent>? sent,
  }) => ShellHarness(
    library: _library,
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      playlistsProvider.overrideWith((ref) async => const []),
      secretStoreProvider.overrideWithValue(secrets),
      aiTransportProvider.overrideWithValue((_) => transport),
      aiMadeProvider.overrideWith((ref) async => made),
      aiSentProvider.overrideWith((ref) async => sent ?? _sent),
      aiEraserProvider.overrideWith(_Eraser.new),
    ],
  );

  void go(WidgetTester tester, String pane) =>
      GoRouter.of(tester.element(find.byType(EmberSidebar)))
          .go('/settings/$pane');

  Future<MTLocalizations> open(
    WidgetTester tester,
    ShellHarness h, {
    String pane = 'privacy',
  }) async {
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    go(tester, pane);
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
  }

  Future<void> tapShown(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  group('fits every window, text size and language', () {
    testWidgets('the page, with a private list and a sent log', (tester) async {
      final h = harness();
      await h.store.setString(
        PrivateList.prefsKey,
        PrivateList.encode({
          'folder:Talks': Stamped(true, 1),
          'tag:Work': Stamped(true, 1),
        }),
      );
      await expectNoOverflow(
        tester,
        h.app,
        then: (t) async => go(t, 'privacy'),
      );
    });

    testWidgets('the full log, the picker and the erase dialog', (
      tester,
    ) async {
      Future<void> walk(WidgetTester tester) async {
        go(tester, 'privacy');
        await tester.pumpAndSettle();
        final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
        for (final (open, close) in [
          (l.aiPrivateAdd, l.cancel),
          (l.aiEraseButton, l.cancel),
        ]) {
          await tapShown(tester, find.text(open));
          final error = tester.takeException();
          if (error != null) fail('overflow\n$error');
          await tester.tap(find.text(close));
          await tester.pumpAndSettle();
        }
        await tapShown(tester, find.text(l.aiSentAll));
        final error = tester.takeException();
        if (error != null) fail('overflow in the full log\n$error');
      }

      await expectNoOverflow(tester, () => harness().app(), then: walk);
    });
  });

  testWidgets('**the guard**: a folder set aside is saved where sync reads '
      'it, and shown with the clips it covers', (tester) async {
    final h = harness();
    final l = await open(tester, h);
    expect(find.text(l.aiPrivateNone), findsOneWidget);
    await tapShown(tester, find.text(l.aiPrivateAdd));
    await tester.tap(find.text('Talks'));
    await tester.pumpAndSettle();
    expect(find.text(l.aiPrivatePickSum(1)), findsOneWidget);
    await tester.tap(find.text(l.aiSave));
    await tester.pumpAndSettle();

    final saved = PrivateList.of(
      PrivateList.decode(await h.store.getString(PrivateList.prefsKey)),
    );
    expect(saved.folders, {'Talks'});
    expect(
      find.text('${l.aiPrivateCount(1)} ${l.aiPrivateSyncs}'),
      findsOneWidget,
    );

    // Taken out again from its chip: saved as a removal that sync carries
    // to other devices, not as a blank entry.
    await tapShown(
      tester,
      find.descendant(
        of: find.ancestor(of: find.text('Talks'), matching: find.byType(Row)),
        matching: find.byType(IconButton),
      ),
    );
    final entries = PrivateList.decode(
      await h.store.getString(PrivateList.prefsKey),
    );
    expect(entries['folder:Talks']!.removed, isTrue);
    expect(find.text(l.aiPrivateNone), findsOneWidget);
  });

  testWidgets('the sent log: newest first, clip by its title, a failure '
      'after sending said as such; the full log adds where it went', (
    tester,
  ) async {
    final l = await open(tester, harness());
    expect(find.text('Home Lab Hour, episode 12'), findsOneWidget);
    expect(find.text(l.aiSentDone), findsOneWidget);
    expect(find.text(l.aiSentFailed), findsOneWidget);
    // Grouped, and kept left to right inside an Arabic line.
    expect(find.textContaining('9,140'), findsOneWidget);
    expect(find.text('api.deepseek.com'), findsNothing);

    await tapShown(tester, find.text(l.aiSentAll));
    expect(find.text(l.aiSentLead), findsOneWidget);
    expect(find.text('api.deepseek.com'), findsOneWidget);
    expect(find.text('192.168.2.87'), findsOneWidget);
    // **The guard**: the way back points back in Arabic too (right).
    final backLink = tester.widget<MTLinkButton>(
      find.widgetWithText(MTLinkButton, l.aiPrivacyTitle),
    );
    expect(backLink.matchTextDirection, isTrue);
    await tapShown(tester, find.text(l.aiPrivacyTitle).last);
    expect(find.text(l.aiPrivateTitle), findsOneWidget);
  });

  testWidgets('erase: the numbers before the yes, then everything goes', (
    tester,
  ) async {
    final l = await open(tester, harness());
    final line = '${l.aiMadeSummaries(2)} · ${l.aiMadeTranscriptions(1)}';
    expect(find.text(line), findsOneWidget);
    await tapShown(tester, find.text(l.aiEraseButton));
    expect(find.text('• ${l.aiMadeSummaries(2)}'), findsOneWidget);
    expect(find.text(l.aiEraseStays), findsOneWidget);
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    expect(_erased, 0, reason: 'cancel erases nothing');

    await tapShown(tester, find.text(l.aiEraseButton));
    await tester.tap(find.text(l.aiEraseGo));
    await tester.pumpAndSettle();
    expect(_erased, 1);
    expect(find.text(l.aiErased), findsOneWidget);
  });

  testWidgets('nothing made: nothing to erase, no button', (tester) async {
    final l = await open(tester, harness(made: const AiMadeCount()));
    expect(find.text(l.aiMadeNothing), findsOneWidget);
    expect(find.text(l.aiEraseButton), findsNothing);
  });

  testWidgets('**the guard**: "stop all AI" from the head of the group: '
      'saved, said on the pages, and the provider sends nothing', (
    tester,
  ) async {
    final h = harness();
    await AiProviderStore(
      store: h.store,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
        models: const {AiTask.summary: 'deepseek-flash'},
      ),
      key: AiSecret('sk-test0000aaaa1111bbbb2222'),
    );
    final l = await open(tester, h);
    expect(find.text(l.aiAllStoppedBody), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(AiGroupSwitch),
        matching: find.byType(MTSwitch),
      ),
    );
    await tester.pumpAndSettle();
    expect(await h.store.getBool('ember_ai_off'), isTrue);
    // Said beside the switch in the list, and on the page with a switch of
    // its own to turn AI back on where the user is.
    expect(find.text(l.aiAllStopped), findsNWidgets(2));
    expect(find.text(l.aiAllStoppedBody), findsOneWidget);

    go(tester, 'provider');
    await tester.pumpAndSettle();
    expect(find.text(l.aiAllStoppedBody), findsOneWidget);
    await tapShown(tester, find.text(l.aiProviderTestNow));
    expect(find.text(l.aiFailAiOff), findsOneWidget);
    expect(transport.sent, isEmpty);
  });

  testWidgets('the daily cap: shown for a provider on the internet, 50 '
      'until changed', (tester) async {
    final h = harness();
    await AiProviderStore(
      store: h.store,
      secrets: secrets,
      mutex: PrefsMutex(),
      prefix: 'ember_',
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
      ),
      key: AiSecret('sk-test0000aaaa1111bbbb2222'),
    );
    final l = await open(tester, h, pane: 'provider');
    expect(find.text(l.aiAutoPerDayValue(50)), findsOneWidget);
  });

  testWidgets('the list beside says what is set aside', (tester) async {
    final h = harness();
    await h.store.setString(
      PrivateList.prefsKey,
      PrivateList.encode({
        'folder:Talks': Stamped(true, 1),
        'folder:Kids': Stamped(true, 1),
        'tag:Work': Stamped(true, 1),
      }),
    );
    final l = await open(tester, h, pane: 'about');
    expect(
      find.text(l.aiPrivacyBoth(l.aiPrivacyFolders(2), l.aiPrivacyTags(1))),
      findsOneWidget,
    );
  });
}
