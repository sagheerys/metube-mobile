import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

/// The kinds of AI work on this phone that a notification can name.
enum AiWork { translate, hear, summary, tags }

/// How a piece of work ended: done, or stopped by [failure]. [language] is
/// the translation's, for its notification to name.
typedef AiEnd = ({
  AiWork work,
  String canonicalUrl,
  String title,
  Duration took,
  AiFailure? failure,
  String? language,
});

/// The last piece of AI work that ended. Each job says it here, since its
/// own state cannot: a translation that finished and one the user stopped
/// both leave its list the same way.
final aiEndsProvider = NotifierProvider<AiEnds, AiEnd?>(AiEnds.new);

class AiEnds extends Notifier<AiEnd?> {
  @override
  AiEnd? build() => null;

  /// [failure] of null is done. A stop the user made (a cancel, or a
  /// privacy switch) is theirs and says nothing. [again] asks the same
  /// work once more, for a failed line to offer in place.
  void report(
    AiWork work, {
    required String canonicalUrl,
    required String title,
    required DateTime started,
    AiFailure? failure,
    String? language,
    void Function()? again,
  }) {
    if (failure?.kind == AiFailureKind.cancelled) return;
    if (failure?.blockedBy case AiBlockedBy.aiOff || AiBlockedBy.localOnly) {
      return;
    }
    final end = (
      work: work,
      canonicalUrl: canonicalUrl,
      title: title,
      took: DateTime.now().difference(started),
      failure: failure,
      language: language,
    );
    ref.read(aiDoneProvider.notifier).add(end, again: again);
    state = end;
  }
}

/// The work that ended since the user last cleared it, the newest first,
/// for "Processing" in the downloads sheet: what finished stays there with
/// a way to open it until "Clear finished", as a finished download does.
final aiDoneProvider = NotifierProvider<AiDone, List<AiEnd>>(AiDone.new);

class AiDone extends Notifier<List<AiEnd>> {
  /// Enough for a long session; the oldest go first.
  static const kept = 20;

  @override
  List<AiEnd> build() => const [];

  final _again = <(AiWork, String), void Function()>{};

  /// [end] replaces an earlier one of the same work on the same clip.
  void add(AiEnd end, {void Function()? again}) {
    final key = (end.work, end.canonicalUrl);
    // A setting held it back: asked again unchanged, it stops the same
    // way, so the line opens the clip instead.
    final retried =
        end.failure != null &&
        end.failure!.kind != AiFailureKind.blockedBySetting;
    if (again != null && retried) {
      _again[key] = again;
    } else {
      _again.remove(key);
    }
    state = [
      end,
      for (final e in state)
        if (e.work != end.work || e.canonicalUrl != end.canonicalUrl) e,
    ].take(kept).toList();
    _again.removeWhere(
      (k, _) => !state.any((e) => (e.work, e.canonicalUrl) == k),
    );
  }

  /// The same work asked again, for a line that failed; null when trying
  /// again would change nothing.
  void Function()? againFor(AiEnd end) => _again[(end.work, end.canonicalUrl)];

  void clear() {
    _again.clear();
    state = const [];
  }
}

/// A notification tapped: the clip to open, on its summary or its text.
typedef AiOpen = ({String canonicalUrl, bool summary});

final aiOpenProvider = StateProvider<AiOpen?>((ref) => null);
