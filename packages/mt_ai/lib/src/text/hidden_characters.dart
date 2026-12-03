/// Characters that change how text reads without being seen: direction
/// overrides and isolates, zero-width marks, the byte-order mark, the soft
/// hyphen, and control characters other than line breaks and tabs. Text a
/// model or an assistant wrote is untrusted; with these, a tag or a summary
/// could read as something else, or a link could hide where it goes.
///
/// Kept apart from the provider code so the companion, which must not
/// reach that code, strips the same set from the names it is sent.
final RegExp hiddenCharacters = RegExp(
  '[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F'
  '\u00AD\u061C\u200B-\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]',
);
