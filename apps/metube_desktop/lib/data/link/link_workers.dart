import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'look_worker.dart';
import 'prepare_worker.dart';
import 'save_requests_data.dart';

/// Keeps the link's folder watchers running for as long as the window
/// lives: one prepares the clips an assistant asks for, one takes the
/// closer looks it asks for, and one shows the save requests it wrote. Listened to rather than watched, so their
/// progress never rebuilds the window.
final linkWorkersProvider = Provider<void>((ref) {
  ref.listen(prepareWorkerProvider, (_, _) {});
  ref.listen(lookWorkerProvider, (_, _) {});
  ref.listen(pendingSavesProvider, (_, _) {});
});
