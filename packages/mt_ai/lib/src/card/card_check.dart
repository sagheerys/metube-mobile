import '../provider/ai_failure.dart';
import '../provider/ai_output.dart';
import '../text/text_pack.dart';
import 'clip_card.dart';

/// The most of each a card keeps, whatever the model wrote.
const cardMaxPoints = 12;
const cardMaxChapters = 12;
const cardMaxTags = 5;
const cardMaxMentions = 40;

/// The longest tag the app accepts, as a tag typed by hand.
const cardTagLength = 24;

/// A model's card answer, read and checked by the app itself: what the
/// instructions promise is not taken on trust.
///
/// - **Moments** come only from the paragraphs that were sent: a stamp is
///   moved to the start of the paragraph it falls in, and one past the end
///   of [paragraphs] (or of the clip) is dropped.
/// - **Addresses** stay only when written letter for letter in [sent]; any
///   other is dropped, the name kept. A model invents plausible ones.
/// - **Fixed lists** (the kind of clip, of a mention) fall back to "other".
/// - **Text** loses hidden characters and markdown emphasis, since a card
///   is shown as plain text.
///
/// Throws [AiFailure] of kind `malformed` when there is no card in it.
ClipCard readCard(
  String answer, {
  required List<PackedParagraph> paragraphs,
  required String sent,
  required Duration duration,
  required CardBasis basis,
  required String language,
  MentionEvidence evidence = MentionEvidence.spoken,
}) {
  final json = readJsonObject(answer);
  final summary = plainCardText(json?['summary']);
  if (json == null || summary == null) {
    throw AiFailure(AiFailureKind.malformed, message: 'No card in the answer.');
  }
  checkWrittenIn(summary, language);
  Duration? at(Object? raw) =>
      snapToParagraph(parseStamp(raw), paragraphs, duration);
  List<Map> list(String k) =>
      json[k] is List ? (json[k] as List).whereType<Map>().toList() : const [];

  // One point to a moment: two rows on one second read as a repeat.
  final moments = <Duration>{};
  final points = <CardPoint>[
    for (final p in list('points'))
      if ((at(p['at']), plainCardText(p['text'])) case (final at?, final text?)
          when moments.add(at))
        (at: at, text: _cut(text, 300)),
  ].take(cardMaxPoints).toList();

  final chapters = <CardChapter>[];
  for (final c in list('chapters')) {
    final when = at(c['at']), title = plainCardText(c['title']);
    if (when == null || title == null) continue;
    // In order, one to a moment: a chapter cannot start before the one
    // before it.
    if (chapters.isNotEmpty && when <= chapters.last.at) continue;
    chapters.add((at: when, title: _cut(title, 80)));
    if (chapters.length == cardMaxChapters) break;
  }

  return ClipCard(
    summary: _cut(summary, 2000),
    basis: basis,
    points: points,
    chapters: chapters,
    clipKind: ClipKind.values.asNameMap()['${json['type']}'] ?? ClipKind.other,
    tags: cardTags(json['tags']),
    mentions: _mentions(list('mentions'), at, sent, evidence),
  );
}

List<CardMention> _mentions(
  List<Map> raw,
  Duration? Function(Object?) at,
  String sent,
  MentionEvidence evidence,
) {
  final seen = <String>{};
  final out = <CardMention>[];
  for (final m in raw) {
    final name = plainCardText(m['name']);
    if (name == null || name.length > 80) continue;
    if (!seen.add(mentionKey(name))) continue;
    out.add(
      CardMention(
        name: name,
        kind:
            MentionKind.values.asNameMap()['${m['kind']}'] ?? MentionKind.other,
        evidence: evidence,
        at: at(m['at']),
        url: literalUrl(m['url'], sent),
      ),
    );
    if (out.length == cardMaxMentions) break;
  }
  return out;
}

/// One key for the ways a name gets written: "Anti-Gravity", "AntiGravity"
/// and "antigravity" are one mention. Letters and digits of any script
/// count; spaces, dashes and dots do not.
String mentionKey(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[\s\-_.·]+'), '');

/// Tags a model suggested, as the app would accept them typed: trimmed,
/// without a leading `#`, short, no two alike.
List<String> cardTags(Object? raw) {
  if (raw is! List) return const [];
  final seen = <String>{};
  return [
    for (final t in raw)
      if (plainCardText(t)?.replaceFirst(RegExp(r'^#+'), '').trim()
          case final tag?
          when tag.isNotEmpty &&
              tag.length <= cardTagLength &&
              seen.add(tag.toLowerCase()))
        tag,
  ].take(cardMaxTags).toList();
}

/// [raw] as a web address only when it is written, exactly, in [sent],
/// and is an address at all (a scheme a browser would open as a page, or
/// a bare `name.domain`): never something that runs.
String? literalUrl(Object? raw, String sent) {
  if (raw is! String) return null;
  final url = cleanModelText(raw);
  if (url.isEmpty || url.length > 400 || RegExp(r'\s').hasMatch(url)) {
    return null;
  }
  final web = RegExp(
    r'^(https?://|www\.)|^[a-z0-9-]+(\.[a-z0-9-]+)+(/|$)',
    caseSensitive: false,
  );
  if (!web.hasMatch(url)) return null;
  if (sent.contains(url)) return url;
  // A model writes "https://restic.net" for a text that says "restic.net":
  // the scheme is a way of writing it, not another address. The address
  // itself must still be there letter for letter, and is kept as written
  // there.
  final bare = url
      .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
      .replaceFirst(RegExp(r'/$'), '');
  if (bare.length < 4 || bare == url) return null;
  final at = RegExp('(^|[^A-Za-z0-9.-])${RegExp.escape(bare)}(?![A-Za-z0-9-])')
      .firstMatch(sent);
  return at == null ? null : bare;
}

/// A model's text as a card shows it: no hidden characters, no markdown
/// emphasis, one line's spacing. Null when nothing is left.
String? plainCardText(Object? raw) {
  if (raw is! String) return null;
  final t = cleanModelText(raw)
      .replaceAll(RegExp(r'\*\*|__'), '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();
  return t.isEmpty ? null : t;
}

/// A stamp as the transcript writes it (`4:12`, `1:02:03`), or a number of
/// seconds a model wrote instead.
Duration? parseStamp(Object? raw) {
  if (raw is int && raw >= 0) return Duration(seconds: raw);
  if (raw is double && raw >= 0 && raw.isFinite) {
    return Duration(seconds: raw.round());
  }
  if (raw is! String) return null;
  final s = raw.trim().replaceAll(RegExp(r'^\[|\]$'), '');
  final m = RegExp(r'^(?:(\d{1,2}):)?(\d{1,3}):(\d{2})$').firstMatch(s);
  if (m == null) {
    final n = int.tryParse(s);
    return n == null || n < 0 ? null : Duration(seconds: n);
  }
  final sec = int.parse(m.group(3)!);
  if (sec > 59) return null;
  return Duration(
    hours: int.tryParse(m.group(1) ?? '') ?? 0,
    minutes: int.parse(m.group(2)!),
    seconds: sec,
  );
}

/// [at] moved to the start of the paragraph it falls in. Null when there
/// is no [at], or it falls past the last paragraph or the clip's end.
Duration? snapToParagraph(
  Duration? at,
  List<PackedParagraph> paragraphs,
  Duration duration,
) {
  if (at == null || paragraphs.isEmpty) return null;
  final end = paragraphs.last.end;
  // A clip whose length is not known is held to its text alone.
  final tooLate =
      duration > Duration.zero && at > duration + const Duration(seconds: 1);
  if (tooLate || at > end + const Duration(seconds: 1)) {
    return null;
  }
  var start = paragraphs.first.start;
  for (final p in paragraphs) {
    // Compared as its stamp is written, in whole seconds: "1:14" names the
    // paragraph that starts at 74.68 seconds, not the one before it.
    if (Duration(seconds: p.start.inSeconds) > at) break;
    start = p.start;
  }
  return start;
}

/// Throws [AiFailure] of kind `malformed` when [text] is plainly not in
/// [language]: a small model asked for an Arabic card writes an English
/// one (gemma3:4b did, measured), and saving it would put a second
/// language into the library unasked.
///
/// Judged by script, so only where the script tells: most letters must be
/// of the language's own script (names in Latin letters inside an Arabic
/// summary are fine), and a language written in Latin letters must not be
/// answered mostly in another script.
void checkWrittenIn(String text, String language) {
  final want = _scriptOf(language);
  var letters = 0, inScript = 0, latin = 0;
  for (final r in text.runes) {
    final s = _scriptOfRune(r);
    if (s == null) continue;
    letters++;
    if (s == want) inScript++;
    if (s == _Script.latin) latin++;
  }
  if (letters < 20) return;
  final ok = want == _Script.latin
      ? latin / letters >= 0.5
      : inScript / letters >= 0.5;
  if (!ok) {
    throw AiFailure(
      AiFailureKind.malformed,
      message: 'Written in another language than $language.',
    );
  }
}

enum _Script {
  latin,
  arabic,
  hebrew,
  cyrillic,
  greek,
  cjk,
  hangul,
  thai,
  indic,
}

_Script _scriptOf(String language) =>
    switch (language.split(RegExp('[-_]')).first.toLowerCase()) {
      'ar' || 'fa' || 'ur' || 'ps' || 'ku' => _Script.arabic,
      'he' || 'yi' => _Script.hebrew,
      'ru' || 'uk' || 'bg' || 'sr' || 'be' || 'kk' => _Script.cyrillic,
      'el' => _Script.greek,
      'zh' || 'ja' => _Script.cjk,
      'ko' => _Script.hangul,
      'th' => _Script.thai,
      'hi' ||
      'bn' ||
      'mr' ||
      'ta' ||
      'te' ||
      'gu' ||
      'kn' ||
      'ml' ||
      'pa' => _Script.indic,
      _ => _Script.latin,
    };

_Script? _scriptOfRune(int r) {
  if (r >= 0x41 && r <= 0x5A || r >= 0x61 && r <= 0x7A) return _Script.latin;
  if (r >= 0xC0 && r <= 0x24F) return _Script.latin;
  if (r >= 0x0621 && r <= 0x064A || r >= 0x066E && r <= 0x06FF) {
    return _Script.arabic;
  }
  if (r >= 0x05D0 && r <= 0x05EA) return _Script.hebrew;
  if (r >= 0x0400 && r <= 0x04FF) return _Script.cyrillic;
  if (r >= 0x0370 && r <= 0x03FF) return _Script.greek;
  if (r >= 0x3040 && r <= 0x30FF || r >= 0x4E00 && r <= 0x9FFF) {
    return _Script.cjk;
  }
  if (r >= 0xAC00 && r <= 0xD7AF) return _Script.hangul;
  if (r >= 0x0E00 && r <= 0x0E7F) return _Script.thai;
  if (r >= 0x0900 && r <= 0x0DFF) return _Script.indic;
  return null;
}

String _cut(String text, int max) =>
    text.length <= max ? text : '${text.substring(0, max - 1)}…';
