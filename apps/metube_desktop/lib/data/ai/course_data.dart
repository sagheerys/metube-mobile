import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show PrivateList;
import 'package:mt_media/library.dart';

import '../library_data.dart';
import '../lists_data.dart';
import 'card_data.dart';
import 'privacy_data.dart';
import 'provider_data.dart';
import 'results_sync.dart';

/// What a course is made of: a saved list, or a folder of the library.
typedef CourseSource = ({String? listId, String? folder});

/// The course's address part: `list:<id>` or `folder:<path>`.
String courseIdOf(CourseSource source) =>
    source.listId != null ? 'list:${source.listId}' : 'folder:${source.folder}';

/// The source an address names; null for one that names none.
CourseSource? courseSourceOf(String id) {
  final at = id.indexOf(':');
  if (at <= 0 || at == id.length - 1) return null;
  final value = id.substring(at + 1);
  return switch (id.substring(0, at)) {
    'list' => (listId: value, folder: null),
    'folder' => (listId: null, folder: value),
    _ => null,
  };
}

/// A course as the page shows it: its lessons in order, each with the
/// library item it plays from (null when the clip is gone), and which of
/// them are private.
final class CourseView {
  const CourseView({
    required this.name,
    required this.key,
    required this.lessons,
    required this.items,
    required this.private,
  });

  /// The list's or the folder's own name.
  final String name;

  /// What the course's guides are kept under.
  final String key;
  final List<CourseLesson> lessons;
  final List<LibraryItem?> items;

  /// The lessons, by index, whose text never goes to an online provider.
  final Set<int> private;

  int get summarised => lessons.where((l) => l.card != null).length;

  Duration get length => lessons.fold(
    Duration.zero,
    (all, l) => all + (l.duration ?? Duration.zero),
  );

  /// The library items of the lessons with no summary, for "summarise
  /// them".
  List<LibraryItem> get unsummarised => [
    for (final (i, l) in lessons.indexed)
      if (l.card == null) ?items[i],
  ];

  /// The lessons as a guide is asked from them: a private one is named by
  /// its place alone, with no title and no summary, so nothing of it is
  /// sent while the numbering stays the index's.
  List<CourseLesson> get sendable => [
    for (final (i, l) in lessons.indexed)
      private.contains(i) ? CourseLesson(url: l.url, title: '') : l,
  ];
}

/// The course of [source], from the list's order or the folder's files by
/// name, with the summaries in the reader's language; null when the list
/// is gone.
final courseViewProvider = FutureProvider.autoDispose
    .family<CourseView?, CourseSource>((ref, source) async {
      final cards = await ref.watch(searchedCardsProvider.future);
      final library = await ref.watch(libraryItemsProvider.future);
      final private =
          ref.watch(aiPrivateProvider).valueOrNull ?? PrivateList.empty;
      final byUrl = {for (final i in library) i.canonicalUrl: i};
      final String name;
      final List<({String url, String title, Duration? duration})> rows;
      if (source.listId case final id?) {
        final view = await ref.watch(playlistViewProvider(id).future);
        final list = view.playlist;
        if (list == null) return null;
        name = list.name;
        rows = [
          for (final p in view.items)
            (url: p.canonicalUrl, title: p.title, duration: p.duration),
        ];
      } else {
        final folder = source.folder!;
        name = folder.split('/').last;
        final inside =
            [
              for (final i in library)
                if (i.isIn(folder)) i,
            ]..sort(
              (a, b) => (a.serverFilename ?? a.title).toLowerCase().compareTo(
                (b.serverFilename ?? b.title).toLowerCase(),
              ),
            );
        rows = [
          for (final i in inside)
            (url: i.canonicalUrl, title: i.title, duration: i.duration),
        ];
      }
      final items = [for (final r in rows) byUrl[r.url]];
      return CourseView(
        name: name,
        key: courseKey(listId: source.listId, folder: source.folder),
        lessons: [
          for (final r in rows)
            CourseLesson(
              url: r.url,
              title: r.title,
              duration: r.duration,
              card: cards[r.url],
            ),
        ],
        items: items,
        private: {
          for (final (i, item) in items.indexed)
            if (item != null &&
                private.covers(folder: item.topFolder, tags: item.tags))
              i,
        },
      );
    });

/// A course's guide in the reader's language, as kept; null before it is
/// written.
final courseGuideProvider = FutureProvider.autoDispose
    .family<Artifact?, (String, CourseTemplate)>((ref, of) async {
      final store = ref.watch(aiArtifactStoreProvider);
      final language = ref.watch(cardLanguageProvider);
      return store?.read(ArtifactId(of.$2.kind, of.$1, language));
    });

/// Makes the writer for the provider as it is set up now, with the
/// summary's model; null without one. Replaced in tests by one that
/// answers from a script.
final courseWriterMakerProvider = Provider<Future<CourseWriter?> Function()>(
  (ref) => () async {
    final p = ref.read(cardProviderProvider);
    final provider = await ref
        .read(aiProviderStateProvider.notifier)
        .provider();
    if (p == null || provider == null) return null;
    return CourseWriter(
      provider: provider,
      model: p.model,
      ledger: ref.read(aiLedgerProvider),
      language: languageName(ref.read(cardLanguageProvider)),
    );
  },
);

/// A guide being written, or the failure that stopped it.
typedef CourseWritingState = ({bool busy, AiFailure? failure});

final courseWritingProvider = NotifierProvider.autoDispose
    .family<CourseWriting, CourseWritingState, (String, CourseTemplate)>(
      CourseWriting.new,
    );

class CourseWriting
    extends
        AutoDisposeFamilyNotifier<
          CourseWritingState,
          (String, CourseTemplate)
        > {
  AiCancel? _cancel;

  @override
  CourseWritingState build((String, CourseTemplate) arg) {
    ref.onDispose(() => _cancel?.cancel());
    return (busy: false, failure: null);
  }

  /// Writes the guide from [view]'s summaries and keeps it, then puts it
  /// where the other devices find it.
  Future<void> write(CourseView view) async {
    if (state.busy) return;
    state = (busy: true, failure: null);
    final cancel = _cancel = AiCancel();
    try {
      final writer = await ref.read(courseWriterMakerProvider)();
      final store = ref.read(aiArtifactStoreProvider);
      if (writer == null || store == null) {
        throw AiFailure(AiFailureKind.blockedBySetting);
      }
      final language = ref.read(cardLanguageProvider);
      final (guide, reply) = await writer.write(
        arg.$2,
        view.sendable,
        refs: [
          for (final (i, item) in view.items.indexed)
            if (item != null && !view.private.contains(i))
              AiClipRef(
                canonicalUrl: item.canonicalUrl,
                folder: item.topFolder,
                tags: item.tags,
              ),
        ],
        cancel: cancel,
      );
      final id = ArtifactId(arg.$2.kind, arg.$1, language);
      await store.write(
        Artifact(
          id: id,
          model: reply.model,
          createdAt: DateTime.now(),
          promptVersion: coursePromptVersion,
          data: guide.toJson(),
        ),
      );
      await publishResult(ref.read, id);
      ref.invalidate(courseGuideProvider(arg));
      state = (busy: false, failure: null);
    } on AiFailure catch (f) {
      state = (
        busy: false,
        failure: f.kind == AiFailureKind.cancelled ? null : f,
      );
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  void stop() => _cancel?.cancel();
}
