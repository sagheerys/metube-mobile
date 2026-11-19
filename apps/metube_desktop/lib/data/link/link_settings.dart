import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';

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
  });

  final bool on;
  final bool whole;
  final Set<String> folders;
  final Set<String> tags;

  /// "Allow preparing clips and seeing their frames": off until the user
  /// agrees to what it does, since it is the first work an assistant
  /// starts rather than the user.
  final bool prepare;

  LinkScope get scope => whole
      ? const LinkScope.wholeLibrary()
      : LinkScope.chosen(folders: folders, tags: tags);

  LinkSettings copyWith({
    bool? on,
    bool? whole,
    Set<String>? folders,
    Set<String>? tags,
    bool? prepare,
  }) => LinkSettings(
    on: on ?? this.on,
    whole: whole ?? this.whole,
    folders: folders ?? this.folders,
    tags: tags ?? this.tags,
    prepare: prepare ?? this.prepare,
  );

  static const onKey = 'ember_link_on';
  static const wholeKey = 'ember_link_whole';
  static const foldersKey = 'ember_link_folders';
  static const tagsKey = 'ember_link_tags';
  static const prepareKey = 'ember_link_prepare';

  static Future<LinkSettings> read(KeyValueStore store) async {
    Set<String> list(Object? v) =>
        v is List ? {...v.whereType<String>()} : const {};
    return LinkSettings(
      on: await store.getBool(onKey) ?? false,
      whole: await store.getBool(wholeKey) ?? false,
      folders: list(await store.get(foldersKey)),
      tags: list(await store.get(tagsKey)),
      prepare: await store.getBool(prepareKey) ?? false,
    );
  }
}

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
    });
  }
}
