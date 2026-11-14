/// AI features for MeTube Super and MeTube Ember.
///
/// This first part is the library link: the app writes a snapshot of the
/// clips the user chose to share, and a companion MCP executable lets an
/// assistant on the same computer read them. Lite never depends on this
/// package, so it can never reach any of it.
library;

export 'src/link/assistant_setup.dart';
export 'src/link/library_snapshot.dart';
export 'src/link/link_files.dart';
export 'src/link/link_log.dart';
export 'src/link/link_scope.dart';
