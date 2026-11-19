import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prepare_worker.dart';
import 'save_requests_data.dart';

/// Keeps the link's two folder watchers running for as long as the window
/// lives: one prepares the clips an assistant asks for, the other shows
/// the save requests it wrote. Listened to rather than watched, so their
/// progress never rebuilds the window.
final linkWorkersProvider = Provider<void>((ref) {
  ref.listen(prepareWorkerProvider, (_, _) {});
  ref.listen(pendingSavesProvider, (_, _) {});
});
