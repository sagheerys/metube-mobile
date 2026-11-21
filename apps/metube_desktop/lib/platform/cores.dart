import 'dart:io';

/// How many isolates may work on a heavy job at once: one core is left to
/// the window and the player, and six is enough for the jobs there are.
final int workerCores = (Platform.numberOfProcessors - 1).clamp(1, 6);
