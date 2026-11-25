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
  /// privacy switch) is theirs and says nothing.
  void report(
    AiWork work, {
    required String canonicalUrl,
    required String title,
    required DateTime started,
    AiFailure? failure,
    String? language,
  }) {
    if (failure?.kind == AiFailureKind.cancelled) return;
    if (failure?.blockedBy case AiBlockedBy.aiOff || AiBlockedBy.localOnly) {
      return;
    }
    state = (
      work: work,
      canonicalUrl: canonicalUrl,
      title: title,
      took: DateTime.now().difference(started),
      failure: failure,
      language: language,
    );
  }
}

/// A notification tapped: the clip to open, on its summary or its text.
typedef AiOpen = ({String canonicalUrl, bool summary});

final aiOpenProvider = StateProvider<AiOpen?>((ref) => null);
