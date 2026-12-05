import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/update_data.dart';
import '../../identity.dart';
import '../../shell/ember_mark.dart';
import '../discover/discover_dialog.dart';
import 'simple_panes.dart';
import 'whats_new.dart';
import '../../shell/folded_text.dart';

/// About: the version, the project and its licence, what it is
/// built on, and the disclaimer. GPL-3.0 expects the copyright notice and
/// the absence of warranty to be found **inside the program**, not in the
/// repository alone.
class AboutPane extends ConsumerWidget {
  const AboutPane({super.key});

  static const _repo = 'https://github.com/sagheerys/metube-mobile';
  static const _metube = 'https://github.com/alexta69/metube';
  static const _ytdlp = 'https://github.com/yt-dlp/yt-dlp';

  static const _markSize = 56.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final version = ref.watch(installedVersionProvider).valueOrNull;
    Widget link(String title, String shown, String url, {String? hint}) =>
        SettingLine(
          title: title,
          searchId: SettingLine.unlisted,
          hint: hint,
          trailing: MTLinkButton(
            label: shown,
            icon: MTIcons.external,
            onPressed: () => unawaited(
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
          ),
        );
    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(top: MTSpace.lg, bottom: MTSpace.xxs),
      child: Text(title, style: text.titleSmall?.copyWith(color: p.ink)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The app's mark beside its name, as on its icon.
        Row(
          children: [
            const EmberMark(size: _markSize),
            const SizedBox(width: MTSpace.md),
            Expanded(
              child: SettingLine(
                title: EmberIdentity.displayName,
                searchId: 'about.main',
                // Without the build number: "+1" is the build tool's counter
                // and means nothing to the reader.
                value: version == null ? null : '${l.version} $version',
                hint: '${l.copyright} · ${l.licensedUnder}',
                trailing: MTLinkButton(
                  label: l.whatsNewThisVersion,
                  onPressed: () => unawaited(showWhatsNewNow(context, ref)),
                ),
              ),
            ),
          ],
        ),
        SettingLine(
          title: l.desktopDiscover,
          searchId: 'about.discover',
          hint: l.desktopDiscoverHint,
          trailing: MTLinkButton(
            label: l.desktopDiscoverShow,
            onPressed: () => unawaited(showDiscoverDialog(context)),
          ),
        ),
        // The project, not a person: the app is what users meet, and a
        // name on a downloader's About page invites mail it should not
        // have to answer (owner's decision 2026-12-05).
        heading(l.aboutProject),
        link(l.aboutOpenSource, 'sagheerys/metube-mobile', _repo),
        link(
          l.aboutDiscuss,
          'metube-mobile/discussions',
          '$_repo/discussions',
          hint: l.aboutDiscussHint,
        ),
        link(l.reportBug, 'metube-mobile/issues', '$_repo/issues'),
        SettingLine(
          title: l.licenses,
          searchId: 'about.licenses',
          trailing: MTLinkButton(
            label: l.licenses,
            onPressed: () => showLicensePage(
              context: context,
              applicationName: EmberIdentity.displayName,
              applicationVersion: version,
              // The licences page lists the packages alone; the app's own
              // licence is passed here, or it would appear nowhere.
              applicationLegalese: '${l.copyright}\n${l.licensedUnder}',
            ),
          ),
        ),
        heading(l.builtWith),
        link('MeTube', 'alexta69/metube', _metube, hint: l.metubeCredit),
        link('yt-dlp', 'yt-dlp/yt-dlp', _ytdlp, hint: l.ytdlpCredit),
        heading(l.disclaimer),
        // The disclaimer of affiliation first: the name says what the app
        // connects to, not who made it.
        Text(
          l.notAffiliated,
          style: text.bodySmall?.copyWith(
            color: p.ink2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: MTSpace.xs),
        FoldedText(
          l.disclaimerText,
          style: text.bodySmall?.copyWith(color: p.ink2),
        ),
      ],
    );
  }
}
