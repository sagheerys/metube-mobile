import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/provider_parts.dart';
import 'package:metube_super/features/ai/provider_screen.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _key = 'sk-test0000aaaa1111bbbb2222';

/// Replies as DeepSeek gave them on 2026-11-20: its model list, then a JSON
/// answer; or a web page instead of a provider.
final class _Replies implements AiTransport {
  _Replies({this.nobody = false});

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
        body: '<html>router</html>',
      );
    }
    if (request.method == 'GET') {
      return AiHttpResponse(
        status: 200,
        contentType: 'application/json',
        body: jsonEncode({
          'data': [
            {'id': 'deepseek-flash'},
            {'id': 'deepseek-v4-pro'},
          ],
        }),
      );
    }
    return const AiHttpResponse(
      status: 200,
      contentType: 'application/json',
      body:
          '{"model":"deepseek-flash","choices":[{"message":{"content":'
          '"{\\"ok\\": true}"},"finish_reason":"stop"}],'
          '"usage":{"prompt_tokens":40,"completion_tokens":5}}',
    );
  }
}

void main() {
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late _Replies replies;

  setUp(() {
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    replies = _Replies();
  });

  Future<void> saved(AiProviderSettings s, {bool key = true}) =>
      AiProviderStore(
        store: prefs,
        secrets: secrets,
        mutex: PrefsMutex(),
      ).save(s, key: key ? AiSecret(_key) : null);

  Widget host({Locale locale = const Locale('en'), AiMonth? month}) =>
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          secretStoreProvider.overrideWithValue(secrets),
          aiTransportProvider.overrideWithValue((_) => replies),
          if (month != null) aiUsageProvider.overrideWith((ref) => month),
        ],
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: const ProviderScreen(),
        ),
      );

  final deepseek = AiProviderSettings(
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

  final ollama = AiProviderSettings(
    templateId: 'ollama',
    address: 'http://192.168.2.87:11434',
    addedAt: DateTime(2026, 11, 20),
    localOnly: true,
    models: const {AiTask.summary: 'gemma3:4b'},
    contextTokens: 4096,
  );

  Future<void> tapShown(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<MTLocalizations> open(WidgetTester tester, {AiMonth? month}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(month: month));
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.byType(ProviderScreen)));
  }

  group('fits every phone, tablet and text size', () {
    testWidgets('with no provider', (tester) async {
      await expectNoOverflow(tester, host);
      await expectNoOverflow(tester, () => host(locale: const Locale('ar')));
    });

    testWidgets('with a cloud provider and a program on the network', (
      tester,
    ) async {
      await saved(deepseek);
      await expectNoOverflow(tester, host);
      await saved(ollama, key: false);
      await expectNoOverflow(tester, () => host(locale: const Locale('ar')));
    });
  });

  testWidgets('the setup fits each step on a small phone and a tablet held '
      'sideways, at double text, in both languages', (tester) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final size in const [Size(320, 534), Size(948, 544)]) {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: host(locale: locale),
          ),
        );
        await tester.pumpAndSettle();
        final l = MTLocalizations.of(
          tester.element(find.byType(ProviderScreen)),
        );
        Future<void> step(Finder f) async {
          await tapShown(tester, f);
          final error = tester.takeException();
          if (error != null) fail('overflow at $size, $locale\n$error');
        }

        await step(find.text(l.aiProviderAdd));
        await step(find.text('DeepSeek'));
        await step(find.text(l.aiWizardNext));
        await tester.enterText(find.byType(TextField).last, _key);
        await tester.pumpAndSettle();
        await step(find.text(l.aiWizardTestButton));
        await step(find.text(l.aiWizardNext));
        await step(find.text(l.aiWizardNext));
      }
    }
  });

  testWidgets('no provider: the setup, and that the key does not travel', (
    tester,
  ) async {
    final l = await open(tester);
    expect(find.text(l.aiProviderNoneTitlePhone), findsOneWidget);
    expect(find.text(l.aiProviderNoneKey), findsOneWidget);
  });

  testWidgets('the setup: key, test, models, disclosure, saved', (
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
    final l = await open(tester);
    await tapShown(tester, find.text(l.aiProviderAdd));
    // **The guard**: the recommended provider leads the list and says so.
    final first = tester.widget<RadioListTile<String>>(
      find.byType(RadioListTile<String>).first,
    );
    expect(first.value, 'deepseek');
    expect(find.textContaining(l.aiWizardRecommended), findsOneWidget);
    await tapShown(tester, find.text('DeepSeek'));
    await tapShown(tester, find.text(l.aiWizardNext));
    await tester.enterText(find.byType(TextField).last, '"$_key"');
    await tester.pumpAndSettle();
    await tapShown(tester, find.text(l.aiWizardTestButton));
    expect(find.text(l.aiCheckStructured), findsOneWidget);
    await tapShown(tester, find.text(l.aiWizardNext));
    // Three models are chosen here; questions are not one of them.
    expect(find.text(l.aiTaskSummary), findsWidgets);
    expect(find.text(l.aiTaskQuestions), findsNothing);
    await tapShown(tester, find.text(l.aiWizardNext));
    await tapShown(tester, find.text(l.aiWizardAgree));
    expect(
      await secrets.read(SecretKeys.aiProviderKey),
      'api.deepseek.com\n$_key',
    );
    // **The guard**: once saved, the key no longer waits on the clipboard.
    expect(copied, isEmpty);
    expect(find.textContaining('aaaa1111'), findsNothing);
    expect(find.text(l.aiProviderRowTest), findsOneWidget);
    // The template's model for questions is kept all the same.
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(ProviderScreen)),
    ).read(aiProviderStateProvider).valueOrNull?.settings;
    expect(settings?.models[AiTask.questions], 'deepseek-flash');
  });

  testWidgets('a failed line of the test says it failed', (tester) async {
    replies = _Replies(nobody: true);
    final l = await open(tester);
    await tapShown(tester, find.text(l.aiProviderAdd));
    await tapShown(tester, find.text('DeepSeek'));
    await tapShown(tester, find.text(l.aiWizardNext));
    await tester.enterText(find.byType(TextField).last, _key);
    await tester.pumpAndSettle();
    await tapShown(tester, find.text(l.aiWizardTestButton));
    final host = mtName('api.deepseek.com');
    expect(find.text(l.aiCheckReachFailed(host)), findsOneWidget);
    expect(find.text(l.aiCheckReach(host)), findsNothing);
  });

  testWidgets('**the guard**: the month, its bar and its warning are one '
      'entry of the usage card, with no divider inside it', (tester) async {
    await saved(deepseek);
    await prefs.setInt('ai_budget_tokens', 100000);
    AiMonth spent(int tokens) => AiMonth(
      {'tags': AiTally(requests: 1, input: tokens)},
      {'deepseek-flash': AiTally(requests: 1, input: tokens)},
    );
    for (final (tokens, box) in [(50000, false), (120000, true)]) {
      // A fresh scope: a rebuilt one keeps the overrides it started with.
      await tester.pumpWidget(const SizedBox());
      final l = await open(tester, month: spent(tokens));
      final card = find.ancestor(
        of: find.text(l.aiProviderThisMonthPhone),
        matching: find.byType(ProviderCard),
      );
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      expect(find.byType(MTWarningBox), box ? findsOneWidget : findsNothing);
      // Two dividers: before the cap row and before the notifications
      // switch, none inside the month's own entry.
      expect(
        find.descendant(of: card, matching: find.byType(Divider)),
        findsNWidgets(2),
        reason: '$tokens tokens',
      );
    }
  });

  testWidgets('a program on the network: no key, its context, no cap', (
    tester,
  ) async {
    await saved(ollama, key: false);
    final l = await open(tester);
    expect(find.text(l.aiProviderKeyNone), findsOneWidget);
    expect(find.text(l.aiProviderContextValue(4096)), findsOneWidget);
    expect(find.text(l.aiProviderCap), findsNothing);
  });

  testWidgets('deleting the key, and the page says it is missing', (
    tester,
  ) async {
    await saved(deepseek);
    final l = await open(tester);
    // The key's row opens its two actions; deleting asks again.
    await tapShown(tester, find.text(l.aiProviderRowKey));
    await tapShown(tester, find.text(l.aiProviderDeleteKeyLong));
    await tapShown(
      tester,
      find.widgetWithText(FilledButton, l.aiProviderDeleteKey),
    );
    expect(await secrets.read(SecretKeys.aiProviderKey), isNull);
    expect(find.text(l.aiProviderKeyMissing), findsOneWidget);
  });

  testWidgets('the key sheet fits the smallest phone at the largest text, '
      'in both languages', (tester) async {
    await saved(deepseek);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: host(locale: locale),
        ),
      );
      await tester.pumpAndSettle();
      final l = MTLocalizations.of(tester.element(find.byType(ProviderScreen)));
      await tapShown(tester, find.text(l.aiProviderRowKey));
      final error = tester.takeException();
      if (error != null) fail('overflow in the key sheet ($locale)\n$error');
      expect(find.text(l.aiProviderDeleteKeyLong), findsOneWidget);
    }
  });
}
