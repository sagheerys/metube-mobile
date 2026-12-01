import 'package:mt_transcripts/mt_transcripts.dart';

/// One thing found on a clip's screen, with the second it first showed.
typedef ScreenFinding = ({Duration at, String text});

/// What a clip's screen holds that a viewer would want to keep: the links
/// it writes, the commands to type, the mentions of skills, and the long
/// passages that are likely prompts. Reels that show one often ask for a
/// comment to send it; this reads it off the screen instead.
///
/// Found from the screen text alone, on the device, by plain rules: a link
/// is kept exactly as it was read, never mended or guessed, so a letter the
/// reader got wrong stays wrong rather than turning into another address.
class ScreenFindings {
  const ScreenFindings({
    this.links = const [],
    this.commands = const [],
    this.skills = const [],
    this.prompts = const [],
  });

  /// Lines read together from one frame are joined into a passage; one of
  /// at least this many words is offered as a prompt.
  static const promptWords = 12;

  final List<ScreenFinding> links;
  final List<ScreenFinding> commands;
  final List<ScreenFinding> skills;
  final List<ScreenFinding> prompts;

  bool get isEmpty =>
      links.isEmpty && commands.isEmpty && skills.isEmpty && prompts.isEmpty;

  static ScreenFindings of(ScreenText screen) {
    final links = <ScreenFinding>[];
    final commands = <ScreenFinding>[];
    final skills = <ScreenFinding>[];
    final seen = <String>{};
    void add(List<ScreenFinding> to, Duration at, String text) {
      final key = '${identityHashCode(to)}:${text.toLowerCase()}';
      if (seen.add(key)) to.add((at: at, text: text));
    }

    for (final line in screen.lines) {
      final text = line.text.trim();
      for (final m in _link.allMatches(text)) {
        // The domain of an e-mail address is not a page to open.
        if (m.start > 0 && text[m.start - 1] == '@') continue;
        add(links, line.at, _trimmed(m.group(0)!));
      }
      if (_command.hasMatch(text)) add(commands, line.at, text);
      // A skill named only inside an address is that link, listed above.
      if (_skill.hasMatch(text.replaceAll(_link, ' '))) {
        add(skills, line.at, text);
      }
    }
    return ScreenFindings(
      links: links,
      commands: commands,
      skills: skills,
      prompts: _passages(screen.lines),
    );
  }

  /// Lines first seen in the same frame, joined in order; the long ones.
  static List<ScreenFinding> _passages(List<ScreenLine> lines) {
    final out = <ScreenFinding>[];
    var i = 0;
    while (i < lines.length) {
      final at = lines[i].at;
      final words = <String>[];
      while (i < lines.length && lines[i].at == at) {
        words.addAll(lines[i].text.trim().split(RegExp(r'\s+')));
        i++;
      }
      final latin = words.where((w) => _word.hasMatch(w)).length;
      if (latin >= promptWords) out.add((at: at, text: words.join(' ')));
    }
    return out;
  }

  static String _trimmed(String link) =>
      link.replaceFirst(RegExp(r'''[.,;:!?)\]}"'»]+$'''), '');
}

/// An address with its scheme, or a bare domain under a common ending,
/// with any path after it.
final _link = RegExp(
  r'(?:https?://[^\s<>"]+)|'
  r'(?:\b(?:www\.)?[a-z0-9][a-z0-9-]*(?:\.[a-z0-9-]+)*\.'
  r'(?:com|net|org|io|ai|dev|app|co|me|ly|gg|sh|so|to|tv|xyz|link|site|'
  r'tech|info|page|store|cc|us|uk|sa)\b(?:/[^\s<>"]*)?)',
  caseSensitive: false,
);

/// A line that is something to type: a package or a tool run in a
/// terminal, or an assistant's slash command.
final _command = RegExp(
  r'^(?:\$\s*)?(?:npx|npm|pnpm|yarn|pip3?|uvx?|git|claude|curl|wget|brew|'
  r'docker|winget|bunx?)\s+\S|^/[a-z][a-z0-9-]{2,}\b',
  caseSensitive: false,
);

/// A line about an assistant's skill: its name, its file, or where it is
/// installed from.
final _skill = RegExp(r'\bskills?\b|skill\.md', caseSensitive: false);

final _word = RegExp(r'[A-Za-z]{2,}');
