import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import 'card_fixture.dart';
import 'provider_fixture.dart';

const tagKey = 'sk-test0000aaaa1111';

/// The starter tags as an Arabic interface names them.
const starterAr = {
  'tech': 'تقنية',
  'music': 'موسيقى',
  'kids': 'أطفال',
  'ai': 'ذكاء اصطناعي',
  'cooking': 'طبخ',
};

AutoTagClip clipNo(int i, {String? folder, String? text, String? title}) =>
    AutoTagClip(
      canonicalUrl: 'https://youtu.be/clip$i',
      title: title ?? 'Clip number $i',
      channel: 'Lab Hour',
      platform: 'youtube',
      folder: folder,
      text: text,
    );

/// A tagger on [store] whose provider answers [replies] in order, on
/// DeepSeek (outside the home) or, with [local], on a home program.
({AutoTagger tagger, FakeTransport transport}) taggerWith(
  List<Object> replies, {
  required AutoTagStore store,
  AiSendRules rules = AiSendRules.open,
  bool local = false,
  int? contextTokens,
  AiBadReplies? badReplies,
  AiTransport? via,
}) {
  final transport = FakeTransport([
    for (final r in replies) r is AiHttpResponse ? r : chatAnswer(r),
  ]);
  final e = local
      ? AiEndpoint.parse(
          'http://192.168.1.20:11434',
          protocol: AiProtocol.openAiCompatible,
          local: true,
        )
      : AiTemplates.deepSeek.endpoint();
  final provider = AiProvider(
    e,
    key: local ? null : AiKey(e.host, AiSecret(tagKey)),
    transport: via ?? transport,
    rules: () async => rules,
  );
  return (
    tagger: AutoTagger(
      provider: provider,
      model: 'deepseek-flash',
      store: store,
      language: 'Arabic',
      starterNames: starterAr,
      badReplies: badReplies,
      contextTokens: contextTokens,
    ),
    transport: transport,
  );
}

/// A store whose clock moves on a second at every change.
AutoTagStore tagStore(MemoryKeyValueStore kv, {DateTime? from}) {
  var now = from ?? DateTime.utc(2026, 11, 23, 12);
  return AutoTagStore(
    store: kv,
    mutex: PrefsMutex(),
    clock: () => now = now.add(const Duration(seconds: 1)),
  );
}

/// The starter tags of [starterAr] as the list, ready for round two.
Future<void> seedWords(AutoTagStore store) => store.addWords([
  for (final MapEntry(:key, :value) in starterAr.entries)
    AutoTagWord(id: AutoTagWord.starterId(key), name: value, starter: key),
]);

/// A round-two answer: each clip's tags as `name: confidence`.
Map<String, Object?> assignAnswer(
  List<Map<String, double>> clips, {
  List<String?>? news,
}) => {
  'clips': [
    for (var i = 0; i < clips.length; i++)
      {
        'n': i + 1,
        'tags': [
          for (final MapEntry(:key, :value) in clips[i].entries)
            {'tag': key, 'confidence': value},
        ],
        'new': news?[i],
      },
  ],
};

/// What [transport] sent in its [i]th request, as the model reads it.
String sentText(FakeTransport transport, int i) {
  final body = jsonDecode(transport.sent[i].body!) as Map<String, Object?>;
  return jsonEncode(body['messages']);
}
