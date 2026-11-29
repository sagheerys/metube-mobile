import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart' show PrivateList;
import 'package:mt_transcripts/offline.dart';
import 'package:test/test.dart';

const _backups = 'https://www.youtube.com/watch?v=backup12';
const _diary = 'https://www.youtube.com/watch?v=diary001';
const _reel = 'https://www.instagram.com/reel/abc123';

Transcript _said(String url, List<(int, String)> lines, {String lang = 'en'}) =>
    Transcript(
      canonicalUrl: url,
      language: lang,
      source: Transcript.captions,
      fetchedAt: DateTime.utc(2026, 11, 29),
      segments: [
        for (final (at, text) in lines)
          TranscriptSegment(
            start: Duration(seconds: at),
            end: Duration(seconds: at + 2),
            text: text,
          ),
      ],
    );

void main() {
  late TranscriptIndex index;
  final clips = {
    _backups: const AskClip(title: 'Home Lab Hour', folder: 'Tech'),
    _diary: const AskClip(
      title: 'Family diary',
      folder: 'Home',
      tags: ['family'],
    ),
    _reel: const AskClip(title: 'A reel'),
  };
  final screens = {
    _reel: ScreenText(
      canonicalUrl: _reel,
      readAt: DateTime.utc(2026, 11, 29),
      lines: const [
        ScreenLine(Duration(seconds: 3), 'Restore test: monthly'),
        ScreenLine(Duration(seconds: 9), 'Follow for more'),
      ],
    ),
  };

  setUp(() {
    index = TranscriptIndex()
      ..add(
        _said(_backups, [
          (42, 'three copies of every backup'),
          (44, 'one of them outside the house'),
          (860, 'once a month I restore a random folder'),
        ]),
      )
      ..add(
        _said(_diary, [(5, 'our backup of the family photos')], lang: 'ar'),
      );
  });

  LibraryAskSource source({
    PrivateList private = PrivateList.empty,
    String? only,
  }) => LibraryAskSource(
    index: index,
    items: clips,
    screenOf: (url) async => screens[url],
    private: private,
    onlyClip: only,
  );

  test('a search finds what was said, by clip, title and second', () async {
    final found = await source().search('random folder');
    expect(found, hasLength(1));
    expect(found.single.clip, _backups);
    expect(found.single.title, 'Home Lab Hour');
    expect(found.single.atSec, 860);
    expect(found.single.screen, isFalse);
  });

  test('**the guard**: a private clip is never found in the library, and '
      'never read', () async {
    final s = source(private: const PrivateList(tags: {'family'}));
    final found = await s.search('backup');
    expect(found.map((e) => e.clip), isNot(contains(_diary)));
    expect(found.map((e) => e.clip), contains(_backups));
    expect(await s.read(_diary, 0, 60), isEmpty);
  });

  test('**the guard**: what is written on the screen is found too, marked '
      'as read off the screen', () async {
    final found = await source().search('restore monthly');
    final screen = found.where((e) => e.screen).single;
    expect(screen.clip, _reel);
    expect(screen.atSec, 3);
    expect(screen.text, 'Restore test: monthly');
  });

  test('**the guard**: asked about one clip, nothing of another is '
      'found', () async {
    final found = await source(only: _reel).search('backup');
    expect(found, isEmpty);
    expect(await source(only: _reel).read(_backups, 0, 900), isEmpty);
  });

  test('a read gives the lines in its span, a few to an excerpt, and the '
      'screen lines in it', () async {
    final lines = await source().read(_backups, 40, 50);
    expect(lines, hasLength(1));
    expect(lines.single.atSec, 42);
    expect(
      lines.single.text,
      'three copies of every backup one of them outside the house',
    );
    final reel = await source().read(_reel, 0, 5);
    expect(reel.single.screen, isTrue);
    expect(reel.single.text, 'Restore test: monthly');
  });

  test('the clip ref carries the folder and tags privacy is decided by', () {
    final ref = source().refOf(_diary);
    expect(ref.canonicalUrl, _diary);
    expect(ref.folder, 'Home');
    expect(ref.tags, ['family']);
  });

  test("the library's languages, most spoken first, by English name", () {
    index.add(_said(_reel, [(1, 'hello')]));
    expect(source().languages(), ['English', 'Arabic']);
    expect(source(only: _diary).languages(), ['Arabic']);
  });
}
