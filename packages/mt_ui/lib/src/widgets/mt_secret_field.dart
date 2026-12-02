import 'package:flutter/material.dart';

import '../icons/mt_icon.dart';
import '../icons/mt_icons.dart';
import '../l10n/generated/mt_localizations.dart';
import 'mt_secret_clipboard.dart';

/// **A field for a secret** (an API key): masked, never suggested or
/// learnt by the keyboard, and never copied back out.
///
/// Its paste button is the one way the app reads the clipboard for a key,
/// and only when tapped: a key is long and typed wrong by hand, but the
/// clipboard may hold a password meant for somewhere else, so the app
/// does not look by itself. Text that cannot be a key (several words, a
/// page of text) is not put in the field; the field says so instead.
class MTSecretField extends StatefulWidget {
  const MTSecretField({
    super.key,
    required this.controller,
    this.hint,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? hint;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<MTSecretField> createState() => _MTSecretFieldState();
}

class _MTSecretFieldState extends State<MTSecretField> {
  /// The last paste found nothing that could be a key.
  bool _nothing = false;

  Future<void> _paste() async {
    final key = await MTSecretClipboard.read();
    if (!mounted) return;
    setState(() => _nothing = key == null);
    if (key == null) return;
    widget.controller.text = key;
    widget.onChanged?.call(key);
  }

  @override
  Widget build(BuildContext context) {
    final l = MTLocalizations.of(context);
    return TextField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      keyboardType: TextInputType.visiblePassword,
      // No copying the key back out of the field.
      contextMenuBuilder: (context, state) => const SizedBox.shrink(),
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        hintText: widget.hint,
        helperText: _nothing ? l.aiKeyPasteNothing : null,
        suffixIcon: IconButton(
          tooltip: l.aiKeyPaste,
          onPressed: _paste,
          icon: const MTIcon(MTIcons.paste, size: 20),
        ),
      ),
      onSubmitted: widget.onSubmitted,
      onChanged: (value) {
        if (_nothing) setState(() => _nothing = false);
        widget.onChanged?.call(value);
      },
    );
  }
}
