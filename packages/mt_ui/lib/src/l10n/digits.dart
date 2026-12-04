/// **Arabic-Indic digits written as the rest of the app writes them.**
/// Flutter's Arabic dates and times come in Arabic-Indic digits, while every
/// count, size and time the app writes itself uses Western ones; a page holding
/// both reads as two apps.
String mtWesternDigits(String text) => text.replaceAllMapped(
  RegExp('[٠-٩]'),
  (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
);
