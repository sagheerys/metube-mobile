import 'package:mt_ui/mt_ui.dart';

/// The shell's three places, in the bottom bar on a phone and in the rail
/// on a tablet: each an outline, filled where you are, so the place you
/// are in reads at a glance and not by the pill alone.
///
/// [newVersion] is the version on offer: it keeps a dot on Settings
/// until that version is installed or skipped.
List<MTNavItem> shellNavItems(MTLocalizations l10n, {String? newVersion}) => [
  MTNavItem(
    icon: MTIcons.downloadOutline,
    selectedIcon: MTIcons.download,
    label: l10n.navMyDownloads,
  ),
  MTNavItem(
    icon: MTIcons.queue,
    selectedIcon: MTIcons.queueFill,
    label: l10n.navPlaylists,
  ),
  MTNavItem(
    icon: MTIcons.settings,
    selectedIcon: MTIcons.settingsFill,
    label: l10n.navSettings,
    dot: newVersion == null ? null : l10n.updateVersionAvailable(newVersion),
  ),
];
