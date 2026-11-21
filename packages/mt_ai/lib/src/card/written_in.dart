/// Whether [text] could be in [language], judged by script, so only where
/// the script tells: most letters must be of the language's own script
/// (names in Latin letters inside an Arabic summary are fine), and a
/// language written in Latin letters must not be answered mostly in another
/// script. Too short a text to tell passes.
///
/// Kept free of imports: the companion checks an assistant's summary with
/// it, and must not reach the transcript library that holds the server
/// client.
bool writtenIn(String text, String language) {
  final want = _scriptOf(language);
  var letters = 0, inScript = 0, latin = 0;
  for (final r in text.runes) {
    final s = _scriptOfRune(r);
    if (s == null) continue;
    letters++;
    if (s == want) inScript++;
    if (s == _Script.latin) latin++;
  }
  if (letters < 20) return true;
  return want == _Script.latin
      ? latin / letters >= 0.5
      : inScript / letters >= 0.5;
}

enum _Script {
  latin,
  arabic,
  hebrew,
  cyrillic,
  greek,
  cjk,
  hangul,
  thai,
  indic,
}

_Script _scriptOf(String language) =>
    switch (language.split(RegExp('[-_]')).first.toLowerCase()) {
      'ar' || 'fa' || 'ur' || 'ps' || 'ku' => _Script.arabic,
      'he' || 'yi' => _Script.hebrew,
      'ru' || 'uk' || 'bg' || 'sr' || 'be' || 'kk' => _Script.cyrillic,
      'el' => _Script.greek,
      'zh' || 'ja' => _Script.cjk,
      'ko' => _Script.hangul,
      'th' => _Script.thai,
      'hi' ||
      'bn' ||
      'mr' ||
      'ta' ||
      'te' ||
      'gu' ||
      'kn' ||
      'ml' ||
      'pa' => _Script.indic,
      _ => _Script.latin,
    };

_Script? _scriptOfRune(int r) {
  if (r >= 0x41 && r <= 0x5A || r >= 0x61 && r <= 0x7A) return _Script.latin;
  if (r >= 0xC0 && r <= 0x24F) return _Script.latin;
  if (r >= 0x0621 && r <= 0x064A || r >= 0x066E && r <= 0x06FF) {
    return _Script.arabic;
  }
  if (r >= 0x05D0 && r <= 0x05EA) return _Script.hebrew;
  if (r >= 0x0400 && r <= 0x04FF) return _Script.cyrillic;
  if (r >= 0x0370 && r <= 0x03FF) return _Script.greek;
  if (r >= 0x3040 && r <= 0x30FF || r >= 0x4E00 && r <= 0x9FFF) {
    return _Script.cjk;
  }
  if (r >= 0xAC00 && r <= 0xD7AF) return _Script.hangul;
  if (r >= 0x0E00 && r <= 0x0E7F) return _Script.thai;
  if (r >= 0x0900 && r <= 0x0DFF) return _Script.indic;
  return null;
}
