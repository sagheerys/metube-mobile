import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

void main() {
  test('**the guard**: an Arabic date and time read in Western digits, '
      'the words left as they are', () {
    expect(mtWesternDigits('٢٤ نوفمبر'), '24 نوفمبر');
    expect(mtWesternDigits('١٠:٢٠ م'), '10:20 م');
    expect(mtWesternDigits('Nov 24'), 'Nov 24');
  });
}
