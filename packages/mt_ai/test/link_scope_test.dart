import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

LibraryEntry entry(
  String url, {
  String? folder,
  List<String> tags = const [],
  List<SnapshotTranscript> transcripts = const [],
}) => LibraryEntry(
  canonicalUrl: url,
  title: 'A clip',
  platform: 'YouTube',
  folder: folder,
  tags: tags,
  transcripts: transcripts,
);

final now = DateTime.utc(2026, 11, 14);

List<String> idsOf(LibrarySnapshot s) => [for (final c in s.clips) c.id];

void main() {
  final a = entry('https://youtu.be/aaaaaaaaaaa', folder: 'Courses');
  final b = entry('https://youtu.be/bbbbbbbbbbb', folder: 'Kids', tags: ['AI']);
  final c = entry('https://youtu.be/ccccccccccc', folder: 'Music');
  final secret = entry(
    'https://youtu.be/ddddddddddd',
    folder: 'Private',
    tags: ['AI'],
  );
  final tagged = entry('https://youtu.be/eeeeeeeeeee', tags: ['AI', 'Work']);

  group('scope', () {
    test('a link nobody narrowed shares nothing', () {
      const scope = LinkScope.chosen();
      expect(scope.isEmpty, isTrue);
      final s = buildSnapshot(
        entries: [a, b, c],
        scope: scope,
        serverHosts: const {},
        now: now,
      );
      expect(s.clips, isEmpty);
    });

    test('chosen folders and tags each bring their clips in', () {
      final s = buildSnapshot(
        entries: [a, b, c],
        scope: const LinkScope.chosen(folders: {'Courses'}, tags: {'AI'}),
        serverHosts: const {},
        now: now,
      );
      expect(idsOf(s), [clipIdFor(a.canonicalUrl), clipIdFor(b.canonicalUrl)]);
    });

    test('a private folder stays out even of the whole library', () {
      final s = buildSnapshot(
        entries: [a, secret],
        scope: const LinkScope.wholeLibrary(),
        privateFolders: {'Private'},
        serverHosts: const {},
        now: now,
      );
      expect(idsOf(s), [clipIdFor(a.canonicalUrl)]);
    });

    test('a private tag keeps its clip out, even when its folder is in', () {
      final s = buildSnapshot(
        entries: [tagged, b],
        scope: const LinkScope.chosen(tags: {'AI'}),
        privateTags: {'Work'},
        serverHosts: const {},
        now: now,
      );
      expect(idsOf(s), [clipIdFor(b.canonicalUrl)]);
    });
  });

  group('what leaves the computer', () {
    test('a server address never reaches the snapshot', () {
      final local = entry(
        'http://192.168.2.245:8086/download/Courses/talk.mp4',
        folder: 'Courses',
      );
      final s = buildSnapshot(
        entries: [local],
        scope: const LinkScope.wholeLibrary(),
        serverHosts: const {},
        now: now,
      );
      expect(s.clips.single.url, isNull);
      expect(s.encode(), isNot(contains('192.168')));
    });

    test('the snapshot holds no key, address, path or setting', () {
      final s = buildSnapshot(
        entries: [
          a,
          entry('http://nas.local/x.mp4', folder: 'Courses'),
          entry('https://user:pw@example.com/v', folder: 'Courses'),
          entry(r'C:\Users\me\Videos\clip.mp4', folder: 'Courses'),
        ],
        scope: const LinkScope.wholeLibrary(),
        serverHosts: const {},
        now: now,
      );
      final text = s.encode();
      for (final pattern in [
        RegExp(r'sk-[A-Za-z0-9_-]{8,}'),
        RegExp(r'AIza[0-9A-Za-z_-]{20,}'),
        RegExp(r'\b(10|127|192\.168|172\.(1[6-9]|2\d|3[01]))\.\d+\.\d+'),
        RegExp(r'\.local\b'),
        RegExp(r'[A-Za-z]:\\'),
        RegExp(r'pw@'),
        RegExp(r'password|apiKey|api_key|token', caseSensitive: false),
      ]) {
        expect(pattern.hasMatch(text), isFalse, reason: '$pattern');
      }
    });

    test('a transcript entry that is not a store file name is dropped', () {
      final bad = entry(
        'https://youtu.be/fffffffffff',
        folder: 'Courses',
        transcripts: const [
          SnapshotTranscript(
            language: 'en',
            source: 'captions',
            file: r'..\..\secrets.json',
          ),
          SnapshotTranscript(
            language: 'ar',
            source: 'captions',
            file: '0123456789abcdef.json',
          ),
        ],
      );
      final s = buildSnapshot(
        entries: [bad],
        scope: const LinkScope.wholeLibrary(),
        serverHosts: const {},
        now: now,
      );
      expect([for (final t in s.clips.single.transcripts) t.language], ['ar']);
    });
  });

  group('publicPageUrl', () {
    test('keeps public pages, without the fragment', () {
      expect(
        publicPageUrl('https://www.youtube.com/watch?v=abc#t=3'),
        'https://www.youtube.com/watch?v=abc',
      );
      expect(publicPageUrl('https://vimeo.com/123'), 'https://vimeo.com/123');
    });

    test('drops anything inside the home network or not a web page', () {
      for (final link in [
        'http://192.168.2.245:8086/x',
        'http://10.0.0.5/x',
        'http://172.20.1.1/x',
        'http://127.0.0.1/x',
        'http://100.100.1.1/x',
        'http://169.254.1.1/x',
        'http://[::1]/x',
        'http://[fd00::1]/x',
        'http://[fe80::1]/x',
        'http://[::ffff:192.168.1.1]/x',
        'http://nas/x',
        'http://nas.local/x',
        'http://box.lan/x',
        'http://host.home.arpa/x',
        'https://me.tailnet.ts.net/x',
        'http://localhost/x',
        'https://user:pw@example.com/x',
        'https://example.com:8086/x',
        'ftp://example.com/x',
        r'C:\Videos\clip.mp4',
        'not a link',
      ]) {
        expect(publicPageUrl(link), isNull, reason: link);
      }
    });
  });

  group('the server\'s own addresses', () {
    const tunnel = 'https://metube.example.com';
    final onServer = entry('https://MeTube.Example.com./download/Kids/a.mp4');
    final youtube = entry('https://www.youtube.com/watch?v=abc');

    test('**the guard**: a clip kept on a server with a public name is '
        'shared with no link, while a YouTube link still passes', () {
      final s = buildSnapshot(
        entries: [onServer, youtube],
        scope: const LinkScope.wholeLibrary(),
        serverHosts: {'$tunnel:443/base', 'http://192.168.2.245:8086'},
        now: now,
      );
      expect(s.clips, hasLength(2));
      expect(s.clips.first.url, isNull);
      expect(s.clips.last.url, 'https://www.youtube.com/watch?v=abc');
      expect(s.encode(), isNot(contains('example.com')));
    });

    test('**the guard**: hosts compare without regard to case, port, path '
        'or how they were written', () {
      for (final known in [
        'metube.example.com',
        'METUBE.EXAMPLE.COM',
        'metube.example.com.',
        'metube.example.com:8443',
        '$tunnel/',
        'http://metube.example.com:8086/sub/path',
      ]) {
        expect(
          publicPageUrl('$tunnel/download/a.mp4', serverHosts: {known}),
          isNull,
          reason: known,
        );
      }
    });

    test('only the server\'s host is dropped, not its neighbours', () {
      for (final other in [
        'https://example.com/a',
        'https://other.example.com/a',
        'https://metube.example.com.evil.io/a',
      ]) {
        expect(
          publicPageUrl(other, serverHosts: {tunnel}),
          other,
          reason: other,
        );
      }
    });
  });

  test('clip ids are stable, opaque, and differ between clips', () {
    final id = clipIdFor(a.canonicalUrl);
    expect(id, clipIdFor(a.canonicalUrl));
    expect(id, isNot(clipIdFor(b.canonicalUrl)));
    expect(SnapshotClip.isClipId(id), isTrue);
    expect(id, isNot(contains('youtu')));
  });
}
