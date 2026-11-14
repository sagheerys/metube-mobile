import 'dart:io';

/// The app's executable, which the installer puts beside the companion.
const emberExeName = 'metube_desktop.exe';

/// The one kind of address the companion ever hands to another program.
final openAddress = RegExp(
  r'^metube://open\?clip=c_[0-9a-f]{16}(&t=\d{1,7})?$',
);

/// Starts MeTube Ember with a `metube://open` [address] and says whether
/// it could be started.
///
/// The app beside the companion comes first, so a link always reaches the
/// copy the companion was installed with, even before Windows knows the
/// `metube://` scheme. Elsewhere Windows opens the address through the
/// scheme. A running Ember receives it as a second launch and stays one
/// window.
Future<bool> launchEmber(String address, {String? companionExe}) async {
  // Only an open address of the snapshot's shape is handed on: the
  // snapshot file is outside this program and could hold anything.
  if (!openAddress.hasMatch(address)) return false;
  final self = File(companionExe ?? Platform.resolvedExecutable);
  final beside = File(
    [self.parent.path, emberExeName].join(Platform.pathSeparator),
  );
  try {
    if (beside.existsSync()) {
      await Process.start(beside.path, [
        address,
      ], mode: ProcessStartMode.detached);
      return true;
    }
    if (!Platform.isWindows) return false;
    await Process.start('explorer.exe', [
      address,
    ], mode: ProcessStartMode.detached);
    return true;
  } on ProcessException {
    return false;
  }
}
