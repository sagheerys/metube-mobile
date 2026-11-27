import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../settings/search/settings_state.dart';
import '../settings/settings_sections.dart';
import '../settings/widgets/help_button.dart';
import 'manage/manage_screen.dart';
import 'transcripts_section.dart';

/// "Transcripts" in the settings, and the page it opens to manage them:
/// pushed on a phone, in this page's place beside the list on a tablet,
/// with an arrow back, as the provider's own pages open.
class TranscriptsPage extends StatefulWidget {
  const TranscriptsPage({super.key});

  @override
  State<TranscriptsPage> createState() => _TranscriptsPageState();
}

class _TranscriptsPageState extends State<TranscriptsPage> {
  bool _manage = false;

  @override
  void initState() {
    super.initState();
    SettingsSubPage.wanted.addListener(_asked);
    WidgetsBinding.instance.addPostFrameCallback((_) => _asked());
  }

  @override
  void dispose() {
    SettingsSubPage.wanted.removeListener(_asked);
    super.dispose();
  }

  /// A search on a tablet asked for the page that manages transcripts.
  void _asked() {
    if (mounted && SettingsSubPage.take('manage')) {
      setState(() => _manage = true);
    }
  }

  void _open() {
    if (MTAdaptiveScaffold.hasEndPane(context)) {
      setState(() => _manage = true);
    } else {
      context.go('${SettingsPane.transcripts.route}/manage');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_manage) {
      return TranscriptsManageScreen(
        onBack: () => setState(() => _manage = false),
      );
    }
    final l10n = context.mtl;
    // What the switch's one line cannot say: YouTube only, kept on this
    // phone and not in the backup, and how to move them.
    return MTSettingsPage(
      title: l10n.settingsTranscripts,
      actions: [
        HelpButton(title: l10n.settingsTranscripts, body: l10n.transcriptsHelp),
      ],
      child: TranscriptsSection(onManage: _open),
    );
  }
}
