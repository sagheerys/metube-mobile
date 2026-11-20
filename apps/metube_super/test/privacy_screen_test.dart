import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/privacy_data.dart';
import 'package:metube_super/features/ai/privacy_screen.dart';
import 'package:metube_super/features/ai/provider_data.dart';
import 'package:metube_super/features/ai/provider_screen.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _talk = 'https://www.youtube.com/watch?v=talk0000000';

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
    canonicalUrl: 'https://www.youtube.com/watch?v=song0000000',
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
    at: DateTime.now(),
    host: 'api.deepseek.com',
    task: 'translation',
    model: 'deepseek-flash',
    clip: _talk,
    input: 4000,
    output: 870,
    outcome: 'malformed',
  ),
];

var _erased = 0;

final class _Eraser extends AiEraser {
  _Eraser(super.ref);

  @override
  Future<AiMadeCount> eraseAll() async {
    _erased++;
    return const AiMadeCount();
  }
}

/// A request reaching it is the failure.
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
  late MemoryKeyValueStore prefs;
  late MemorySecretStore secrets;
  late _Nobody transport;

  setUp(() {
    _erased = 0;
    prefs = MemoryKeyValueStore();
    secrets = MemorySecretStore();
    transport = _Nobody();
  });

  Widget host({
    Locale locale = const Locale('en'),
    Widget home = const PrivacyScreen(),
    AiMadeCount made = const AiMadeCount(summaries: 2, transcriptions: 1),
  }) => ProviderScope(
    overrides: [
      keyValueStoreProvider.overrideWithValue(prefs),
      secretStoreProvider.overrideWithValue(secrets),
      aiTransportProvider.overrideWithValue((_) => transport),
      libraryItemsProvider.overrideWith((ref) async => _library),
      aiSentProvider.overrideWith((ref) async => _sent),
      aiMadeProvider.overrideWith((ref) async => made),
      aiEraserProvider.overrideWith(_Eraser.new),
    ],
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      locale: locale,
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: home,
    ),
  );

  Future<void> tapShown(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<MTLocalizations> open(WidgetTester tester, {Widget? home}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 914);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(home: home ?? const PrivacyScreen()));
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.byType(Scaffold).first));
  }

  testWidgets('fits every phone, tablet and text size, in both languages', (
    tester,
  ) async {
    await prefs.setString(
      PrivateList.prefsKey,
      PrivateList.encode({
        'folder:Talks': Stamped(true, 1),
        'tag:Work': Stamped(true, 1),
      }),
    );
    await expectNoOverflow(tester, host);
    await expectNoOverflow(tester, () => host(locale: const Locale('ar')));
  });

  testWidgets('the picker sheet, the full log and the erase dialog fit the '
      'smallest phone at the largest text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    // Each opened from a fresh page, so one left open cannot hide the next.
    for (final step in ['add', 'erase', 'log']) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: host(),
        ),
      );
      await tester.pumpAndSettle();
      final l = MTLocalizations.of(tester.element(find.byType(PrivacyScreen)));
      final label = switch (step) {
        'add' => l.aiPrivateAdd,
        'erase' => l.aiEraseButton,
        _ => l.aiSentAll,
      };
      await tapShown(tester, find.text(label));
      final error = tester.takeException();
      if (error != null) fail('overflow after "$label"\n$error');
      // It did open: what was tapped is behind it now.
      expect(
        find.byWidgetPredicate(
          (w) => w is BottomSheet || w is AlertDialog || w is MTSettingsPage,
        ),
        findsWidgets,
      );
      expect(switch (step) {
        'add' => find.text(l.aiPrivatePickSum(0)),
        'erase' => find.text(l.aiEraseTitle),
        _ => find.text(l.aiSentLead),
      }, findsOneWidget);
    }
  });

  testWidgets('**the guard**: a folder set aside from the sheet is saved '
      'where sync reads it', (tester) async {
    final l = await open(tester);
    expect(find.text(l.aiPrivateNone), findsOneWidget);
    await tapShown(tester, find.text(l.aiPrivateAdd));
    await tester.tap(find.text('Talks'));
    await tester.pumpAndSettle();
    expect(find.text(l.aiPrivatePickSum(1)), findsOneWidget);
    await tester.tap(find.text(l.aiSave));
    await tester.pumpAndSettle();
    final saved = PrivateList.of(
      PrivateList.decode(await prefs.getString(PrivateList.prefsKey)),
    );
    expect(saved.folders, {'Talks'});
    expect(
      find.text('${l.aiPrivateCount(1)} ${l.aiPrivateSyncs}'),
      findsOneWidget,
    );
  });

  testWidgets('the sent log: a failure after sending is said as such, and '
      'the full log adds where it went', (tester) async {
    final l = await open(tester);
    expect(find.text(l.aiSentDone), findsOneWidget);
    expect(find.text(l.aiSentFailed), findsOneWidget);
    expect(find.textContaining('api.deepseek.com'), findsNothing);
    await tapShown(tester, find.text(l.aiSentAll));
    expect(find.text(l.aiSentLead), findsOneWidget);
    expect(find.textContaining('api.deepseek.com'), findsWidgets);
  });

  testWidgets('erase: the numbers before the yes', (tester) async {
    final l = await open(tester);
    await tapShown(tester, find.text(l.aiEraseButton));
    expect(find.text('• ${l.aiMadeSummaries(2)}'), findsOneWidget);
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    expect(_erased, 0);
    await tapShown(tester, find.text(l.aiEraseButton));
    await tester.tap(find.text(l.aiEraseGo));
    await tester.pumpAndSettle();
    expect(_erased, 1);
  });

  testWidgets('**the guard**: "stop all AI" is saved, said on the provider '
      'page, and the provider sends nothing', (tester) async {
    await AiProviderStore(
      store: prefs,
      secrets: secrets,
      mutex: PrefsMutex(),
    ).save(
      AiProviderSettings(
        templateId: 'deepseek',
        address: AiTemplates.deepSeek.address,
        addedAt: DateTime(2026, 11, 20),
        models: const {AiTask.summary: 'deepseek-flash'},
      ),
      key: AiSecret('sk-test0000aaaa1111bbbb2222'),
    );
    final l = await open(tester, home: const ProviderScreen());
    expect(find.text(l.aiAutoPerDayValue(50)), findsOneWidget);
    await prefs.setBool('ai_off', true);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(prefs),
          secretStoreProvider.overrideWithValue(secrets),
          aiTransportProvider.overrideWithValue((_) => transport),
          initialAiOffProvider.overrideWithValue(true),
        ],
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: const ProviderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l.aiAllStoppedBodyPhone), findsOneWidget);
    await tapShown(tester, find.text(l.aiProviderTestShort));
    expect(find.text(l.aiFailAiOff), findsOneWidget);
    expect(transport.sent, isEmpty);

    // Turned back on from the line itself.
    await tapShown(
      tester,
      find.descendant(
        of: find.byType(AiGroupSwitch),
        matching: find.byType(MTSwitch),
      ),
    );
    expect(await prefs.getBool('ai_off'), isNull);
    expect(find.text(l.aiAllStoppedBodyPhone), findsNothing);
  });
}
