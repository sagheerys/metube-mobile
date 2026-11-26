import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/ai_ends.dart';
import 'package:metube_desktop/data/ai/batch_jobs.dart';
import 'package:metube_desktop/data/ai/card_jobs.dart';
import 'package:metube_desktop/data/ai/translate_jobs.dart';
import 'package:metube_desktop/data/library_data.dart';
import 'package:metube_desktop/data/speech/speech_queue.dart';
import 'package:metube_desktop/data/speech/speech_task.dart';
import 'package:metube_desktop/features/ai/processing_panel.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';

const _url = 'https://www.youtube.com/watch?v=keys0000000';
const _heard = 'https://www.youtube.com/watch?v=pod00000000';

class _Translating extends TranslateJobs {
  _Translating(this.jobs);

  final Map<String, TranslateJob> jobs;

  @override
  Map<String, TranslateJob> build() => jobs;
}

class _NoCards extends CardJobs {
  @override
  Map<String, CardJob> build() => const {};
}

class _NoBatches extends BatchJobs {
  @override
  BatchesState build() => (views: const [], stop: null);
}

/// One clip written down earlier, its line kept until "clear finished".
class _Heard extends SpeechQueue {
  @override
  SpeechQueueState build() => const SpeechQueueState(
    finished: [SpeechFinished(canonicalUrl: _heard, title: 'Podcast 41')],
  );
}

void main() {
  final cancel = AiCancel();
  final translating = {
    _url: TranslateJob(to: 'ar', done: 16, total: 40, cancel: cancel),
  };

  Widget host({
    Map<String, TranslateJob> jobs = const {},
    Locale locale = const Locale('en'),
  }) => ProviderScope(
    overrides: [
      translateJobsProvider.overrideWith(() => _Translating(jobs)),
      cardJobsProvider.overrideWith(_NoCards.new),
      batchJobsProvider.overrideWith(_NoBatches.new),
      speechQueueProvider.overrideWith(_Heard.new),
      libraryItemsProvider.overrideWith(
        (ref) async => const [
          LibraryItem(canonicalUrl: _url, title: 'Mechanical Keyboards'),
        ],
      ),
    ],
    child: MTDesktopApp(
      child: MaterialApp.router(
        theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
        locale: locale,
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        // A finished line opens its clip through the app's router.
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 420,
                    child: Material(child: _Section()),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  MTLocalizations l10n(WidgetTester tester) =>
      MTLocalizations.of(tester.element(find.byType(Scaffold)));

  testWidgets('**the guard**: one heading, "Processing", over a translation '
      'under way and the transcription lines, and the cross stops the '
      'translation', (tester) async {
    await tester.pumpWidget(host(jobs: translating));
    await tester.pumpAndSettle();
    final l = l10n(tester);
    expect(find.text(l.processingSection), findsOneWidget);
    expect(find.text(l.desktopSpeechTitle), findsNothing);
    expect(find.textContaining('Podcast 41'), findsOneWidget);
    expect(find.textContaining('16 of 40'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(MTShortcutTooltip),
        matching: find.byType(IconButton),
      ),
    );
    expect(cancel.isCancelled, isTrue);
  });

  testWidgets('**the guard**: work that ended stays until "clear finished", '
      'which leaves the rest', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final l = l10n(tester);
    final c = ProviderScope.containerOf(
      tester.element(find.byType(ProcessingPanelSection)),
    );
    c
        .read(aiEndsProvider.notifier)
        .report(
          AiWork.summary,
          canonicalUrl: _url,
          title: 'Mechanical Keyboards',
          started: DateTime.now(),
        );
    await tester.pumpAndSettle();
    expect(find.text(l.processingSummarised), findsOneWidget);
    expect(c.read(aiDoneProvider), hasLength(1));
    c.read(aiDoneProvider.notifier).clear();
    await tester.pumpAndSettle();
    expect(find.text(l.processingSummarised), findsNothing);
  });

  testWidgets('**the guard**: a line that failed offers "Retry", which asks '
      'the same work again; one a setting held back has none', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final l = l10n(tester);
    final c = ProviderScope.containerOf(
      tester.element(find.byType(ProcessingPanelSection)),
    );
    var asked = 0;
    void failed(AiFailure f) => c
        .read(aiEndsProvider.notifier)
        .report(
          AiWork.summary,
          canonicalUrl: _url,
          title: 'Mechanical Keyboards',
          started: DateTime.now(),
          failure: f,
          again: () => asked++,
        );
    failed(AiFailure(AiFailureKind.unreachable));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.retry));
    expect(asked, 1);

    failed(
      AiFailure(
        AiFailureKind.blockedBySetting,
        blockedBy: AiBlockedBy.privateClip,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l.retry), findsNothing);
  });

  testWidgets('fits every window, text size and language', (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await expectNoOverflow(
        tester,
        () => host(jobs: translating, locale: locale),
      );
    }
  });
}

class _Section extends StatelessWidget {
  const _Section();

  @override
  Widget build(BuildContext context) =>
      ListView(shrinkWrap: true, children: const [ProcessingPanelSection()]);
}
