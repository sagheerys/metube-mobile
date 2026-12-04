import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

/// One line of the small print at the foot of the link page: what the
/// link keeps private, and the risks it cannot remove.
class LinkFootLine extends StatelessWidget {
  const LinkFootLine({super.key, required this.icon, required this.text});

  final MTIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MTIcon(icon, size: 14, color: p.ink3),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: p.ink3),
            ),
          ),
        ],
      ),
    );
  }
}
