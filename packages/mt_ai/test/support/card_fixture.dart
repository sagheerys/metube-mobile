import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart';

import 'provider_fixture.dart';

/// The invented clip every card test reads: an English transcript of a
/// made-up home-lab episode on backups, with `restic.net` and
/// `github.com/restic/restic` written in it.
Transcript homelabClip() => Transcript.fromJson(
  jsonDecode(File('test/fixtures/cards/homelab_en.json').readAsStringSync()),
)!;

CardClip homelabCard(Transcript t) => CardClip(
  canonicalUrl: t.canonicalUrl,
  title: 'Home Lab Hour, episode 12: backups you can actually restore',
  channel: 'Lab Hour',
  duration: t.segments.last.end,
);

/// A chat completion whose answer is [content], shaped as DeepSeek's.
AiHttpResponse chatAnswer(Object content, {String model = 'deepseek-flash'}) =>
    reply(200, {
      'id': 'test',
      'object': 'chat.completion',
      'model': model,
      'choices': [
        {
          'index': 0,
          'message': {
            'role': 'assistant',
            'content': content is String ? content : jsonEncode(content),
          },
          'finish_reason': 'stop',
        },
      ],
      'usage': {
        'prompt_tokens': 1200,
        'completion_tokens': 400,
        'total_tokens': 1600,
      },
    });

/// A card answer with every field, to change one at a time.
Map<String, Object?> cardAnswer({
  String summary =
      'An episode on backups in the home lab: the three, two, one rule, a '
      'nightly copy, and a restore that was actually tried.',
  List<Object?>? points,
  List<Object?>? chapters,
  Object? type = 'tutorial',
  List<Object?>? tags,
  List<Object?>? mentions,
}) => {
  'summary': summary,
  'points':
      points ??
      [
        {'at': '0:00', 'text': 'One disk means one point of failure.'},
      ],
  'chapters': chapters ?? [],
  'type': type,
  'tags': tags ?? ['backups'],
  'mentions': mentions ?? [],
};

/// A maker on DeepSeek's template that answers with [replies].
({CardMaker maker, FakeTransport transport}) cardMaker(
  List<AiHttpResponse> replies, {
  AiLedger? ledger,
  ArtifactStore? store,
  int? contextTokens,
  AiBadReplies? badReplies,
  AiLogLine? log,
  AiRulesReader? rules,
  AiTransport? via,
}) {
  final fake = FakeTransport(replies);
  final e = AiTemplates.deepSeek.endpoint();
  return (
    maker: CardMaker(
      provider: AiProvider(
        e,
        key: AiKey(e.host, AiSecret('sk-test0000aaaa1111')),
        transport: via ?? fake,
        log: log,
        rules: rules,
      ),
      model: 'deepseek-flash',
      ledger: ledger,
      store: store,
      contextTokens: contextTokens,
      badReplies: badReplies,
      clock: () => DateTime.utc(2026, 11, 20, 12),
    ),
    transport: fake,
  );
}
