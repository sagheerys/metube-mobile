import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';
import '../ai/privacy_data.dart';

/// What the user set on the "Link an assistant (MCP)" page.
///
/// Off by default, and the choice starts empty: turning reading on without
/// choosing anything shows the assistant nothing. The whole library is a
/// choice made on purpose.
class LinkSettings {
  const LinkSettings({
    this.on = false,
    this.whole = false,
    this.folders = const {},
    this.tags = const {},
    this.prepare = false,
    this.save = false,
    this.point = true,
  });

  final bool on;
  final bool whole;
  final Set<String> folders;
  final Set<String> tags;

  /// "Allow preparing clips and seeing their frames": off until the user
  /// agrees to what it does, since it is the first work an assistant
  /// starts rather than the user.
  final bool prepare;

  /// "Allow saving": the assistant may ask to add a tag or make a
  /// playlist, and each request waits for the user here. Off by default.
  final bool save;

  /// "Let the assistant point at clips": it may bring the window forward
  /// and mark clips in the library. On by default, since it shows the user
  /// something and changes nothing.
  final bool point;

  LinkScope get scope => whole
      ? const LinkScope.wholeLibrary()
      : LinkScope.chosen(folders: folders, tags: tags);

  LinkSettings copyWith({
    bool? on,
    bool? whole,
    Set<String>? folders,
    Set<String>? tags,
    bool? prepare,
    bool? save,
    bool? point,
  }) => LinkSettings(
    on: on ?? this.on,
    whole: whole ?? this.whole,
    folders: folders ?? this.folders,
    tags: tags ?? this.tags,
    prepare: prepare ?? this.prepare,
    save: save ?? this.save,
    point: point ?? this.point,
  );

  static const onKey = 'ember_link_on';
  static const wholeKey = 'ember_link_whole';
  static const foldersKey = 'ember_link_folders';
  static const tagsKey = 'ember_link_tags';
  static const prepareKey = 'ember_link_prepare';
  static const saveKey = 'ember_link_save';
  static const pointKey = 'ember_link_point';

  static Future<LinkSettings> read(KeyValueStore store) async {
    Set<String> list(Object? v) =>
        v is List ? {...v.whereType<String>()} : const {};
    return LinkSettings(
      on: await store.getBool(onKey) ?? false,
      whole: await store.getBool(wholeKey) ?? false,
      folders: list(await store.get(foldersKey)),
      tags: list(await store.get(tagsKey)),
      prepare: await store.getBool(prepareKey) ?? false,
      save: await store.getBool(saveKey) ?? false,
      point: await store.getBool(pointKey) ?? true,
    );
  }
}

/// Whether an assistant may have clips prepared now: reading on, preparing
/// allowed, and AI not stopped as a whole.
final linkAllowsPrepareProvider = Provider<bool>(
  (ref) =>
      ref.watch(linkSettingsProvider.select((s) => s.on && s.prepare)) &&
      !ref.watch(aiOffProvider),
);

/// Whether an assistant may point at clips now: reading on, pointing
/// allowed, and AI not stopped as a whole.
final linkAllowsPointProvider = Provider<bool>(
  (ref) =>
      ref.watch(linkSettingsProvider.select((s) => s.on && s.point)) &&
      !ref.watch(aiOffProvider),
);

/// Read in main before the first frame, so the snapshot writer never sees
/// "off" for a moment at start-up and removes a snapshot it should keep.
final initialLinkSettingsProvider = Provider<LinkSettings>(
  (ref) => const LinkSettings(),
);

final linkSettingsProvider =
    NotifierProvider<LinkSettingsNotifier, LinkSettings>(
      LinkSettingsNotifier.new,
    );

class LinkSettingsNotifier extends Notifier<LinkSettings> {
  @override
  LinkSettings build() => ref.read(initialLinkSettingsProvider);

  Future<void> setOn(bool on) => _save(state.copyWith(on: on));

  Future<void> setPrepare(bool prepare) =>
      _save(state.copyWith(prepare: prepare));

  Future<void> setSave(bool save) => _save(state.copyWith(save: save));

  Future<void> setPoint(bool point) => _save(state.copyWith(point: point));

  Future<void> setWhole(bool whole) => _save(state.copyWith(whole: whole));

  Future<void> setChoice({
    required Set<String> folders,
    required Set<String> tags,
  }) => _save(state.copyWith(folders: folders, tags: tags));

  Future<void> _save(LinkSettings next) async {
    state = next;
    final store = ref.read(keyValueStoreProvider);
    await ref.read(prefsMutexProvider).run(() async {
      await store.setBool(LinkSettings.onKey, next.on);
      await store.setBool(LinkSettings.wholeKey, next.whole);
      await store.setStringList(LinkSettings.foldersKey, [...next.folders]);
      await store.setStringList(LinkSettings.tagsKey, [...next.tags]);
      await store.setBool(LinkSettings.prepareKey, next.prepare);
      await store.setBool(LinkSettings.saveKey, next.save);
      await store.setBool(LinkSettings.pointKey, next.point);
    });
  }
}
