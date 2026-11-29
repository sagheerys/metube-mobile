import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

import '../library/library_providers.dart';
import 'ask_data.dart';
import 'ask_library_screen.dart';

/// "Ask your library about this", after everything the library's search
/// found for free: it costs, so it comes last, its cost under it. It
/// opens the question's own page, which sends nothing before its button.
class AskLibrarySliver extends ConsumerWidget {
  const AskLibrarySliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(libraryViewProvider.select((o) => o.query)).trim();
    if (query.isEmpty || !ref.watch(askOfferedProvider)) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final limits =
        (ref.watch(askSettingsProvider).valueOrNull ?? const AskSettings())
            .limits;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        MTSpace.pagePad,
        MTSpace.md,
        MTSpace.pagePad,
        0,
      ),
      sliver: SliverToBoxAdapter(
        child: Material(
          color: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MTRadius.card),
            side: BorderSide(color: p.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: MTIcon(MTIcons.help, color: p.ink2),
            title: Text(l.askLibraryRow),
            subtitle: Text(l.askAbout(askAboutThousands(limits))),
            trailing: MTIcon(
              MTIcons.forward,
              matchTextDirection: true,
              size: 18,
              color: p.ink3,
            ),
            // Over the whole app, as the reading page is: inside the
            // library's frame, "Add link" floated over the page's button.
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                builder: (_) => AskLibraryScreen(question: query),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
