import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'copy_worker.dart';
import 'link_selection.dart';
import 'look_worker.dart';
import 'point_worker.dart';
import 'prepare_worker.dart';
import 'save_requests_data.dart';

/// Keeps the link's folder watchers running for as long as the window
/// lives: one prepares the clips an assistant asks for, one takes the
/// closer looks it asks for, one shows the save requests it wrote, one
/// marks the clips it points at, and one copies from the server the clips
/// it asks for the file of; and keeps the user's choice of clips on disk
/// for it to read. Listened to rather than watched, so their progress
/// never rebuilds the window.
final linkWorkersProvider = Provider<void>((ref) {
  ref.listen(prepareWorkerProvider, (_, _) {});
  ref.listen(lookWorkerProvider, (_, _) {});
  ref.listen(pendingSavesProvider, (_, _) {});
  ref.listen(pointWorkerProvider, (_, _) {});
  ref.listen(copyWorkerProvider, (_, _) {});
  ref.listen(linkSelectionWriterProvider, (_, _) {});
});
