import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/settings/assistant/assistant_references.dart';
import 'package:metube_desktop/features/settings/assistant/assistant_shared_card.dart';
import 'package:metube_desktop/features/settings/assistant/assistant_shared_table.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_media/library.dart';
import 'package:mt_ui/mt_ui.dart';

import 'desktop_matrix.dart';

String _url(int i) => 'https://www.instagram.com/reel/REEL000$i/';
String _id(int i) => clipIdFor(_url(i));

LibraryItem _item(int i, String title) =>
    LibraryItem(canonicalUrl: _url(i), title: title);

PrepareStatus _job(int i, {bool studied = true}) => PrepareStatus(
  clip: _id(i),
  state: studied ? PrepareState.ready : PrepareState.working,
  askedAt: DateTime.utc(2026, 11, 28, 10),
  styleAsked: true,
  style: studied ? PreparePart.done : null,
);

StyleCard _card(int sceneMs, int first, int colour, {bool perWord = false}) =>
    StyleCard(
      lengthMs: 30000,
      changes: [for (var t = first; t < 30000; t += sceneMs) t],
      bursts: const [],
      words: StyleWords(perSecond: 2.8, perWord: perWord),
      screen: const StyleScreen(lines: 60),
      colours: [StyleColour(rgb: colour, percent: 60)],
      silencePercent: 3,
      speechPercent: 90,
    );

Widget _host(Widget child) => MTDesktopApp(
  child: MaterialApp(
    theme: mtDesktopTheme(MTVariant.superApp, Brightness.light),
    localizationsDelegates: MTLocalizations.localizationsDelegates,
    supportedLocales: MTLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  final refs = StyleReferences(
    tag: 'Reels',
    clips: [_id(1), _id(2), _id(3), _id(9)],
    askedAt: DateTime.utc(2026, 11, 28, 10),
  );
  final items = {
    for (final i in [1, 2, 3]) _id(i): _item(i, 'Reel number $i'),
  };

  Widget group(Map<String, PrepareStatus> jobs) => _host(
    ReferencesGroup(
      references: refs,
      jobs: jobs,
      items: items,
      files: PrepareFiles(Directory.systemTemp),
      row: (job) => Text('row ${job.clip} ${job.state.name}'),
    ),
  );

  testWidgets('**the guard**: a request shows under its tag with how many '
      'are studied, its clips in order, and the shared card once two are', (
    tester,
  ) async {
    await tester.pumpWidget(group({_id(1): _job(1), _id(2): _job(2)}));
    expect(find.text('Style references · tag “Reels”'), findsOneWidget);
    expect(find.text('2 of 3 ready'), findsOneWidget);
    expect(find.text('View the shared card'), findsOneWidget);
    // A clip not in the library is not shown; one not taken up yet waits.
    expect(
      tester.widgetList<Text>(find.textContaining('row ')).map((t) => t.data),
      ['row ${_id(1)} ready', 'row ${_id(2)} ready', 'row ${_id(3)} waiting'],
    );
  });

  testWidgets('one studied clip is no shared card yet', (tester) async {
    await tester.pumpWidget(
      group({_id(1): _job(1), _id(2): _job(2, studied: false)}),
    );
    expect(find.text('1 of 3 ready'), findsOneWidget);
    expect(find.text('View the shared card'), findsNothing);
  });

  Widget dialog() => _host(
    SharedCardDialog(
      references: StyleReferences(
        tag: 'Reels',
        clips: [_id(1), _id(2), _id(3)],
        askedAt: DateTime.utc(2026, 11, 28, 10),
      ),
      cards: [
        _card(2000, 600, 0x1E1A17),
        _card(3000, 900, 0x231E1A, perWord: true),
        null,
      ],
      titles: const [
        'Reel number 1',
        'خمس عادات صباحية غيّرت يومي بالكامل',
        'Reel number 3',
      ],
    ),
  );

  testWidgets('**the guard**: the shared card puts the numbers side by side, '
      'ranges what they share, and says which are not ready', (tester) async {
    await tester.pumpWidget(dialog());
    expect(find.text('Shared style'), findsOneWidget);
    expect(find.text('Shared'), findsOneWidget);
    // First scene change: 0.6 and 0.9, and the range of the two.
    expect(find.text('0.6 s'), findsOneWidget);
    expect(find.text('0.9 s'), findsOneWidget);
    expect(find.text('0.6 s–0.9 s'), findsOneWidget);
    // One clip times each word and the other does not: said as 1 of 2,
    // not claimed as shared.
    expect(find.textContaining('in 1 of 2'), findsOneWidget);
    // The two dark colours are one, in both studied clips.
    expect(find.text('in 2 of 2'), findsOneWidget);
    // Each number in the list is wrapped in direction marks.
    final waiting = tester.widget<Text>(find.textContaining('Not ready yet'));
    expect(
      waiting.data!.replaceAll(RegExp(r'[\u2066-\u2069]'), ''),
      contains(': 3.'),
    );
    expect(find.textContaining('does not judge quality'), findsOneWidget);
  });

  testWidgets('**the guard**: the shared colours stand one under another, '
      'so their counts do not widen the shared column', (tester) async {
    await tester.pumpWidget(dialog());
    final shared = find.byWidgetPredicate(
      (w) => w is SharedSwatches && w.of > 0,
    );
    expect(shared, findsOneWidget);
    expect(
      find.descendant(of: shared, matching: find.byType(Column)),
      findsOneWidget,
    );
    // Each clip's own colours stay side by side: they carry no count.
    final own = find.byWidgetPredicate((w) => w is SharedSwatches && w.of == 0);
    expect(
      find.descendant(of: own.first, matching: find.byType(Column)),
      findsNothing,
    );
  });

  testWidgets('when most clips never change scene, that is what they share', (
    tester,
  ) async {
    StyleCard still() =>
        const StyleCard(lengthMs: 30000, changes: [], bursts: []);
    await tester.pumpWidget(
      _host(
        SharedCardDialog(
          references: StyleReferences(
            tag: 'Reels',
            clips: [_id(1), _id(2), _id(3)],
            askedAt: DateTime.utc(2026, 11, 28, 10),
          ),
          cards: [_card(3000, 4600, 0x1E1A17), still(), still()],
          titles: const ['a', 'b', 'c'],
        ),
      ),
    );
    final shared = tester
        .widgetList<Text>(find.textContaining('in 2 of 3'))
        .map((t) => t.data!.replaceAll(RegExp(r'[\u2066-\u2069]'), ''));
    expect(shared, contains('none · in 2 of 3'));
    expect(find.text('4.6 s'), findsOneWidget);
  });

  testWidgets('the shared card fits every window, text size and language', (
    tester,
  ) async {
    await expectNoOverflow(tester, dialog);
  });

  testWidgets('the request\'s heading fits every window too', (tester) async {
    await expectNoOverflow(
      tester,
      () => group({_id(1): _job(1), _id(2): _job(2)}),
    );
  });
}
