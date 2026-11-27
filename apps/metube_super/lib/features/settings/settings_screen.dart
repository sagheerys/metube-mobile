import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../transcripts/subtitles.dart';
import 'search/settings_index.dart';
import 'search/settings_search_view.dart';
import 'search/settings_state.dart';
import 'settings_hub.dart';
import 'settings_sections.dart';
import 'widgets/server_status_card.dart';

/// **The settings home** (approved mock-up, 2026-10-14): the server card,
/// then three short groups whose rows show each setting as it stands, each
/// opening its own page. It used to be one long page that grew with every
/// feature. On a tablet held sideways the same rows open in two panes
/// ([SettingsHub]).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /// Kept here, above both shapes, so turning the tablet does not lose the
  /// open section.
  SettingsPane _pane = SettingsPane.server;

  /// What the search holds, kept here too: going back from a setting found
  /// shows the same results, and turning the tablet keeps them.
  String _query = '';

  /// Opens the page of a setting found, which lights it once built: at its
  /// address on a phone, in the pane beside the list on a tablet.
  void _open(SuperSetting setting) {
    MTSettingFlash.request(setting.entry.openId);
    if (!MTAdaptiveScaffold.hasEndPane(context)) {
      context.go(settingRoute(setting));
      return;
    }
    if (setting.page case final page? when setting.entry.hidden == null) {
      SettingsSubPage.request(page);
    }
    if (setting.pane case final pane?) setState(() => _pane = pane);
  }

  @override
  Widget build(BuildContext context) {
    if (MTAdaptiveScaffold.hasEndPane(context)) {
      return SettingsHub(
        selected: _pane,
        onSelect: (pane) => setState(() => _pane = pane),
        query: _query,
        onQuery: (q) => setState(() => _query = q),
        onOpen: _open,
      );
    }
    final l10n = context.mtl;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: MTReadableWidth(
        // The subtitles switch is a plain notifier, not a provider, so the
        // transcripts row listens to it here.
        child: ListenableBuilder(
          listenable: ref.watch(subtitlePrefsProvider).shown,
          builder: (context, _) => ListView(
            // Neither the mini player nor the add button shows on this tab,
            // so the list ends just past its last card; the system's own bar
            // is added where no bottom bar takes it (an upright tablet).
            padding: EdgeInsets.fromLTRB(
              MTSpace.pagePad,
              0,
              MTSpace.pagePad,
              MTSpace.xl + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: MTSpace.sm),
                child: MTQuerySearchField(
                  hint: l10n.settingsSearchHint,
                  query: _query,
                  onChanged: (q) => setState(() => _query = q),
                ),
              ),
              if (_query.trim().isNotEmpty)
                SettingsSearchResults(
                  query: _query,
                  onOpen: _open,
                  onSuggest: (word) => setState(() => _query = word),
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
                    rows: [
                      for (final e in entries)
                        MTSettingsRow(
                          icon: e.icon,
                          title: e.title,
                          value: e.value,
                          onTap: () => context.go(e.pane.route),
                        ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
