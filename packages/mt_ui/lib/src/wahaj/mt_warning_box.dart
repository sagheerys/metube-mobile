import 'package:flutter/material.dart';

import '../icons/mt_icon.dart';
import '../icons/mt_icons.dart';
import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';
import '../widgets/mt_desktop_app.dart';
import 'mt_link_button.dart';

/// A warning that stays where it is said, in the action colour's soft
/// tint: something the user should know before going on, with the one
/// thing that mends it beside the sentence. Not an error; a notice that
/// leaves on its own says what already happened.
class MTWarningBox extends StatelessWidget {
  const MTWarningBox({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final corners = MTDesktopApp.isDesktop(context)
        ? MTCorners.desktop
        : MTCorners.mobile;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(corners.card),
        border: Border.all(color: p.accent.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(MTSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MTIcon(MTIcons.alert, size: 16, color: p.accent),
            const SizedBox(width: MTSpace.sm),
            // The action under the sentence, not beside it: beside, a small
            // phone with large text has no room left for either.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: p.ink),
                  ),
                  if (actionLabel != null) ...[
                    const SizedBox(height: MTSpace.xs),
                    MTLinkButton(label: actionLabel!, onPressed: onAction),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
