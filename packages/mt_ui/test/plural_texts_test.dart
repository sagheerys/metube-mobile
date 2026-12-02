import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_ui/mt_ui.dart';

/// Counts read as people say them, in both languages.
void main() {
  test(
    '**the guard**: deleting several videos agrees with their count',
    () async {
      final ar = await MTLocalizations.delegate.load(const Locale('ar'));
      expect(ar.deleteMultipleConfirm(1), contains('فيديو واحد'));
      expect(ar.deleteMultipleConfirm(2), contains('فيديوين'));
      expect(ar.deleteMultipleConfirm(3), contains('3 فيديوهات'));
      expect(ar.deleteMultipleConfirm(11), contains('11 فيديو؟'));

      final en = await MTLocalizations.delegate.load(const Locale('en'));
      expect(en.deleteMultipleConfirm(1), startsWith('Delete 1 video?'));
      expect(en.deleteMultipleConfirm(4), startsWith('Delete 4 videos?'));
    },
  );
}
