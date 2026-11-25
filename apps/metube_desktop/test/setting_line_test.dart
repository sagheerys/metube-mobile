import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/settings/setting_line.dart';
import 'package:mt_ui/mt_ui.dart';

void main() {
  Future<TextDirection?> directionOf(WidgetTester tester, String value) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: mtTheme(MTVariant.superApp, Brightness.light),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SettingLine(title: 'هذا الشهر', value: value),
          ),
        ),
      ),
    );
    return tester.widget<Text>(find.text(value)).textDirection;
  }

  testWidgets('**the guard**: a value that is an Arabic sentence reads right '
      'to left; an address still reads left to right', (tester) async {
    final used = '${mtLtrRun('170,686')} من ${mtLtrRun('150,000')} توكن';
    expect(await directionOf(tester, used), TextDirection.rtl);
    expect(
      await directionOf(tester, 'http://192.168.2.245:8086'),
      TextDirection.ltr,
    );
    expect(await directionOf(tester, r'C:\Videos\Courses'), TextDirection.ltr);
  });
}
