import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/features/transcripts/manage/manage_delete.dart'
    as manage;
import 'package:metube_super/features/transcripts/source_sheet.dart' as sheet;
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

/// A translation an assistant wrote on the computer reaches the phone by
/// sync, and is named as the assistant's wherever the phone names a text,
/// never as the platform's.
void main() {
  test('**the guard**: the source sheet and the manage page name it as the '
      'assistant\'s translation, in both languages', () {
    for (final lang in ['en', 'ar']) {
      final l = lookupMTLocalizations(Locale(lang));
      expect(
        sheet.sourceName(l, Transcript.assistant),
        l.transcriptsManageAssistant,
      );
      expect(
        manage.sourceName(l, Transcript.assistant),
        l.transcriptsManageAssistant,
      );
      expect(
        sheet.sourceName(l, Transcript.captions),
        l.transcriptsManagePlatform,
      );
    }
  });
}
