import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/ai/auto_tag_runner.dart';
import 'package:metube_desktop/data/ai/auto_tags_data.dart';
import 'package:metube_desktop/data/ai/batch_jobs.dart';
import 'package:metube_desktop/data/ai/batch_plan.dart';
import 'package:metube_desktop/data/ai/card_data.dart';
import 'package:metube_desktop/data/ai/folder_rules.dart';
import 'package:metube_desktop/data/ai/provider_data.dart';
import 'package:metube_desktop/data/ai/translate_data.dart';
import 'package:metube_desktop/features/ai/batch/batch_button.dart';
import 'package:metube_desktop/features/ai/batch/batch_dialog.dart';
import 'package:metube_desktop/features/ai/batch/batch_line.dart';
import 'package:metube_desktop/features/ai/batch/batch_running.dart';
import 'package:metube_desktop/features/ai/batch/retag_dialog.dart';
import 'package:metube_desktop/features/ai/batch/rule_dialog.dart';
import 'package:metube_desktop/features/ai/batch/unfinished_box.dart';
import 'package:metube_desktop/features/settings/provider/provider_usage.dart';
import 'package:metube_desktop/shell/player_controls.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';

const BatchWhere _courses = (scope: 'folder:Courses', label: 'Courses');

BatchPlan _plan({int work = 71, int tokens = 640000}) => BatchPlan(
  task: BatchTask.summary,
  where: _courses,
  language: 'ar',
  clips: 96,
  urls: [for (var i = 0; i < work; i++) 'u$i'],
  had: 12,
  noText: 9,
  private: 4,
  input: tokens - 40000,
  output: 40000,
  host: 'api.anthropic.com',
  model: 'claude-haiku-5-5',
);

/// The batches as a test sets them, nothing running.
final class _Fixed extends BatchJobs {
  _Fixed(this.fixed);

  final BatchesState fixed;

  @override
  BatchesState build() => fixed;
}

/// The folders' rules as a test sets them, with what each spent.
final class _Rules extends FolderRules {
  _Rules(this.rules, this.spentNow);

  final Map<String, FolderRule> rules;
  final int spentNow;

  @override
  Future<Map<String, FolderRule>> build() async => rules;

  @override
  Future<int> spent(String folder) async => spentNow;
}

/// Automatic tags on or off, nothing read from storage.
final class _TagsOn extends AutoTagsOn {
  _TagsOn(this.on);

  final bool on;

  @override
  Future<bool> build() async => on;
}

/// The tag worker as a test sets it, nothing running.
final class _FixedTags extends AutoTagWorker {
  _FixedTags(this.fixed);

  final AutoTagWork fixed;

  @override
  AutoTagWork build() => fixed;
}

/// A provider with a monthly cap, nothing read from storage.
final class _Budget extends AiProviderController {
  _Budget(this.cap);

  final int cap;

  @override
  Future<AiProviderState> build() async => AiProviderState(
    settings: AiProviderSettings(
      templateId: 'deepseek',
      address: 'https://api.deepseek.com',
      addedAt: DateTime(2026, 11, 25),
    ),
    budget: AiBudget(tokens: cap),
  );
}

BatchView _view({
  int done = 23,
  int waiting = 48,
  int failed = 0,
  bool paused = false,
  bool trial = false,
}) => (
  batch: AiBatch(
    id: 'b1',
    task: 'summary',
    scope: _courses.scope,
    label: _courses.label,
    language: 'ar',
    total: done + waiting + failed,
    createdAt: DateTime(2026, 11, 24),
    done: done,
    paused: paused,
    trial: trial,
  ),
  counts: (
    total: done + waiting + failed,
    done: done,
    waiting: waiting,
    failed: failed,
    cancelled: 0,
  ),
);

/// Keyed afresh each time: a scope's overrides are fixed once it is built.
Widget _host(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        aiUsageProvider.overrideWith((ref) async => null),
        ...overrides,
      ],
      child: MaterialApp(
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

MTLocalizations _l(WidgetTester tester) =>
    MTLocalizations.of(tester.element(find.byType(Scaffold)));

void main() {
  testWidgets('**the guard**: no "AI work" before a provider is set up', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const BatchButton(where: _courses, clips: []),
        overrides: [
          cardProviderProvider.overrideWithValue(null),
          translateModelProvider.overrideWithValue(null),
        ],
      ),
    );
    expect(find.byType(EmberPlayerControl), findsNothing);
    await tester.pumpWidget(
      _host(
        const BatchButton(where: _courses, clips: []),
        overrides: [
          translateModelProvider.overrideWithValue('deepseek-flash'),
          cardProviderProvider.overrideWithValue(null),
        ],
      ),
    );
    expect(find.byType(EmberPlayerControl), findsOneWidget);
  });

  testWidgets('**the guard**: the dialog says what is worked on, what is '
      'left out and why, the cost, and a warning when it is large', (
    tester,
  ) async {
    await tester.pumpWidget(_host(BatchDialog(plan: _plan())));
    await tester.pump();
    final l = _l(tester);
    expect(find.text(l.batchClipsSummary(96, 71)), findsOneWidget);
    expect(
      find.text(
        [
          l.batchSkippedHad(12),
          l.batchSkippedNoText(9),
          l.batchSkippedPrivate(4),
        ].join(' · '),
      ),
      findsOneWidget,
    );
    expect(find.text(l.batchLarge(71)), findsOneWidget);
    expect(find.text(l.batchTryFive), findsOneWidget);
    expect(find.text(l.batchGoSummary(71)), findsOneWidget);
  });

  testWidgets('**the guard**: the model chosen in the dialog is the one the '
      'batch runs with; no cap is said, and set from there', (tester) async {
    BatchAnswer? answer;
    Widget opener({int? cap}) => _host(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => answer = await askBatch(context, _plan()),
          child: const Text('open'),
        ),
      ),
      overrides: [
        aiModelsProvider.overrideWith(
          (ref) async => const [
            AiModel('claude-haiku-5-5'),
            AiModel('claude-sonnet-5-5'),
          ],
        ),
        if (cap != null)
          aiProviderStateProvider.overrideWith(() => _Budget(cap)),
      ],
    );
    await tester.pumpWidget(opener());
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final l = _l(tester);
    expect(find.text(l.batchNoCap), findsOneWidget);
    await tester.tap(find.textContaining('claude-haiku-5-5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('claude-sonnet-5-5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.batchGoSummary(71)));
    await tester.pumpAndSettle();
    expect(answer?.start, BatchStart.all);
    expect(answer?.plan.model, 'claude-sonnet-5-5');
    expect(answer?.plan.urls, hasLength(71));
    // With a cap set, the dialog says what is left of it instead.
    await tester.pumpWidget(opener(cap: 2000000));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(l.batchNoCap), findsNothing);
  });

  testWidgets('**the guard**: a folder or list name keeps its own direction '
      'inside a title', (tester) async {
    await tester.pumpWidget(_host(const SizedBox()));
    final l = _l(tester);
    for (final where in [_courses, (scope: 'list:Road', label: 'Road')]) {
      expect(
        batchWhereName(l, where),
        contains('$mtFirstStrongIsolate${where.label}$mtPopIsolate'),
      );
    }
  });

  testWidgets('a small batch has no warning and no trial, and an empty one '
      'only says so', (tester) async {
    await tester.pumpWidget(
      _host(BatchDialog(plan: _plan(work: 3, tokens: 9000))),
    );
    await tester.pump();
    final l = _l(tester);
    expect(find.text(l.batchLarge(3)), findsNothing);
    expect(find.text(l.batchTryFive), findsNothing);
    await tester.pumpWidget(
      _host(BatchDialog(plan: _plan(work: 0, tokens: 0))),
    );
    await tester.pump();
    expect(find.text(l.batchNothing), findsOneWidget);
    expect(find.text(l.batchGoSummary(0)), findsNothing);
  });

  testWidgets('**the guard**: the line follows the batch: running, paused, '
      'held by a setting, and how it ended', (tester) async {
    Future<MTLocalizations> line(BatchesState s) async {
      await tester.pumpWidget(
        _host(
          const BatchLine(where: _courses, clips: []),
          overrides: [batchJobsProvider.overrideWith(() => _Fixed(s))],
        ),
      );
      await tester.pump();
      return _l(tester);
    }

    var l = await line((views: [_view()], stop: null));
    expect(find.text(l.batchLineSummary(23, 71)), findsOneWidget);
    expect(find.text(l.batchPause), findsOneWidget);
    l = await line((views: [_view(paused: true)], stop: null));
    expect(find.text(l.batchLinePaused(23, 71)), findsOneWidget);
    expect(find.text(l.batchResume), findsOneWidget);
    l = await line((
      views: [_view()],
      stop: (
        kind: AiFailureKind.blockedBySetting,
        at: DateTime(2026, 11, 24),
        until: null,
        blockedBy: AiBlockedBy.aiOff,
      ),
    ));
    expect(find.text(l.batchLineStopped(l.aiFailAiOff)), findsOneWidget);
    expect(find.text(l.batchResume), findsOneWidget);
    // The cap: going on would stop again, so raising it is what is offered.
    l = await line((
      views: [_view()],
      stop: (
        kind: AiFailureKind.blockedBySetting,
        at: DateTime(2026, 11, 24),
        until: null,
        blockedBy: AiBlockedBy.monthlyCap,
      ),
    ));
    expect(find.text(l.batchLineStopped(l.aiFailMonthlyCap)), findsOneWidget);
    expect(find.text(l.aiCapRaise), findsOneWidget);
    expect(find.text(l.batchResume), findsNothing);
    l = await line((
      views: [_view(done: 69, waiting: 0, failed: 2)],
      stop: null,
    ));
    expect(find.text(l.batchDone(69, 71)), findsOneWidget);
    expect(find.text(l.batchDoneMissed(2)), findsOneWidget);
    l = await line((
      views: [_view(done: 5, waiting: 0, trial: true)],
      stop: null,
    ));
    expect(find.text(l.batchTrialRest), findsOneWidget);
    // A batch started from another place (here, the library) does not
    // show its line in this one.
    await tester.pumpWidget(
      _host(
        const BatchLine(where: (scope: 'library', label: ''), clips: []),
        overrides: [
          batchJobsProvider.overrideWith(
            () => _Fixed((views: [_view()], stop: null)),
          ),
        ],
      ),
    );
    expect(find.text(l.batchLineSummary(23, 71)), findsNothing);
  });

  testWidgets('**the guard**: "Running now" lists the batches still going, '
      'not the ended ones', (tester) async {
    await tester.pumpWidget(
      _host(
        const BatchRunning(),
        overrides: [
          batchJobsProvider.overrideWith(
            () => _Fixed((
              views: [_view(), _view(done: 9, waiting: 0)],
              stop: null,
            )),
          ),
        ],
      ),
    );
    final l = _l(tester);
    expect(find.text(l.batchRunningNow), findsOneWidget);
    expect(find.text(l.batchProgress(23, 71)), findsOneWidget);
    expect(find.text(l.batchProgress(9, 9)), findsNothing);
    await tester.pumpWidget(
      _host(
        const BatchRunning(),
        overrides: [
          batchJobsProvider.overrideWith(
            () => _Fixed((views: [_view(done: 9, waiting: 0)], stop: null)),
          ),
        ],
      ),
    );
    expect(find.text(l.batchRunningNow), findsNothing);
  });

  testWidgets('**the guard**: the cap is told from 80%, and at the cap with '
      'the way to raise it', (tester) async {
    final settings = AiProviderSettings(
      templateId: 'deepseek',
      address: 'https://api.deepseek.com',
      addedAt: DateTime(2026, 11, 25),
    );
    Future<MTLocalizations> at(int spent) async {
      await tester.pumpWidget(
        _host(
          CapWarning(
            state: AiProviderState(
              settings: settings,
              budget: AiBudget(tokens: 1000),
            ),
          ),
          overrides: [
            aiUsageProvider.overrideWith(
              (ref) async =>
                  AiMonth({'summary': AiTally(input: spent)}, const {}),
            ),
          ],
        ),
      );
      await tester.pump();
      return _l(tester);
    }

    var l = await at(500);
    expect(find.byType(MTWarningBox), findsNothing);
    expect(find.text(l.aiCapNear(50)), findsNothing);
    l = await at(850);
    expect(find.text(l.aiCapNear(85)), findsOneWidget);
    l = await at(1000);
    expect(find.byType(MTWarningBox), findsOneWidget);
    expect(find.text(l.aiCapRaise), findsOneWidget);
  });

  testWidgets('**the guard**: "tag again" is in the menu, off with its '
      'reason while automatic tags are off', (tester) async {
    Future<MTLocalizations> menu({required bool on}) async {
      await tester.pumpWidget(
        _host(
          const BatchButton(where: _courses, clips: []),
          overrides: [
            cardProviderProvider.overrideWithValue(null),
            translateModelProvider.overrideWithValue(null),
            autoTagModelProvider.overrideWithValue('deepseek-flash'),
            autoTagsOnProvider.overrideWith(() => _TagsOn(on)),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(EmberPlayerControl));
      await tester.pumpAndSettle();
      return _l(tester);
    }

    var l = await menu(on: false);
    expect(find.text(l.batchRetag), findsOneWidget);
    expect(find.text(l.batchRetagOff), findsOneWidget);
    l = await menu(on: true);
    expect(find.text(l.batchRetag), findsOneWidget);
    expect(find.text(l.batchRetagOff), findsNothing);
  });

  testWidgets('**the guard**: a folder has its "summarise every new clip", '
      'said when its cap is spent; the whole library has none', (tester) async {
    Future<MTLocalizations> menu(
      BatchWhere where, {
      Map<String, FolderRule> rules = const {},
      int spent = 0,
    }) async {
      await tester.pumpWidget(
        _host(
          BatchButton(where: where, clips: const []),
          overrides: [
            cardProviderProvider.overrideWithValue(
              CardProvider(
                AiProviderSettings(
                  templateId: 'deepseek',
                  address: 'https://api.deepseek.com',
                  addedAt: DateTime(2026, 11, 25),
                ),
                'deepseek-flash',
              ),
            ),
            translateModelProvider.overrideWithValue(null),
            autoTagModelProvider.overrideWithValue(null),
            folderRulesProvider.overrideWith(() => _Rules(rules, spent)),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(EmberPlayerControl));
      await tester.pumpAndSettle();
      return _l(tester);
    }

    var l = await menu(_courses);
    expect(find.text(l.batchRuleMenu), findsOneWidget);
    expect(find.text(l.batchRuleCapped), findsNothing);
    final on = {
      'Courses': (since: DateTime(2026, 11, 1), model: 'm', cap: 1000),
    };
    l = await menu(_courses, rules: on, spent: 1000);
    expect(find.text(l.batchRuleCapped), findsOneWidget);
    l = await menu((scope: 'library', label: ''));
    expect(find.text(l.batchRuleMenu), findsNothing);
  });

  testWidgets('**the guard**: the "tag again" line follows its run, here '
      'and nowhere else', (tester) async {
    Future<MTLocalizations> line(
      AutoTagWork w, {
      BatchWhere at = _courses,
    }) async {
      await tester.pumpWidget(
        _host(
          BatchLine(where: at, clips: const []),
          overrides: [
            batchJobsProvider.overrideWith(
              () => _Fixed((views: const [], stop: null)),
            ),
            autoTagWorkProvider.overrideWith(() => _FixedTags(w)),
          ],
        ),
      );
      await tester.pump();
      return _l(tester);
    }

    const scope = 'folder:Courses';
    var l = await line(
      const AutoTagWork(running: true, done: 25, total: 96, scope: scope),
    );
    expect(find.text(l.batchRetagLine(25, 96)), findsOneWidget);
    expect(find.text(l.batchStop), findsOneWidget);
    l = await line(
      const AutoTagWork(paused: true, done: 50, total: 96, scope: scope),
    );
    expect(find.text(l.batchRetagStopped(50, 96)), findsOneWidget);
    l = await line(const AutoTagWork(done: 96, total: 96, scope: scope));
    expect(find.text(l.batchRetagDone(96, 96)), findsOneWidget);
    l = await line(
      const AutoTagWork(done: 96, total: 96, scope: scope),
      at: (scope: 'library', label: ''),
    );
    expect(find.text(l.batchRetagDone(96, 96)), findsNothing);
  });

  testWidgets('**the guard**: what did not finish is told by why, with its '
      'answers; what waits past the cap asks for a yes; a stop by a setting '
      'is told elsewhere', (tester) async {
    AiJob failed(String id) => AiJob(
      id: id,
      task: 'summary',
      canonicalUrl: 'u$id',
      language: 'ar',
      host: 'api.deepseek.com',
      model: 'deepseek-flash',
      createdAt: DateTime(2026, 11, 25),
      state: AiJobState.failed,
      failure: AiFailureKind.providerDown,
      failureDetails: 'providerDown · 503',
    );
    Future<MTLocalizations> box(AiUnfinished u) async {
      await tester.pumpWidget(
        _host(
          const UnfinishedBox(),
          overrides: [aiUnfinishedProvider.overrideWith((ref) async => u)],
        ),
      );
      await tester.pump();
      return _l(tester);
    }

    var l = await box((problems: const {}, held: 0, stop: null));
    expect(find.text(l.aiUnfinishedTitle), findsNothing);
    expect(find.text(l.aiHeldTitle), findsNothing);
    l = await box((
      problems: {
        AiFailureKind.providerDown: [failed('1'), failed('2')],
      },
      held: 3,
      stop: null,
    ));
    expect(find.text(l.aiHeldValue(3)), findsOneWidget);
    expect(find.text(l.aiHeldRun), findsOneWidget);
    expect(find.text(l.aiUnfinishedTitle), findsOneWidget);
    expect(find.textContaining(l.aiUnfinishedRow(2, '')), findsOneWidget);
    expect(find.text(l.aiUnfinishedRetry), findsOneWidget);
    expect(find.text(l.aiCopyErrorDetails), findsOneWidget);
    l = await box((
      problems: const {},
      held: 0,
      stop: (
        kind: AiFailureKind.providerDown,
        at: DateTime(2026, 11, 25),
        until: null,
        blockedBy: null,
      ),
    ));
    expect(find.text(l.aiQueueResume), findsOneWidget);
    l = await box((
      problems: const {},
      held: 0,
      stop: (
        kind: AiFailureKind.blockedBySetting,
        at: DateTime(2026, 11, 25),
        until: null,
        blockedBy: AiBlockedBy.aiOff,
      ),
    ));
    expect(find.text(l.aiQueueResume), findsNothing);
    expect(find.text(l.aiUnfinishedTitle), findsNothing);
  });

  testWidgets('the dialog and the line fit every window and text size', (
    tester,
  ) async {
    await expectNoOverflow(tester, () => _host(BatchDialog(plan: _plan())));
    await expectNoOverflow(
      tester,
      () => _host(
        const UnfinishedBox(),
        overrides: [
          aiUnfinishedProvider.overrideWith(
            (ref) async => (
              problems: const <AiFailureKind, List<AiJob>>{},
              held: 62,
              stop: (
                kind: AiFailureKind.providerDown,
                at: DateTime(2026, 11, 25),
                until: null,
                blockedBy: null,
              ),
            ),
          ),
        ],
      ),
    );
    await expectNoOverflow(
      tester,
      () => _host(
        const RetagDialog(
          where: _courses,
          clips: 96,
          tokens: 48000,
          private: 4,
        ),
      ),
    );
    await expectNoOverflow(
      tester,
      () => _host(
        const RuleDialog(
          where: _courses,
          model: 'claude-haiku-5-5',
          perDay: 50,
          recent: 14,
        ),
      ),
    );
    await expectNoOverflow(
      tester,
      () => _host(
        CapWarning(
          state: AiProviderState(
            settings: AiProviderSettings(
              templateId: 'deepseek',
              address: 'https://api.deepseek.com',
              addedAt: DateTime(2026, 11, 25),
            ),
            budget: const AiBudget(tokens: 1000),
          ),
        ),
        overrides: [
          aiUsageProvider.overrideWith(
            (ref) async => const AiMonth({'summary': AiTally(input: 1200)}, {}),
          ),
        ],
      ),
    );
    for (final v in [
      _view(),
      _view(paused: true),
      _view(done: 69, waiting: 0, failed: 2),
    ]) {
      await expectNoOverflow(
        tester,
        () => _host(
          const BatchLine(where: _courses, clips: []),
          overrides: [
            batchJobsProvider.overrideWith(
              () => _Fixed((views: [v], stop: null)),
            ),
          ],
        ),
      );
    }
  });
}
