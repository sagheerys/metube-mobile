import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/features/ai/ai_failure_text.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

/// No AI failure falls through to a general error: each kind, and each
/// setting that can stop a request, says its own sentence in both
/// languages.
void main() {
  final failures = [
    for (final kind in AiFailureKind.values)
      if (kind == AiFailureKind.blockedBySetting)
        for (final by in AiBlockedBy.values) AiFailure(kind, blockedBy: by)
      else
        AiFailure(kind, model: 'some-model', code: 'E1'),
  ];

  for (final lang in ['en', 'ar']) {
    test('**the guard**: every kind has its own sentence ($lang)', () {
      final l = lookupMTLocalizations(Locale(lang));
      final generic = l.errorGeneric('E1');
      final said = <String, String>{};
      for (final f in failures) {
        final text = aiFailureTextFor(l, f, local: false);
        final name = '${f.kind.name} ${f.blockedBy?.name ?? ''}';
        expect(text.trim(), isNotEmpty, reason: name);
        expect(text, isNot(generic), reason: name);
        expect(
          said[text],
          isNull,
          reason: '$name says what ${said[text]} says',
        );
        said[text] = name;
      }
    });
  }

  test('**the guard**: the server and the speech model of the phone are never '
      'called the provider', () {
    final l = lookupMTLocalizations(const Locale('ar'));
    String said(String code) => aiFailureTextFor(
      l,
      AiFailure(AiFailureKind.unreachable, code: code),
      local: false,
    );
    expect(said('server'), l.aiFailServer);
    expect(said('phone_audio'), l.hearPhoneAudio);
    expect(said('phone_busy'), l.hearPhoneBusy);
    expect(said('E1'), l.aiFailUnreachable);
  });
}
