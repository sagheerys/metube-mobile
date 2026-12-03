import 'package:flutter/services.dart';

/// **A secret taken from the clipboard, and taken off it again.**
///
/// A key copied from a provider's page stays on the clipboard after it is
/// pasted, where the next app in front, a clipboard history or a careless
/// paste into a chat can read it. So the paste is always the user's own
/// tap, never a look the app takes by itself, and once the key is saved
/// the clipboard is emptied if it still holds that very key.
///
/// Nothing here is logged, and the text is handed back to the caller only.
abstract final class MTSecretClipboard {
  /// The longest text taken for a key. Real keys are far shorter; a
  /// page of text copied by mistake is not offered to the key field.
  static const maxLength = 512;

  /// What the clipboard holds, when it can be a key: one unbroken run of
  /// characters, with quotes around it, a leading `Bearer` and the space
  /// around it dropped, as the key field drops them. A key copied from a
  /// code sample comes in quotes, and the saved key must still be found
  /// on the clipboard to be cleared from it.
  /// Null when the clipboard is empty or holds something else.
  static Future<String?> read() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return clean(data?.text);
  }

  /// [text] as a key, or null when it cannot be one.
  static String? clean(String? text) {
    if (text == null) return null;
    var key = text.trim();
    if (key.length >= 2 &&
        (key.startsWith('"') && key.endsWith('"') ||
            key.startsWith("'") && key.endsWith("'"))) {
      key = key.substring(1, key.length - 1).trim();
    }
    if (key.toLowerCase().startsWith('bearer ')) key = key.substring(7).trim();
    if (key.isEmpty || key.length > maxLength) return null;
    if (key.contains(RegExp(r'\s'))) return null;
    return key;
  }

  /// Empties the clipboard if it still holds [secret]; true when it did.
  /// Anything else the user copied since is theirs and is left alone.
  ///
  /// Never throws: it runs after a key is saved, and a clipboard that
  /// cannot be reached must not turn a saved key into a failure.
  static Future<bool> clearIfHolds(String secret) async {
    if (secret.isEmpty) return false;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (clean(data?.text) != secret) return false;
      await Clipboard.setData(const ClipboardData(text: ''));
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
