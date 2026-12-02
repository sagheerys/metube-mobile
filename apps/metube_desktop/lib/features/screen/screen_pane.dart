import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/screen/screen_data.dart';
import '../settings/assistant/assistant_pane.dart'
    show LinkBanner, LinkHeading, LinkRowLayout;
import '../settings/simple_panes.dart';

/// Windows' own language settings, where a reading language is added.
/// A fixed address the app names itself: [openWebLink] refuses settings
/// pages on purpose, because a link from the server must never open one.
final _languageSettings = Uri.parse('ms-settings:regionlanguage');

Future<void> openLanguageSettings() =>
    launchUrl(_languageSettings, mode: LaunchMode.externalApplication);

/// "On-screen text": reading what a clip shows, on request, with Windows'
/// own reader. Nothing to download; the page says which reading languages
/// Windows has, since one that is missing reads nothing.
class ScreenPane extends ConsumerWidget {
  const ScreenPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final on = ref.watch(screenOnProvider);
    final installed = ref.watch(screenLanguagesProvider).valueOrNull;
    // Only to someone who reads Arabic: to anyone else a missing Arabic
    // reader is no loss, and the warning read as the app being for
    // somebody else.
    final readsArabic =
        Localizations.localeOf(context).languageCode == 'ar' ||
        View.of(context).platformDispatcher.locales
            .any((l) => l.languageCode == 'ar');
    final arabicMissing =
        on && readsArabic && installed != null && !installed.contains('ar');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Said when it is turned on, not after a first clip reads nothing.
        if (arabicMissing)
          LinkBanner(
            message: l.desktopScreenArabicMissing,
            action: l.desktopScreenAddLanguage,
            icon: MTIcons.external,
            onAction: () => unawaited(openLanguageSettings()),
          ),
        Text(
          l.desktopScreenHint,
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        SwitchLine(
          title: l.desktopScreenSwitch,
          searchId: 'screen.on',
          hint: on ? l.desktopScreenSwitchOn : l.desktopScreenSwitchOff,
          value: on,
          onChanged: (value) =>
              unawaited(ref.read(screenOnProvider.notifier).set(value)),
        ),
        if (on) ...[
          const SizedBox(height: MTSpace.lg),
          LinkHeading(l.desktopScreenLanguages, searchId: 'screen.langs'),
          const SizedBox(height: MTSpace.xs),
          for (final code in screenReadLanguages)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: MTSpace.xs),
              child: LinkRowLayout(
                action: Text(
                  installed == null
                      ? ''
                      : installed.contains(code)
                      ? l.desktopScreenInstalled
                      : l.desktopScreenMissing,
                  style: text.labelMedium?.copyWith(
                    color: installed?.contains(code) ?? true ? p.ink2 : p.err,
                  ),
                ),
                children: [
                  Expanded(
                    child: Text(
                      mtLanguageName(code),
                      style: text.bodyMedium?.copyWith(color: p.ink),
                    ),
                  ),
                ],
              ),
            ),
          // Under the list rather than beside its heading, where a long
          // label at a large text size has no room.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MTLinkButton(
              label: l.desktopScreenAddLanguage,
              icon: MTIcons.external,
              onPressed: () => unawaited(openLanguageSettings()),
            ),
          ),
          const SizedBox(height: MTSpace.lg),
          Divider(height: 1, color: p.line),
          const SizedBox(height: MTSpace.md),
          for (final note in [l.desktopScreenNote, l.desktopScreenLimits])
            Padding(
              padding: const EdgeInsets.only(bottom: MTSpace.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MTIcon(MTIcons.info, size: 14, color: p.ink3),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    child: Text(
                      note,
                      style: text.labelSmall?.copyWith(color: p.ink3),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
