import '../provider/ai_failure.dart';
import '../provider/ai_http.dart';
import '../provider/ai_provider.dart';
import '../provider/ai_reply.dart';
import '../store/ai_bad_replies.dart';
import '../store/ai_ledger.dart';
import '../text/text_pack.dart';
import 'auto_tag_check.dart';
import 'auto_tag_run.dart';
import 'auto_tag_prompt.dart';
import 'auto_tag_store.dart';
import 'auto_tag_view.dart';
import 'auto_tag_words.dart';

part 'auto_tagger_requests.dart';

/// Told after each batch: how many of the clips to tag are done.
typedef AutoTagProgress = void Function(int done, int total);

/// The most titles round one reads: enough to see what a library holds.
const _sampleSize = 150;

/// The most clips in one request of round two.
const _batchMax = 25;

/// About what a model writes for one clip in round two.
const _outPerClip = 40;

/// Answers in a row that could not be read before a run stops: a model
/// that cannot keep to the shape will not on the next batch either.
const _badInARow = 3;

/// **The AI's tags, in two rounds**: a list of tags read off the library's
/// titles once (round one), then every clip given tags from that list
/// alone (round two), so the library is not tagged "AI" here and
/// "artificial intelligence" there.
final class AutoTagger {
  AutoTagger({
    required this.provider,
    required this.model,
    required this.store,
    required this.language,
    this.starterNames = const {},
    this.ledger,
    this.badReplies,
    this.contextTokens,
  });

  final AiProvider provider;
  final String model;
  final AutoTagStore store;

  /// The language of what a model writes, as a name ("Arabic").
  final String language;

  /// Each starter key's name in the interface's language.
  final Map<String, String> starterNames;
  final AiLedger? ledger;
  final AiBadReplies? badReplies;

  /// The context of a local program; null for a provider on the internet.
  final int? contextTokens;

  /// The tokens this tagger's requests were counted at, the provider's
  /// own count: what "try on five" really cost.
  int spent = 0;

  /// [word]'s name as shown: a starter tag in the interface's language.
  String nameOf(AutoTagWord word) =>
      (word.starter == null ? null : starterNames[word.starter]) ?? word.name;

  /// What tagging [clips] is expected to take, said before it is asked
  /// for: round one when there is no list yet, and round two's requests.
  Future<AutoTagEstimate> estimate(
    List<AutoTagClip> clips, {
    bool again = false,
  }) async {
    final view = await store.read();
    final seen = await store.seen();
    // Tagged again, a clip tagged before is sent all the same.
    final todo = [
      for (final c in clips)
        if (again || seen[c.canonicalUrl] == null) c,
    ];
    final batches = _batches(todo, view).toList();
    final names = view.words.isEmpty
        ? [for (final key in starterTags) starterNames[key] ?? key]
        : [for (final w in view.words.values) nameOf(w)];
    final rules = estimateTokens(
      assignInstructions(names: names, language: language, allowNew: false),
    );
    var input = 0, output = 0;
    for (final b in batches) {
      input += rules + estimateTokens(assignContent(b));
      output += b.length * _outPerClip;
    }
    final first = view.words.isEmpty;
    if (first) {
      input +=
          400 +
          clips
              .take(_sampleSize)
              .fold(0, (n, c) => n + estimateTokens(c.title));
      output += 300;
    }
    return AutoTagEstimate(
      clips: todo.length,
      requests: batches.length + (first ? 1 : 0),
      input: input,
      output: output,
    );
  }

  /// Round one. The user's own [userTags] come first, as they are, then
  /// what the model picks from the starter list and names from [sample]'s
  /// titles. Private clips are never in the sample: it needs none of them.
  Future<Map<String, AutoTagWord>> vocabulary({
    required List<AutoTagClip> sample,
    List<String> userTags = const [],
    AiCancel? cancel,
  }) async {
    final own = [
      for (final t in userTags)
        if (autoTagName(t) case final n?)
          AutoTagWord(id: AutoTagWord.wordId(n), name: n),
    ].take(autoTagVocabMax).toList();
    final open = [
      for (final c in sample)
        if (!await provider.keepsHome(c.ref)) c,
    ];
    final step = open.length <= _sampleSize ? 1 : open.length / _sampleSize;
    final picked = [
      for (var i = 0.0; i < open.length && i.floor() < open.length; i += step)
        open[i.floor()],
    ].take(_sampleSize).toList();
    final starters = {
      for (final key in starterTags) key: starterNames[key] ?? key,
    };
    final system = vocabInstructions(
      language: language,
      room: autoTagVocabMax - own.length,
    );
    final user = vocabContent(
      [for (final c in picked) c.title],
      starters.values.toList(),
      yours: [for (final w in own) w.name],
    );
    final names = await _ask(
      AiRequest(
        model: model,
        system: system,
        user: user,
        maxOutputTokens: 600,
        schema: vocabSchema,
        schemaName: 'tag_list',
        estimatedInputTokens: estimateTokens(system) + estimateTokens(user),
        clips: [for (final c in picked) c.ref],
        task: 'tags',
      ),
      cancel,
      readVocab,
    );
    final byStarter = {
      for (final MapEntry(:key, :value) in starters.entries)
        foldTag(value): key,
    };
    return store.addWords([
      ...own,
      for (final name in names)
        if (byStarter[foldTag(name)] case final key?)
          AutoTagWord(id: AutoTagWord.starterId(key), name: name, starter: key)
        else
          AutoTagWord(id: AutoTagWord.wordId(name), name: name),
    ]);
  }

  /// Round two on [clips]: those not yet tagged, and those tagged from a
  /// title that now have text. [allowNew] lets the model name one tag the
  /// list lacks for a clip nothing in it fits: for a new clip, not for the
  /// whole library.
  Future<AutoTagRun> tag(
    List<AutoTagClip> clips, {
    bool allowNew = false,
    AiCancel? cancel,
    AutoTagProgress? onProgress,
  }) async {
    var view = await store.read();
    if (view.words.isEmpty) throw StateError('No list of tags yet.');
    final seen = await store.seen();
    final todo = <AutoTagClip>[];
    var private = 0;
    for (final c in clips) {
      final was = seen[c.canonicalUrl];
      if (was == AutoTagBasis.text) continue;
      if (was == AutoTagBasis.title && c.basis == AutoTagBasis.title) continue;
      if (!provider.endpoint.local && await provider.keepsHome(c.ref)) {
        private++;
        continue;
      }
      todo.add(c);
    }
    var tagged = 0, none = 0, unanswered = 0, done = 0, bad = 0;
    for (final batch in _batches(todo, view)) {
      final byName = _byName(view);
      final names = [for (final w in view.words.values) nameOf(w)];
      final system = assignInstructions(
        names: names,
        language: language,
        allowNew: allowNew,
      );
      final user = assignContent(batch);
      final Map<int, AutoTagPick> picks;
      try {
        picks = await _ask(
          AiRequest(
            model: model,
            system: system,
            user: user,
            maxOutputTokens: 200 + batch.length * _outPerClip,
            schema: assignSchema(names),
            schemaName: 'clip_tags',
            estimatedInputTokens: estimateTokens(system) + estimateTokens(user),
            clips: [for (final c in batch) c.ref],
            task: 'tags',
          ),
          cancel,
          (text) => readAssign(
            text,
            count: batch.length,
            byName: byName,
            allowNew: allowNew,
            basis: AutoTagBasis.title,
          ),
        );
        bad = 0;
      } on AiFailure catch (f) {
        if (f.kind != AiFailureKind.malformed || ++bad >= _badInARow) rethrow;
        unanswered += batch.length;
        done += batch.length;
        onProgress?.call(done, todo.length);
        continue;
      }
      // Cancelled while the answer was on its way, as when the clip was
      // deleted or AI was stopped: nothing of it is kept.
      if (cancel?.isCancelled ?? false) {
        throw AiFailure(AiFailureKind.cancelled);
      }
      for (var i = 0; i < batch.length; i++) {
        final clip = batch[i];
        final pick = picks[i + 1];
        if (pick == null) {
          unanswered++;
          continue;
        }
        var tags = pick.tags;
        if (pick.newName case final name?) {
          final word = AutoTagWord(id: AutoTagWord.wordId(name), name: name);
          final words = await store.addWords([word]);
          if (words.containsKey(word.id)) {
            tags = [AutoTag(id: word.id, confidence: autoTagMinConfidence)];
          }
        }
        await store.put(clip.canonicalUrl, tags, from: clip.basis);
        tags.isEmpty ? none++ : tagged++;
      }
      view = await store.read();
      done += batch.length;
      onProgress?.call(done, todo.length);
    }
    return AutoTagRun(
      tagged: tagged,
      none: none,
      unanswered: unanswered,
      private: private,
    );
  }
}
