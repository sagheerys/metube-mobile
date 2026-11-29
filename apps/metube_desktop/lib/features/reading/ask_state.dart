import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import '../../data/ai/ask_data.dart';

/// One question in a conversation, and how it ended: an answer, or the
/// failure that stopped it.
final class AskTurnView {
  const AskTurnView(this.question, {this.answer, this.failure});

  final String question;
  final AskAnswer? answer;
  final AiFailure? failure;
}

/// A conversation about one clip, or about the library (a null clip): the
/// turns so far, and the step of the one under way.
final class AskConversationState {
  const AskConversationState({
    this.turns = const [],
    this.asking,
    this.step,
    this.stepNumber = 0,
  });

  final List<AskTurnView> turns;

  /// The question being answered now; null when none is.
  final String? asking;
  final AskStep? step;
  final int stepNumber;

  bool get busy => asking != null;
}

/// A conversation, kept while its clip's reading room or the search is
/// open, and gone with it: "keep conversations" is off by default.
final askConversationProvider = NotifierProvider.autoDispose
    .family<AskConversation, AskConversationState, String?>(
      AskConversation.new,
    );

class AskConversation
    extends AutoDisposeFamilyNotifier<AskConversationState, String?> {
  AiCancel? _cancel;

  @override
  AskConversationState build(String? clip) {
    ref.onDispose(() => _cancel?.cancel());
    return const AskConversationState();
  }

  /// Asks [question] about the conversation's clip, or the library. With
  /// [from], goes on from where a question stopped at a limit, in place of
  /// its turn.
  Future<void> ask(String question, {String? clipTitle, AskTrail? from}) async {
    final q = question.trim();
    if (q.isEmpty || state.busy) return;
    final earlier = [
      for (final t in from == null ? state.turns : _withoutLast())
        if (t.answer case final a?) AskTurn(t.question, a.text),
    ];
    final kept = from == null ? state.turns : _withoutLast();
    state = AskConversationState(turns: kept, asking: q);
    final cancel = _cancel = AiCancel();
    try {
      final engine = await ref.read(askEngineMakerProvider)(clip: arg);
      if (engine == null) {
        throw AiFailure(AiFailureKind.blockedBySetting);
      }
      final answer = await engine.ask(
        q,
        clip: arg,
        clipTitle: clipTitle,
        earlier: earlier,
        from: from,
        cancel: cancel,
        onStep: (step, n) => state = AskConversationState(
          turns: kept,
          asking: q,
          step: step,
          stepNumber: n,
        ),
      );
      state = AskConversationState(
        turns: [
          ...kept,
          AskTurnView(q, answer: answer),
        ],
      );
    } on AiFailure catch (f) {
      state = AskConversationState(
        turns: [
          ...kept,
          if (f.kind != AiFailureKind.cancelled) AskTurnView(q, failure: f),
        ],
      );
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  List<AskTurnView> _withoutLast() => state.turns.isEmpty
      ? const []
      : state.turns.sublist(0, state.turns.length - 1);

  /// "Search on": the last question again, from what it found.
  Future<void> searchOn({String? clipTitle}) async {
    final last = state.turns.lastOrNull;
    final trail = last?.answer?.trail;
    if (last == null || trail == null) return;
    await ask(last.question, clipTitle: clipTitle, from: trail);
  }

  /// Stops the question under way; nothing of it is kept.
  void stop() => _cancel?.cancel();

  /// "Clear conversation": starts again.
  void clear() {
    _cancel?.cancel();
    state = const AskConversationState();
  }
}
