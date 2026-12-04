import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/reading/ask_failed.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

/// Every kind of failure, and the way forward it offers: the provider's
/// page, asking again, or nothing.
const _expected = {
  AiFailureKind.keyRejected: AskFix.provider,
  AiFailureKind.outOfCredit: AskFix.provider,
  AiFailureKind.rateLimited: AskFix.retry,
  AiFailureKind.dailyQuota: AskFix.provider,
  AiFailureKind.providerDown: AskFix.retry,
  AiFailureKind.modelUnavailable: AskFix.provider,
  AiFailureKind.inputTooLong: AskFix.retry,
  AiFailureKind.truncated: AskFix.retry,
  AiFailureKind.refused: AskFix.model,
  AiFailureKind.malformed: AskFix.retry,
  AiFailureKind.notAProvider: AskFix.provider,
  AiFailureKind.unreachable: AskFix.retry,
  AiFailureKind.cutAfterSend: AskFix.retry,
  AiFailureKind.localModelMissing: AskFix.provider,
  AiFailureKind.localModelTooBig: AskFix.provider,
  AiFailureKind.localInputCut: AskFix.retry,
  AiFailureKind.blockedBySetting: AskFix.none,
  AiFailureKind.cancelled: AskFix.retry,
  AiFailureKind.unknown: AskFix.retry,
};

void main() {
  test('**the guard**: every kind of failure has its way on, and what '
      'only the provider page mends never offers asking again', () {
    expect(_expected.keys.toSet(), AiFailureKind.values.toSet());
    for (final MapEntry(key: kind, value: fix) in _expected.entries) {
      expect(askFixFor(AiFailure(kind)), fix, reason: kind.name);
    }
    expect(
      askFixFor(
        AiFailure(
          AiFailureKind.blockedBySetting,
          blockedBy: AiBlockedBy.monthlyCap,
        ),
      ),
      AskFix.provider,
    );
  });

  Widget host(AiFailure failure) => ProviderScope(
    child: MTDesktopApp(
      child: MaterialApp(
        theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Scaffold(
          body: AskFailed(
            question: 'How often?',
            failure: failure,
            onRetry: () {},
          ),
        ),
      ),
    ),
  );

  testWidgets('**the guard**: a model that refused offers another model, '
      'not asking it again', (tester) async {
    await tester.pumpWidget(host(AiFailure(AiFailureKind.refused)));
    final l = MTLocalizations.of(tester.element(find.byType(AskFailed)));
    expect(find.text(l.aiChooseOtherModel), findsOneWidget);
    expect(find.text(l.aiUnfinishedRetry), findsNothing);
  });

  for (final (name, failure, says, provider) in [
    (
      "today's free requests used up",
      AiFailure(AiFailureKind.dailyQuota),
      (MTLocalizations l) => l.aiFailDailyQuota,
      true,
    ),
    ('the connection cut', AiFailure(AiFailureKind.unreachable), null, false),
    (
      'the monthly cap reached',
      AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.monthlyCap,
      ),
      null,
      true,
    ),
  ]) {
    testWidgets('$name: says so, and offers '
        '${provider ? 'the provider page' : 'asking again'}', (tester) async {
      await tester.pumpWidget(host(failure));
      final l = MTLocalizations.of(tester.element(find.byType(AskFailed)));
      if (says != null) expect(find.text(says(l)), findsOneWidget);
      expect(
        find.text(l.aiSummaryProviderPage),
        provider ? findsOneWidget : findsNothing,
      );
      expect(
        find.text(l.aiUnfinishedRetry),
        provider ? findsNothing : findsOneWidget,
      );
      expect(find.text(l.aiCopyErrorDetails), findsOneWidget);
    });
  }
}
