import 'clip_card.dart';

/// A card as plain text for the clipboard, in the order it shows: the
/// clip's title and address, the paragraph, the key points at their
/// moments, what the clip mentions, and [footer] last (who wrote it and
/// from which text), so a pasted summary is never taken for the clip's own
/// words. The app passes the headings and the footer in its language, and
/// [clock] writes a moment as the screen does.
///
/// Plain text, not Markdown: it is pasted into chats and notes that would
/// show the markup as it is. The invisible marks that steer a name's
/// direction on screen are dropped, since a chat would show some of them
/// as boxes.
String summaryCopyText({
  required String title,
  required String canonicalUrl,
  required ClipCard card,
  required String pointsHeading,
  required String mentionsHeading,
  required String Function(MentionKind kind) kindName,
  required String Function(Duration at) clock,
  required List<String> footer,
}) {
  final out = StringBuffer();
  if (title.trim().isNotEmpty) out.writeln(title.trim());
  out
    ..writeln(canonicalUrl)
    ..writeln()
    ..writeln(card.summary.trim());
  if (card.points.isNotEmpty) {
    out
      ..writeln()
      ..writeln(pointsHeading);
    for (final point in card.points) {
      out.writeln('${clock(point.at)}  ${point.text.trim()}');
    }
  }
  if (card.mentions.isNotEmpty) {
    out
      ..writeln()
      ..writeln(mentionsHeading);
    for (final m in card.mentions) {
      final at = m.at == null ? '' : ' · ${clock(m.at!)}';
      out.writeln('- ${m.name} (${kindName(m.kind)})$at');
      if (m.url case final url?) out.writeln('  $url');
    }
  }
  final foot = [
    for (final line in footer)
      if (line.trim().isNotEmpty) line.trim(),
  ];
  if (foot.isNotEmpty) {
    out.writeln();
    foot.forEach(out.writeln);
  }
  return _withoutMarks(out.toString().trimRight());
}

String _withoutMarks(String text) =>
    text.replaceAll(RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '');
