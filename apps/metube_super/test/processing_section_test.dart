import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/ai_ends.dart';
import 'package:metube_super/features/ai/card_jobs.dart';
import 'package:metube_super/features/ai/hear_jobs.dart';
import 'package:metube_super/features/ai/processing_section.dart';
import 'package:metube_super/features/ai/translate_jobs.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/library/widgets/downloads_sheet.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

const _url = 'https://www.youtube.com/watch?v=keys0000000';
final _cancel = AiCancel();

/// One translation under way: 16 of its 40 lines into Arabic.
class _Translating extends TranslateJobs {
  _Translating(this.jobs);

  final Map<String, TranslateJob> jobs;

  @override
  Map<String, TranslateJob> build() => jobs;
}

class _NoHearing extends HearJobs {
  @override
  Map<String, HearJob> build() => const {};
}

class _NoCards extends CardJobs {
  @override
  Map<String, CardJob> build() => const {};
}

void main() {
  Widget host({
    Map<String, TranslateJob> jobs = const {},
    Locale locale = const Locale('en'),
    bool sectionOnly = false,
  }) => ProviderScope(
    overrides: [
      downloadEngineProvider.overrideWithValue(null),
      engineTasksProvider.overrideWith(
        (ref) => Stream.value(const <DownloadTask>[]),
      ),
      translateJobsProvider.overrideWith(() => _Translating(jobs)),
      hearJobsProvider.overrideWith(_NoHearing.new),
      cardJobsProvider.overrideWith(_NoCards.new),
      libraryItemsProvider.overrideWith(
        (ref) async => const [
          LibraryItem(canonicalUrl: _url, title: 'Mechanical Keyboards'),
        ],
      ),
    ],
    child: MaterialApp(
      theme: mtTheme(MTVariant.superApp, Brightness.light),
      locale: locale,
      localizationsDelegates: MTLocalizations.localizationsDelegates,
      supportedLocales: MTLocalizations.supportedLocales,
      home: Scaffold(
        // The section alone, for the layout matrix, which pumps once.
        body: sectionOnly
            ? ListView(children: const [ProcessingSection()])
            : Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDownloadsSheet(context),
                  child: const Text('open'),
                ),
              ),
      ),
    ),
  );

  final translating = {
    _url: TranslateJob(to: 'ar', done: 16, total: 40, cancel: _cancel),
  };

  Future<MTLocalizations> open(WidgetTester tester, Widget app) async {
    tester.view.physicalSize = const Size(411, 914);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pump();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return MTLocalizations.of(tester.element(find.text('open')));
  }

  testWidgets('**the guard**: a translation under way shows in the sheet '
      'with how far it is, in place of "no downloads", and the cross '
      'stops it', (tester) async {
    final l = await open(tester, host(jobs: translating));
    expect(find.text(l.noDownloads), findsNothing);
    expect(find.text(l.processingSection), findsOneWidget);
    expect(find.text('Mechanical Keyboards'), findsOneWidget);
    expect(find.textContaining('16 of 40'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(MTDownloadProgressCard),
        matching: find.byType(InkWell),
      ),
    );
    expect(_cancel.isCancelled, isTrue);
  });

  testWidgets('**the guard**: work that ended stays with "Open" until '
      '"Clear finished"', (tester) async {
    final l = await open(tester, host());
    expect(find.text(l.processingSection), findsNothing);
    final c = ProviderScope.containerOf(tester.element(find.text('open')));
    c
        .read(aiEndsProvider.notifier)
        .report(
          AiWork.summary,
          canonicalUrl: _url,
          title: 'Mechanical Keyboards',
          started: DateTime.now(),
        );
    c
        .read(aiEndsProvider.notifier)
        .report(
          AiWork.translate,
          canonicalUrl: _url,
          title: 'Mechanical Keyboards',
          started: DateTime.now(),
          failure: AiFailure(AiFailureKind.outOfCredit),
          language: 'ar',
        );
    await tester.pumpAndSettle();
    expect(find.text(l.processingSummarised), findsOneWidget);
    expect(find.textContaining(l.processingTranslateFailed('')), findsOne);
    expect(find.text(l.processingOpen), findsNWidgets(2));
    await tester.tap(find.text(l.desktopClearFinished));
    await tester.pumpAndSettle();
    expect(find.text(l.processingSection), findsNothing);
  });

  testWidgets('**the guard**: a line that failed offers "Retry" in place, '
      'which asks the same work again; one a setting held back opens the '
      'clip instead', (tester) async {
    final l = await open(tester, host());
    final c = ProviderScope.containerOf(tester.element(find.text('open')));
    var asked = 0;
    c
        .read(aiEndsProvider.notifier)
        .report(
          AiWork.translate,
          canonicalUrl: _url,
          title: 'Mechanical Keyboards',
          started: DateTime.now(),
          failure: AiFailure(AiFailureKind.unreachable),
          language: 'ar',
          again: () => asked++,
        );
    await tester.pumpAndSettle();
    expect(find.text(l.processingOpen), findsNothing);
    await tester.tap(find.text(l.retry));
    expect(asked, 1);
    // The sheet stays, for the line to turn to the work under way.
    expect(find.text(l.processingSection), findsOneWidget);

    c
        .read(aiEndsProvider.notifier)
        .report(
          AiWork.translate,
          canonicalUrl: _url,
          title: 'Mechanical Keyboards',
          started: DateTime.now(),
          failure: AiFailure(
            AiFailureKind.blockedBySetting,
            blockedBy: AiBlockedBy.privateClip,
          ),
          language: 'ar',
          again: () => asked++,
        );
    await tester.pumpAndSettle();
    expect(find.text(l.retry), findsNothing);
    expect(find.text(l.processingOpen), findsOneWidget);
  });

  testWidgets('fits every phone, tablet and text size', (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await expectNoOverflow(
        tester,
        () => host(jobs: translating, locale: locale, sectionOnly: true),
      );
    }
  });
}
