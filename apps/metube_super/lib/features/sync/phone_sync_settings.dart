import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import 'sync_tree.dart';

/// Where this phone syncs and its name there. **Off until a folder is
/// chosen**; the name is made on the first choice and kept, so choosing
/// the folder again is the same device, not a new one.
class PhoneSyncSettings {
  const PhoneSyncSettings({this.tree, this.deviceId});

  final String? tree;
  final String? deviceId;

  bool get on => tree != null && deviceId != null;
}

/// The picker, and how a granted folder is reached; tests put a plain
/// folder on disk in their place.
final syncTreePickerProvider = Provider((ref) => const SyncTreePicker());
final syncStorageProvider = Provider<SyncStorage Function(String tree)>(
  (ref) => SafSyncStorage.new,
);

final phoneSyncSettingsProvider =
    AsyncNotifierProvider<PhoneSyncSettingsNotifier, PhoneSyncSettings>(
      PhoneSyncSettingsNotifier.new,
    );

class PhoneSyncSettingsNotifier extends AsyncNotifier<PhoneSyncSettings> {
  static const treeKey = 'sync_tree';
  static const deviceKey = 'sync_device';

  /// When this phone last merged with the folder: one that comes back after
  /// the others forgot what they deleted takes their data first.
  static const lastKey = 'sync_last';

  /// Whether the transcripts held before sync was turned on were published.
  static const publishedKey = 'sync_published';

  @override
  Future<PhoneSyncSettings> build() async {
    final store = ref.read(keyValueStoreProvider);
    return PhoneSyncSettings(
      tree: await store.getString(treeKey),
      deviceId: await store.getString(deviceKey),
    );
  }

  /// The system picker; false when it was closed without a folder.
  Future<bool> choose() async {
    final tree = await ref.read(syncTreePickerProvider).pick();
    if (tree == null) return false;
    await use(tree);
    return true;
  }

  Future<void> use(String tree) async {
    final store = ref.read(keyValueStoreProvider);
    final id = (await future).deviceId ?? SyncFolder.newDeviceId('phone');
    await ref.read(prefsMutexProvider).run(() async {
      await store.setString(deviceKey, id);
      await store.setString(treeKey, tree);
      // A new folder starts a new history: the time of the last merge
      // with an old one would read as an absence and set data aside.
      await store.remove(lastKey);
    });
    state = AsyncData(PhoneSyncSettings(tree: tree, deviceId: id));
  }

  /// Stops syncing. What is in the folder stays for the other devices.
  Future<void> turnOff() async {
    final store = ref.read(keyValueStoreProvider);
    await ref.read(prefsMutexProvider).run(() => store.remove(treeKey));
    state = AsyncData(PhoneSyncSettings(deviceId: (await future).deviceId));
  }
}

/// What the last run found, for the settings line.
class PhoneSyncReport {
  const PhoneSyncReport({
    required this.at,
    this.devices = const [],
    this.cameBack = false,
    this.failed = false,
  });

  final DateTime at;
  final List<SyncDevice> devices;
  final bool cameBack;
  final bool failed;
}

final phoneSyncReportProvider = StateProvider<PhoneSyncReport?>((ref) => null);
