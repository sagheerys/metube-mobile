import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metube_desktop/data/ai/privacy_data.dart';
import 'package:metube_desktop/features/library/library_page.dart';
import 'package:metube_desktop/router.dart';
import 'package:metube_desktop/shell/ui_zoom.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/mt_media.dart' show PlaybackPositionStore;

import 'desktop_matrix.dart';
import 'support/shell_harness.dart';
import 'support/stats_ai_fixtures.dart';

// The statistics page in its three states through the window matrix, with
// the longest words it shows: long titles and tags in both scripts, every
// row of the AI column, and a translation into many languages.

const _english =
    'Homelab Hour - Ep. 12: snapshots, replication and why a second box '
    'in another room is the only backup that counts';
const _arabic =
    'ساعة المختبر المنزلي - الحلقة 12: اللقطات والنسخ المتماثل ولماذا لا '
    'تُعدّ نسخة احتياطية إلا تلك التي في جهاز آخر';
const _longTag = 'A tag someone wrote as a whole sentence about woodwork';
const _arabicTag = 'وسم طويل كتبه أحدهم جملةً كاملة عن النجارة والخشب';

final _library = [
  statsClip(statsA, title: _english, tags: [_longTag, 'Coffee']),
  statsClip(statsB, title: _arabic, tags: [_arabicTag, 'Coffee']),
  statsClip(statsC, title: _english, tags: ['Travel']),
  statsClip(statsD, title: _arabic),
];

enum _Ai { on, none, off }

List<Override> _overrides(_Ai mode) => switch (mode) {
  _Ai.none => const [],
  _Ai.on => statsWithAi(
    StatsPlans(),
    translations: {
      statsUrl(statsA): ['ar', 'es', 'fr', 'de'],
      statsUrl(statsB): ['en', 'tr', 'ja'],
    },
    autoTags: {
      statsUrl(statsC): ['Woodwork and furniture making at home', 'نجارة'],
      statsUrl(statsD): ['Woodwork and furniture making at home'],
    },
  ),
  _Ai.off => [
    ...statsWithAi(StatsPlans()),
    initialAiOffProvider.overrideWithValue(true),
  ],
};

Widget _app(_Ai mode, {double zoom = 1}) {
  final h = ShellHarness(
    library: _library,
    server: ServerConfig(baseUrl: 'http://nas:8081'),
    overrides: _overrides(mode),
    zoom: UiZoom(zoom),
  );
  // Two clips left partway, so the third card of "worth a look" shows.
  final positions = PlaybackPositionStore(
    store: h.store,
    mutex: PrefsMutex(),
    clock: DateTime.now,
  );
  positions.save(statsUrl(statsA), const Duration(minutes: 2, seconds: 14));
  positions.save(statsUrl(statsC), const Duration(hours: 1, minutes: 3));
  return h.app();
}

Future<void> _stats(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(LibraryPage))).go(EmberRoutes.stats);
}

void main() {
  for (final mode in _Ai.values) {
    testWidgets('the statistics, AI ${mode.name}', (tester) async {
      await expectNoOverflow(tester, () => _app(mode), then: _stats);
    });

    // The interface size at both ends, each in its smallest window, and
    // the laptop that only fits at 90%.
    for (final (zoom, window) in [
      (0.8, const EmberWindowSize('smallest at 80%', Size(768, 480))),
      (1.5, const EmberWindowSize('smallest at 150%', Size(1440, 900))),
      (0.9, const EmberWindowSize('laptop 1093x566 at 90%', Size(1093, 566))),
    ]) {
      testWidgets('the statistics, AI ${mode.name}, ${window.name}', (
        tester,
      ) async {
        await expectNoOverflow(
          tester,
          () => _app(mode, zoom: zoom),
          windows: [window],
          then: _stats,
        );
      });
    }
  }
}
