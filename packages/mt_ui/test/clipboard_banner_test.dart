import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// The banner offering the link just copied.
void main() {
  Widget host(TextDirection direction) => MaterialApp(
    theme: mtTheme(MTVariant.lite, Brightness.light),
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: MTClipboardBanner(
          url: 'https://youtu.be/jNQXAC9IVRw',
          title: 'Me at the zoo',
          downloadLabel: 'Download',
          optionsLabel: 'Options',
          onDownload: () {},
          onOptions: () {},
          onDismiss: () {},
        ),
      ),
    ),
  );

  /// The banner's own padding, as resolved for [direction].
  EdgeInsets padding(WidgetTester tester, TextDirection direction) {
    final pad = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(MTClipboardBanner),
            matching: find.byType(Padding),
          )
          .first,
    );
    return pad.padding.resolve(direction);
  }

  testWidgets('**the guard**: in Arabic the page margin is on the right, '
      'where the reading starts and the icon sits', (tester) async {
    await tester.pumpWidget(host(TextDirection.rtl));
    final rtl = padding(tester, TextDirection.rtl);
    expect(rtl.right, MTSpace.pagePad);
    expect(rtl.left, MTSpace.sm);

    await tester.pumpWidget(host(TextDirection.ltr));
    final ltr = padding(tester, TextDirection.ltr);
    expect(ltr.left, MTSpace.pagePad);
    expect(ltr.right, MTSpace.sm);
  });
}
