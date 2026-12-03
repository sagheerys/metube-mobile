import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import 'discover_lines.dart';

/// **"Discover MeTube Super"**: every feature a line each, opened only
/// when asked for (from About), so it can never get in anyone's way.
///
/// A feature with a page of its own offers "Try it", which closes this
/// screen and opens that page; one that lives on a clip is only described.
class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  /// Opens the screen above whatever is showing.
  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const DiscoverScreen()));

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.mobileDiscover)),
      body: MTReadableWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            MTSpace.pagePad,
            MTSpace.sm,
            MTSpace.pagePad,
            MTSpace.xxl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Text(
              l.mobileDiscoverHint,
              style: text.bodyMedium?.copyWith(color: p.ink2),
            ),
            for (final (group, lines) in discoverGroups(l)) ...[
              const SizedBox(height: MTSpace.lg),
              MTSectionHeader(title: group),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: MTSpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(line.title, style: text.titleSmall),
                      const SizedBox(height: MTSpace.xxs),
                      Text(
                        line.line,
                        style: text.bodySmall?.copyWith(color: p.ink2),
                      ),
                      // Under the line, not beside it: beside, a long
                      // line at a large text size left the link no room.
                      if (line.route case final route?)
                        MTLinkButton(
                          label: l.desktopDiscoverTry,
                          onPressed: () {
                            // Taken before this screen is gone.
                            final router = GoRouter.of(context);
                            Navigator.of(context).pop();
                            router.go(route);
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
