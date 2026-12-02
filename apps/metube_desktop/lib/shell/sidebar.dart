import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart' show SavedPlaylist;
import 'package:mt_ui/mt_ui.dart';

import '../data/saved_searches.dart';
import '../data/update_data.dart';
import '../features/folders/folder_tree.dart';
import '../router.dart';
import 'server_line.dart';
import 'shell_metrics.dart';
import 'sidebar_items.dart';

/// The sidebar: adding a link on top, the places, then settings at the
/// foot. 240 wide with labels, or 72 with icons alone and the labels in
/// tooltips.
class EmberSidebar extends StatelessWidget {
  const EmberSidebar({
    super.key,
    required this.narrow,
    required this.current,
    required this.onGo,
    this.onAdd,
    this.pinned = const [],
    this.currentList,
    this.folders = const [],
    this.currentFolder,
    this.onFolder,
    this.searches = const [],
    this.onSavedSearch,
    this.onSavedSearchMenu,
  });

  /// The saved searches, each opening the palette on its query. There is
  /// no "Search" place above them: the title bar's search box and Ctrl+K
  /// are the search, and a third way into the same palette only made the
  /// sidebar longer.
  final List<SavedSearch> searches;
  final ValueChanged<SavedSearch>? onSavedSearch;
  final void Function(SavedSearch search, Offset at)? onSavedSearchMenu;

  final bool narrow;
  final EmberPlace current;
  final ValueChanged<String> onGo;

  /// null until the add dialog exists; the button stays, dimmed.
  final VoidCallback? onAdd;

  /// The pinned lists, under "Playlists", each a place of its own.
  final List<SavedPlaylist> pinned;

  /// The id of the list whose page is open, if one is.
  final String? currentList;

  /// The server folders the library's clips sit in, unfolded along the
  /// chosen one; a click filters the library by it.
  final List<SidebarFolder> folders;

  /// The folder the library is filtered by, when the library is on show.
  final String? currentFolder;
  final ValueChanged<String>? onFolder;

  /// The places' width inside the wide sidebar's padding.
  static const _wideInside = EmberShellSize.sidebarWide - 2 * _pad;
  static const _pad = MTSpace.md;

  /// The hairline at its edge, which the container keeps out of the places
  /// too, and a little more for rounding.
  static const _border = 2.0;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return AnimatedContainer(
      duration: mtMotionDuration(context, MTMotion.medium),
      curve: MTMotion.ease,
      width: narrow ? EmberShellSize.sidebarNarrow : EmberShellSize.sidebarWide,
      decoration: BoxDecoration(
        color: p.bg,
        border: BorderDirectional(
          end: BorderSide(color: p.line, width: MTThemeX.of(context).hairline),
        ),
      ),
      padding: const EdgeInsets.all(_pad),
      // Widening, the places keep their narrow form until the sidebar has
      // room for their names: laid out wide in a width still growing, a
      // line with a count ran over its end (the window's own resizing
      // widens it too).
      child: LayoutBuilder(
        builder: (context, box) =>
            _places(context, narrow || box.maxWidth < _wideInside - _border),
      ),
    );
  }

  Widget _places(BuildContext context, bool narrow) {
    final l = context.mtl;
    final onPinned = pinned.any((list) => list.id == currentList);
    Widget item(
      EmberPlace place,
      MTIconData icon,
      MTIconData filled,
      String label,
      String to, {
      String? dot,
    }) => SidebarItem(
      icon: icon,
      selectedIcon: filled,
      label: label,
      narrow: narrow,
      selected: current == place && !onPinned,
      onTap: () => onGo(to),
      dot: dot,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SidebarAddButton(narrow: narrow, label: l.addLinkFab, onTap: onAdd),
        const SizedBox(height: MTSpace.lg),
        // The places scroll, so pinned lists never push settings off a
        // short window.
        Expanded(
          child: ListView(
            children: [
              item(
                EmberPlace.library,
                MTIcons.library,
                MTIcons.libraryFill,
                l.navLibrary,
                EmberRoutes.library,
              ),
              item(
                EmberPlace.favorites,
                MTIcons.favorite,
                MTIcons.favoriteOn,
                l.favorites,
                EmberRoutes.favorites,
              ),
              item(
                EmberPlace.offline,
                MTIcons.offline,
                MTIcons.offlineFill,
                l.filterOffline,
                EmberRoutes.offline,
              ),
              for (final search in searches)
                SidebarItem(
                  key: ValueKey('search-${search.id}'),
                  icon: MTIcons.search,
                  label: search.name,
                  narrow: narrow,
                  selected: false,
                  onTap: () => onSavedSearch?.call(search),
                  onMenu: onSavedSearchMenu == null
                      ? null
                      : (at) => onSavedSearchMenu!(search, at),
                ),
              const SizedBox(height: MTSpace.lg),
              item(
                EmberPlace.playlists,
                MTIcons.queue,
                MTIcons.queueFill,
                l.navPlaylists,
                EmberRoutes.playlists,
              ),
              for (final list in pinned)
                SidebarItem(
                  key: ValueKey('pinned-${list.id}'),
                  icon: MTIcons.queue,
                  selectedIcon: MTIcons.queueFill,
                  label: list.name,
                  narrow: narrow,
                  indent: true,
                  selected: list.id == currentList,
                  onTap: () => onGo(EmberRoutes.playlist(list.id)),
                ),
              item(
                EmberPlace.channels,
                MTIcons.subscriptions,
                MTIcons.subscriptionsFill,
                l.desktopChannels,
                EmberRoutes.channels,
              ),
              if (folders.isNotEmpty && onFolder != null) ...[
                const SizedBox(height: MTSpace.lg),
                for (final folder in folders)
                  // Narrow, only the top level: icons alone cannot show
                  // nesting.
                  if (!narrow || folder.depth == 0)
                    SidebarItem(
                      key: ValueKey('folder-${folder.path}'),
                      icon: MTIcons.folder,
                      selectedIcon: MTIcons.folderFill,
                      label: mtName(folder.path.split('/').last),
                      trailing: '${folder.count}',
                      narrow: narrow,
                      depth: folder.depth,
                      selected: folder.path == currentFolder,
                      onTap: () => onFolder!(folder.path),
                    ),
              ],
            ],
          ),
        ),
        SidebarServerLine(narrow: narrow),
        // Its toggle is in the title bar, above it. A dot while an update
        // waits to be installed or skipped: the notice at start says so for
        // ten seconds, and not at all to a window that was away.
        Consumer(
          builder: (context, ref, _) {
            final release = ref.watch(updateProvider).release;
            return item(
              EmberPlace.settings,
              MTIcons.settings,
              MTIcons.settingsFill,
              l.navSettings,
              EmberRoutes.settings,
              dot: release == null
                  ? null
                  : l.updateVersionAvailable(release.version.toString()),
            );
          },
        ),
      ],
    );
  }
}
