import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/shell/context_menu.dart';
import 'package:mt_ui/mt_ui.dart';

/// The app's own menus, at the window's normal size.
void main() {
  testWidgets('**the guard**: a row and the note beside it are both read '
      'whole, in Arabic as in English', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 640);
    addTearDown(tester.view.reset);
    for (final locale in const [Locale('ar'), Locale('en')]) {
      late BuildContext at;
      await tester.pumpWidget(
        MaterialApp(
          theme: mtTheme(MTVariant.superApp, Brightness.light),
          locale: locale,
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                at = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      final l = MTLocalizations.of(at);
      // The menu stays open while the test reads it.
      // ignore: discarded_futures
      showEmberMenu<int>(at, const Offset(480, 200), [
        EmberMenuEntry(1, MTIcons.summary, l.batchSummarise),
        EmberMenuEntry(
          2,
          MTIcons.tags,
          l.batchRetag,
          enabled: false,
          note: l.batchRetagOff,
        ),
        EmberMenuEntry(3, MTIcons.translate, l.batchTranslate),
      ]);
      await tester.pumpAndSettle();
      for (final shown in [l.batchRetag, l.batchRetagOff]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(shown),
        );
        // Drawn in less width than the words need means "…" in place of
        // the end.
        final needs = (TextPainter(
          text: TextSpan(text: shown, style: paragraph.text.style),
          textDirection: paragraph.textDirection,
          textScaler: paragraph.textScaler,
        )..layout()).width;
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(needs - 0.5),
          reason: '"$shown" is cut (${locale.languageCode})',
        );
      }
      await tester.tapAt(const Offset(10, 600));
      await tester.pumpAndSettle();
    }
  });
}
