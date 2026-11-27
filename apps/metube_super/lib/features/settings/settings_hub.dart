import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/subtitles.dart';
import 'search/settings_index.dart';
import 'search/settings_search_view.dart';
import 'settings_page.dart';
import 'settings_sections.dart';
import 'widgets/server_status_card.dart';

/// **Settings in two panes** on a tablet held sideways (2026-10-10): the
/// rows of the phone's home page on one side, the chosen section open on
/// the other, the way Android's own settings read on a tablet.
class SettingsHub extends ConsumerWidget {
  const SettingsHub({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.query,
    required this.onQuery,
    required this.onOpen,
  });

  final SettingsPane selected;
  final ValueChanged<SettingsPane> onSelect;

  /// The search at the head of the list; while it holds a word its
  /// results take the list's place, and a setting found opens beside it.
  final String query;
  final ValueChanged<String> onQuery;
  final ValueChanged<SuperSetting> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      SizedBox(
        width: MTBreakpoint.sidePanel,
        child: Scaffold(
          appBar: AppBar(title: Text(context.mtl.settings)),
          body: ListenableBuilder(
            listenable: ref.watch(subtitlePrefsProvider).shown,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(
                MTSpace.md,
                0,
                MTSpace.md,
                MTSpace.xl,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: MTSpace.sm),
                  child: MTQuerySearchField(
                    hint: context.mtl.settingsSearchHint,
                    query: query,
                    onChanged: onQuery,
                  ),
                ),
                if (query.trim().isNotEmpty)
                  SettingsSearchResults(
                    query: query,
                    onOpen: onOpen,
                    onSuggest: onQuery,
                  )
                else ...[
                  const ServerStatusCard(),
                  for (final (title, entries, :trailing) in settingsGroups(
                    context,
                    ref,
                  ))
                    MTSettingsGroup(
                      title: title,
                      trailing: trailing,
                      divided: false,
                      rows: [
                        for (final e in entries)
                          MTSettingsRow(
                            icon: e.icon,
                            title: e.title,
                            value: e.value,
                            selected: e.pane == selected,
                            chevron: false,
                            onTap: () => onSelect(e.pane),
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
      VerticalDivider(
        width: 1,
        thickness: 1,
        color: MTThemeX.of(context).palette.line,
      ),
      Expanded(
        child: KeyedSubtree(
          key: ValueKey(selected),
          child: SettingsPage(selected),
        ),
      ),
    ],
  );
}
