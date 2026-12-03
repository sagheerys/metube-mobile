import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// A key pasted from the clipboard, and taken off it once saved.
void main() {
  const key = 'sk-test0000aaaa1111bbbb2222';

  /// A clipboard that counts how often it is read.
  ({int Function() reads, String? Function() text}) clipboard(
    WidgetTester tester,
    String? holds,
  ) {
    var text = holds;
    var reads = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          reads++;
          return text == null ? null : {'text': text};
        }
        if (call.method == 'Clipboard.setData') {
          text = (call.arguments as Map)['text'] as String?;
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
    return (reads: () => reads, text: () => text);
  }

  Widget host(TextEditingController controller, {ValueChanged<String>? on}) =>
      MaterialApp(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        localizationsDelegates: MTLocalizations.localizationsDelegates,
        supportedLocales: MTLocalizations.supportedLocales,
        home: Scaffold(
          body: MTSecretField(controller: controller, onChanged: on),
        ),
      );

  test('what can be a key: one unbroken run, a Bearer prefix dropped', () {
    expect(MTSecretClipboard.clean('  $key\n'), key);
    expect(MTSecretClipboard.clean('Bearer $key'), key);
    expect(MTSecretClipboard.clean(null), isNull);
    expect(MTSecretClipboard.clean('   '), isNull);
    expect(MTSecretClipboard.clean('my bank password is 1234'), isNull);
    expect(MTSecretClipboard.clean('line one\nline two'), isNull);
    expect(MTSecretClipboard.clean('x' * 600), isNull);
  });

  testWidgets('**the guard**: the clipboard is never read until the paste '
      'button is tapped', (tester) async {
    final board = clipboard(tester, key);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(controller));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(board.reads(), 0);
    expect(controller.text, isEmpty);
  });

  testWidgets('the paste button puts the key in the field and tells the '
      'caller', (tester) async {
    clipboard(tester, ' Bearer $key\n');
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final told = <String>[];
    await tester.pumpWidget(host(controller, on: told.add));
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(controller.text, key);
    expect(told, [key]);
    // Masked, as typed keys are.
    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, true);
  });

  testWidgets('**the guard**: text that cannot be a key stays out of the '
      'field, and the field says why', (tester) async {
    clipboard(tester, 'my bank password is 1234');
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(controller));
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    final l = MTLocalizations.of(tester.element(find.byType(MTSecretField)));
    expect(find.text(l.aiKeyPasteNothing), findsOneWidget);
    // Typing clears the remark.
    await tester.enterText(find.byType(TextField), 'k');
    await tester.pump();
    expect(find.text(l.aiKeyPasteNothing), findsNothing);
  });

  testWidgets('**the guard**: a saved key is taken off the clipboard; '
      'anything else copied since is left alone', (tester) async {
    final board = clipboard(tester, key);
    expect(await MTSecretClipboard.clearIfHolds(key), isTrue);
    expect(board.text(), isEmpty);

    final other = clipboard(tester, 'https://example.com/a');
    expect(await MTSecretClipboard.clearIfHolds(key), isFalse);
    expect(other.text(), 'https://example.com/a');
  });

  testWidgets('**the guard**: a key copied in quotes, as code samples '
      'show it, is still taken off the clipboard once saved', (tester) async {
    for (final quoted in ['"$key"', "'$key'", ' "Bearer $key" ']) {
      final board = clipboard(tester, quoted);
      expect(await MTSecretClipboard.clearIfHolds(key), isTrue, reason: quoted);
      expect(board.text(), isEmpty);
    }
  });

  testWidgets('a clipboard that cannot be reached is not an error', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => throw PlatformException(code: 'denied'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    expect(await MTSecretClipboard.clearIfHolds(key), isFalse);
  });
}
