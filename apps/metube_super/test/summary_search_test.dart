import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/ai/summary_results.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/settings/settings_state.dart';
import 'package:metube_super/features/transcripts/transcript_results.dart';
import 'package:metube_super/features/transcripts/transcripts_state.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'device_matrix.dart';

/// **What the summaries hold and what the clips named**, under a library
/// search beside what was said.
void main() {
  const backups = 'https://videos.example/watch/backups';
  const gone = 'https://videos.example/watch/gone';

  final cards = <String, ClipCard>{
    backups: const ClipCard(
      summary: 'Why a snapshot on the same disk is not a backup.',
      basis: CardBasis(source: 'captions', language: 'en'),
      points: [
        (
          at: Duration(seconds: 75),
          text: 'Nightly copies with restic to a second box',
        ),
      ],
      mentions: [
        CardMention(
          name: 'restic',
          kind: MentionKind.tool,
          evidence: MentionEvidence.spoken,
          at: Duration(seconds: 75),
        ),
      ],
    ),
    // A clip no longer in the library has nothing to open.
    gone: const ClipCard(
      summary: 'restic everywhere, and a restore test',
      basis: CardBasis(source: 'captions', language: 'en'),
    ),
  };

  Future<ProviderContainer> container(String query) async {
    final c = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        prefsMutexProvider.overrideWithValue(PrefsMutex()),
        initialSettingsProvider.overrideWithValue(const SuperSettings()),
        transcriptIndexProvider.overrideWith((ref) async => TranscriptIndex()),
        searchedCardsProvider.overrideWith((ref) async => cards),
        libraryItemsProvider.overrideWith(
          (ref) async => const [
            LibraryItem(
              canonicalUrl: backups,
              title: 'Home Lab Hour, episode 12',
              serverFilename: 'episode12.mp4',
              onServer: true,
            ),
          ],
        ),
      ],
    );
    addTearDown(c.dispose);
    c.read(libraryViewProvider.notifier).setQuery(query);
    await c.read(searchedCardsProvider.future);
    await c.read(libraryItemsProvider.future);
    return c;
  }

  Widget host(ProviderContainer c, {Locale locale = const Locale('en')}) =>
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: const Scaffold(
            body: CustomScrollView(slivers: [SummaryResultsSliver()]),
          ),
        ),
      );

  testWidgets('**the guard**: a key point in a summary is listed at its '
      'moment, and what the clip named with the clips that named it', (
    tester,
  ) async {
    final c = await container('restic');
    await tester.pumpWidget(host(c));
    await tester.pumpAndSettle();
    expect(find.text('In summaries'), findsOneWidget);
    expect(find.text('Home Lab Hour, episode 12'), findsWidgets);
    expect(find.textContaining('1:15'), findsWidgets);
    expect(find.text('Mentioned in clips'), findsOneWidget);
    expect(find.textContaining('in 1 clip'), findsOneWidget);
    // The clip no longer in the library is not listed.
    expect(find.textContaining('restore test'), findsNothing);
  });

  testWidgets('a paragraph that holds the words is listed without a moment', (
    tester,
  ) async {
    final c = await container('snapshot disk');
    await tester.pumpWidget(host(c));
    await tester.pumpAndSettle();
    expect(find.text('In summaries'), findsOneWidget);
    expect(find.textContaining('same disk'), findsOneWidget);
    expect(find.text('Mentioned in clips'), findsNothing);
  });

  test('**the guard**: a clip found only by its summary still counts as a '
      'result', () async {
    final c = await container('snapshot');
    // The title holds no such word; the summary does.
    expect(c.read(visibleLibraryProvider).valueOrNull, isEmpty);
    expect(c.read(libraryResultCountProvider), 1);
  });

  test('**the guard**: a clip found only by its summary or by what it '
      'named keeps "no results" off the library', () async {
    // Seen on the emulator: "No results" above the summary's own results.
    expect((await container('snapshot')).read(foundInsideClipsProvider), true);
    expect((await container('Restic')).read(foundInsideClipsProvider), true);
    expect((await container('zebra')).read(foundInsideClipsProvider), false);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('holds on every device (${locale.languageCode})', (
      tester,
    ) async {
      final c = await container('restic');
      await expectNoOverflow(tester, () => host(c, locale: locale));
    });
  }
}
