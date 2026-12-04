import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mt_ui/mt_ui.dart';

import '../../router.dart';
import 'palette_model.dart';
import 'palette_open.dart';

/// What one row of the palette does: [run], after the palette closes
/// unless it [stays] (a saved search fills the field instead); a row that
/// opens a [page] hands it the focus once the palette is gone.
typedef PaletteAct = ({VoidCallback run, bool page, bool stays});

/// Every row Enter can open, in the order they are drawn: the searches
/// kept, the settings found, the titles (or the clips played last), the
/// moments said, the summaries and names found, the commands, saving the
/// search, then asking the library, which costs and so comes last.
List<PaletteAct> paletteActs(
  PaletteResults r, {
  required WidgetRef ref,
  required GoRouter router,
  required ValueChanged<String> ask,
  required VoidCallback save,
  VoidCallback? askLibrary,
}) => [
  for (final search in r.saved)
    (run: () => ask(search.query), page: false, stays: true),
  // The setting lights once its page is built.
  for (final (:hit, :pane) in r.settings)
    (
      run: () {
        MTSettingFlash.request(hit.entry.openId);
        router.go(pane.route);
      },
      page: true,
      stays: false,
    ),
  for (final item in r.titles)
    (
      run: () => router.go(EmberRoutes.item(item.canonicalUrl)),
      page: true,
      stays: false,
    ),
  for (final match in r.said)
    (
      run: () =>
          unawaited(playFromMoment(ref, router, match.item, match.hit.start)),
      page: true,
      stays: false,
    ),
  for (final (:item, :hit) in r.summaries)
    (
      run: () => unawaited(openFound(ref, router, item, hit.at)),
      page: true,
      stays: false,
    ),
  for (final (:item, :at, mention: _) in r.mentions)
    (
      run: () => unawaited(openFound(ref, router, item, at)),
      page: true,
      stays: false,
    ),
  for (final command in r.commands)
    (run: command.run, page: false, stays: false),
  if (r.canSave) (run: save, page: false, stays: false),
  // The words become the question; Enter then asks it.
  if (askLibrary != null) (run: askLibrary, page: false, stays: true),
];
