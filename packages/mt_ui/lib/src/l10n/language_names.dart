/// **Every language named in itself**, never translated.
///
/// The language picker shows Arabic and English the way their own
/// speakers write them, so someone who cannot read the current interface
/// language can still find theirs. That is why these names **stay out of
/// the arb files**: translating them into every other language costs
/// translators effort and helps nobody.
///
/// **Adding a language later is two lines**: an `app_xx.arb` file and one
/// line here. Forget the line and the language code shows instead of the
/// name. Nothing crashes, and `arb_parity_test` catches it.
const Map<String, String> mtLanguageNames = {'ar': 'العربية', 'en': 'English'};

/// The language name, or its code in capitals if it is not one the app
/// is translated into: a transcript can be in any language a clip is
/// spoken in.
String mtLanguageName(String code) =>
    mtLanguageNames[code] ?? code.toUpperCase();

/// The languages a transcript can be translated into, each named in
/// itself, as [mtLanguageNames] are: a list of thirty an interface in two
/// languages cannot translate, and should not need to.
const Map<String, String> mtSpokenLanguageNames = {
  'ar': 'العربية',
  'en': 'English',
  'fr': 'Français',
  'de': 'Deutsch',
  'es': 'Español',
  'pt': 'Português',
  'it': 'Italiano',
  'tr': 'Türkçe',
  'fa': 'فارسی',
  'ur': 'اردو',
  'hi': 'हिन्दी',
  'id': 'Bahasa Indonesia',
  'ms': 'Bahasa Melayu',
  'ru': 'Русский',
  'uk': 'Українська',
  'pl': 'Polski',
  'nl': 'Nederlands',
  'sv': 'Svenska',
  'he': 'עברית',
  'zh': '中文',
  'ja': '日本語',
  'ko': '한국어',
  'vi': 'Tiếng Việt',
  'th': 'ไทย',
  'bn': 'বাংলা',
  'el': 'Ελληνικά',
  'cs': 'Čeština',
  'ro': 'Română',
  'hu': 'Magyar',
  'sw': 'Kiswahili',
};

/// [code]'s name in itself, for a transcript in any language: the
/// interface's own names first, then the wider list, else the code.
String mtSpokenLanguageName(String code) =>
    mtLanguageNames[code] ?? mtSpokenLanguageNames[code] ?? code.toUpperCase();
