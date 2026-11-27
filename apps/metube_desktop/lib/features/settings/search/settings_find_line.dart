import 'package:flutter/material.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../../shell/key_cap.dart';
import '../../palette/palette_entry.dart';

/// "Find any setting · Ctrl+K", at the head of the list of sections: the
/// palette is the one search, and finds each setting by name; this line is
/// the way to it for someone who does not know the shortcut.
class SettingsFindLine extends StatelessWidget {
  const SettingsFindLine({super.key});

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final corner = BorderRadius.circular(MTCorners.desktop.chip);
    return Padding(
      padding: const EdgeInsets.only(bottom: MTSpace.xs),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: corner,
          side: BorderSide(
            color: p.line2,
            width: MTThemeX.of(context).hairline,
          ),
        ),
        child: InkWell(
          borderRadius: corner,
          onTap: () => PaletteShortcut.open(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MTSpace.sm,
              vertical: MTSpace.xs + 2,
            ),
            child: Row(
              children: [
                MTIcon(MTIcons.search, size: MTSpace.md, color: p.ink3),
                const SizedBox(width: MTSpace.xs),
                Expanded(
                  child: Text(
                    context.mtl.desktopSettingsFind,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(color: p.ink3),
                  ),
                ),
                const SizedBox(width: MTSpace.xs),
                const KeyCap(label: 'Ctrl K'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
