import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/channels_data.dart';
import 'package:metube_desktop/data/lists_data.dart';
import 'package:metube_desktop/data/setup_data.dart';
import 'package:metube_desktop/data/update_data.dart';
import 'package:metube_desktop/shell/sidebar.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';

const _key = 'sk-test0000aaaa1111bbbb2222';

/// Replies the way DeepSeek gave them (captured 2026-11-20): its model
/// list, then a JSON answer; or a refused key.
final class _Replies implements AiTransport {
  _Replies({this.badKey = false, this.nobody = false});

  final bool badKey;

  /// A web page answers instead of a provider.
  final bool nobody;
  final sent = <AiHttpRequest>[];

  @override
  Future<AiHttpResponse> send(
    AiHttpRequest request, {
    AiCancel? cancel,
    void Function(String line)? onLine,
  }) async {
    sent.add(request);
    if (nobody) {
      return const AiHttpResponse(
        status: 200,
        contentType: 'text/html',
        body: '<html>router login</html>',
      );
    }
    if (badKey) {
      return const AiHttpResponse(
        status: 401,
        contentType: 'application/json',
        body:
            '{"error":{"message":"Authentication Fails, Your api key: '
            '**** is invalid","type":"authentication_error"}}',
      );
    }
    if (request.method == 'GET') {
      return AiHttpResponse(
        status: 200,
        contentType: 'application/json',
        body: jsonEncode({
          'object': 'list',
          'data': [
            {'id': 'deepseek-flash', 'context_window': 1048576},
            {'id': 'deepseek-v4-pro', 'context_window': 1048576},
          ],
        }),
      );
    }
    return const AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body:
          '{"id":"x","model":"deepseek-flash","choices":[{"message":'
          '{"content":"{\\"ok\\": true}"},"finish_reason":"stop"}],'
          '"usage":{"prompt_tokens":40,"completion_tokens":5}}',
    );
  }
}

void main() {
  late MemorySecretStore secrets;
  late _Replies replies;
  setUp(() {
    secrets = MemorySecretStore();
    replies = _Replies();
  });

  ShellHarness harness() => ShellHarness(
    library: const [],
    overrides: [
      installedVersionProvider.overrideWith((ref) async => '0.1.0'),
      channelsProvider.overrideWith((ref) async => const ChannelsState([])),
      playlistsProvider.overrideWith((ref) async => const []),
      secretStoreProvider.overrideWithValue(secrets),
      aiTransportProvider.overrideWithValue((_) => replies),
    ],
  );

  Future<void> saved(ShellHarness h, AiProviderSettings s, {bool key = true}) =>
      AiProviderStore(
        store: h.store,
        secrets: secrets,
        mutex: PrefsMutex(),
        prefix: 'ember_',
      ).save(s, key: key ? AiSecret(_key) : null);

  AiProviderSettings deepseek() => AiProviderSettings(
    templateId: 'deepseek',
    address: AiTemplates.deepSeek.address,
    addedAt: DateTime(2026, 11, 20),
    models: const {
      AiTask.summary: 'deepseek-flash',
      AiTask.tags: 'deepseek-flash',
      AiTask.translation: 'deepseek-flash',
    },
    check: AiCheck(at: DateTime(2026, 11, 20), passed: true, models: 2),
  );

  AiProviderSettings ollama() => AiProviderSettings(
    templateId: 'ollama',
    address: 'http://192.168.2.87:11434',
    addedAt: DateTime(2026, 11, 20),
    localOnly: true,
    models: const {AiTask.summary: 'gemma3:4b'},
    contextTokens: 4096,
  );

  Future<void> goProvider(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(EmberSidebar)))
        .go('/settings/provider');
  }

  Future<void> tapShown(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<MTLocalizations> open(WidgetTester tester, ShellHarness h) async {
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await goProvider(tester);
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
  }

  group('fits every window, text size and language', () {
    testWidgets('with no provider', (tester) async {
      await expectNoOverflow(tester, () => harness().app(), then: goProvider);
    });

    testWidgets('with a cloud provider and a program on the network', (
      tester,
    ) async {
      for (final s in [deepseek(), ollama()]) {
        final h = harness();
        await saved(h, s);
        await expectNoOverflow(tester, h.app, then: goProvider);
      }
    });
  });

  testWidgets('**the guard**: in Arabic the day the key was added is in the '
      'same numerals as the rest of the app', (tester) async {
    ShellHarness.useArabic(tester);
    final h = harness();
    await saved(h, deepseek());
    final l = await open(tester, h);
    final added = [
      for (final e in find.byType(RichText).evaluate())
        (e.widget as RichText).text.toPlainText(),
    ].where((t) => t.contains('أُضيف')).toList();
    expect(added, hasLength(1));
    expect(added.single, matches(RegExp(r'أُضيف \d')));
    expect(added.single, isNot(matches(RegExp('[٠-٩]'))));
    expect(l.localeName, 'ar');
  });

  testWidgets('the setup fits every window at each of its steps', (
    tester,
  ) async {
    Future<void> walk(WidgetTester tester) async {
      await goProvider(tester);
      await tester.pumpAndSettle();
      final l = MTLocalizations.of(tester.element(find.byType(EmberSidebar)));
      Future<void> step(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
        final error = tester.takeException();
        if (error != null) fail('overflow in the setup\n$error');
      }

      Finder inDialog(String text) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(text),
      );
      await step(find.text(l.aiProviderAdd));
      await step(inDialog('DeepSeek'));
      await step(inDialog(l.aiWizardNext));
      await tester.enterText(find.byType(TextField).last, _key);
      await tester.pumpAndSettle();
      await step(inDialog(l.aiWizardTestButton));
      await step(inDialog(l.aiWizardNext));
      await step(inDialog(l.aiWizardNext));
    }

    await expectNoOverflow(tester, () => harness().app(), then: walk);
  });

  testWidgets('no provider: says what one is for, and how to add one', (
    tester,
  ) async {
    final l = await open(tester, harness());
    expect(find.text(l.aiProviderNoneTitle), findsOneWidget);
    expect(find.text(l.aiProviderAdd), findsOneWidget);
    expect(find.text(l.aiProviderSubscriptionNote), findsOneWidget);
  });

  testWidgets('the setup: provider, key, test, models, disclosure, saved', (
    tester,
  ) async {
    // The key as it was copied from the provider's page.
    String? copied = _key;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          return copied == null ? null : {'text': copied};
        }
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
    final h = harness();
    final l = await open(tester, h);
    await tester.tap(find.text(l.aiProviderAdd));
    await tester.pumpAndSettle();
    // **The guard**: the recommended provider leads the list and says so.
    final first = tester.widget<RadioListTile<String>>(
      find.byType(RadioListTile<String>).first,
    );
    expect(first.value, 'deepseek');
    expect(find.textContaining(l.aiWizardRecommended), findsOneWidget);
    await tester.tap(find.text('DeepSeek'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.aiWizardNext));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ' Bearer $_key\n');
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.aiWizardTestButton));
    await tester.pumpAndSettle();
    expect(find.text(l.aiCheckStructured), findsOneWidget);
    await tester.tap(find.text(l.aiWizardNext));
    await tester.pumpAndSettle();
    // Three models are chosen here; questions are not one of them.
    expect(find.text(l.aiTaskSummary), findsWidgets);
    expect(find.text(l.aiTaskQuestions), findsNothing);
    await tester.tap(find.text(l.aiWizardNext));
    await tester.pumpAndSettle();
    expect(find.text(l.aiPolicyUnchecked), findsOneWidget);
    await tester.tap(find.text(l.aiWizardAgree));
    await tester.pumpAndSettle();
    final stored = await secrets.read(SecretKeys.aiProviderKey);
    expect(stored, 'api.deepseek.com\n$_key', reason: 'cleaned and bound');
    // **The guard**: once saved, the key no longer waits on the clipboard.
    expect(copied, isEmpty);
    expect(replies.sent.every((r) => r.uri.host == 'api.deepseek.com'), isTrue);
    // The page now shows the provider, and never the key.
    expect(find.textContaining('DeepSeek'), findsWidgets);
    expect(find.textContaining('aaaa1111'), findsNothing);
    expect(find.text(l.aiProviderTestNow), findsOneWidget);
    // The template's model for questions is kept all the same.
    final saved = ProviderScope.containerOf(
      tester.element(find.byType(EmberSidebar)),
    ).read(aiProviderStateProvider).valueOrNull?.settings;
    expect(saved?.models[AiTask.questions], 'deepseek-flash');
  });

  testWidgets('a failed line of the test says it failed, not that it passed', (
    tester,
  ) async {
    replies = _Replies(nobody: true);
    final l = await open(tester, harness());
    Finder inDialog(String text) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(text),
    );
    await tapShown(tester, find.text(l.aiProviderAdd));
    await tapShown(tester, inDialog('DeepSeek'));
    await tapShown(tester, inDialog(l.aiWizardNext));
    await tester.enterText(find.byType(TextField).last, _key);
    await tester.pumpAndSettle();
    await tapShown(tester, inDialog(l.aiWizardTestButton));
    final host = mtName('api.deepseek.com');
    expect(find.text(l.aiCheckReachFailed(host)), findsOneWidget);
    expect(find.text(l.aiCheckReach(host)), findsNothing);
    expect(find.text(l.aiFailNotAProvider), findsOneWidget);
  });

  testWidgets('a refused key stops the test with its reason', (tester) async {
    replies = _Replies(badKey: true);
    final h = harness();
    await saved(h, deepseek());
    final l = await open(tester, h);
    await tapShown(tester, find.text(l.aiProviderTestNow));
    expect(find.text(l.aiFailKeyRejected), findsOneWidget);
    expect(find.textContaining('****'), findsNothing);
  });

  testWidgets('deleting the key says it is not cancelled at the provider', (
    tester,
  ) async {
    final h = harness();
    await saved(h, deepseek());
    final l = await open(tester, h);
    await tapShown(tester, find.text(l.aiProviderDeleteKey));
    expect(find.textContaining(l.aiDeleteKeyNote), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, l.aiProviderDeleteKey));
    await tester.pumpAndSettle();
    expect(await secrets.read(SecretKeys.aiProviderKey), isNull);
    expect(find.text(l.aiProviderKeyMissing), findsOneWidget);
  });

  testWidgets('a program on the network: no key, its context, no cap', (
    tester,
  ) async {
    final h = harness();
    await saved(h, ollama(), key: false);
    final l = await open(tester, h);
    expect(find.text(l.aiProviderKeyNone), findsOneWidget);
    expect(find.text(l.aiProviderContextValue(4096)), findsOneWidget);
    expect(find.text(l.aiProviderCap), findsNothing);
    expect(find.text(l.aiProviderLocalOnlyOn), findsOneWidget);
  });
}
