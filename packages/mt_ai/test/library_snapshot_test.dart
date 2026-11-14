import 'dart:convert';

import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

void main() {
  final clip = SnapshotClip(
    id: 'c_0123456789abcdef',
    title: 'Home Lab Hour',
    platform: 'YouTube',
    url: 'https://www.youtube.com/watch?v=abc',
    channel: 'Lab Hour',
    folder: 'Courses',
    duration: const Duration(minutes: 8),
    addedAt: DateTime.utc(2026, 11, 1),
    tags: const ['Tech'],
    playlists: const ['Weekend'],
    transcripts: const [
      SnapshotTranscript(
        language: 'en',
        source: 'captions',
        file: '0123456789abcdef.json',
      ),
    ],
  );

  test('a snapshot reads back as it was written', () {
    final s = LibrarySnapshot(
      writtenAt: DateTime.utc(2026, 11, 14),
      clips: [clip],
    );
    final back = LibrarySnapshot.decode(s.encode())!;
    expect(back.writtenAt, s.writtenAt);
    expect(back.clips.single.toJson(), clip.toJson());
    expect(back.clip(clip.id)?.title, 'Home Lab Hour');
  });

  String wrap(Object clips, {int schema = 1}) => jsonEncode({
    'schema': schema,
    'writtenAt': '2026-11-14T00:00:00Z',
    'clips': clips,
  });

  test('anything that is not a snapshot this version reads is refused', () {
    expect(LibrarySnapshot.decode('not json'), isNull);
    expect(LibrarySnapshot.decode('[]'), isNull);
    expect(LibrarySnapshot.decode(wrap([], schema: 2)), isNull);
    expect(
      LibrarySnapshot.decode(jsonEncode({'schema': 1, 'clips': []})),
      isNull,
    );
    expect(LibrarySnapshot.decode(wrap('clips')), isNull);
  });

  test('a clip whose id looks like a path is skipped, not trusted', () {
    final s = LibrarySnapshot.decode(
      wrap([
        {'id': r'..\..\x', 'title': 't', 'platform': 'p'},
        {'id': 'c_0123456789ABCDEF', 'title': 't', 'platform': 'p'},
        clip.toJson(),
      ]),
    )!;
    expect([for (final c in s.clips) c.id], [clip.id]);
  });

  test('a transcript file that is not a store name is skipped', () {
    final s = LibrarySnapshot.decode(
      wrap([
        {
          ...clip.toJson(),
          'transcripts': [
            {'lang': 'en', 'source': 'captions', 'file': r'C:\secret.json'},
            {
              'lang': 'ar',
              'source': 'captions',
              'file': 'aaaaaaaaaaaaaaaa.json',
            },
          ],
        },
      ]),
    )!;
    expect([for (final t in s.clips.single.transcripts) t.language], ['ar']);
  });

  test('a repeated id keeps the first clip only', () {
    final s = LibrarySnapshot.decode(
      wrap([
        clip.toJson(),
        {...clip.toJson(), 'title': 'Another'},
      ]),
    )!;
    expect(s.clips.single.title, 'Home Lab Hour');
  });

  test('overlong text is cut to size', () {
    final s = LibrarySnapshot.decode(
      wrap([
        {...clip.toJson(), 'title': 'x' * 5000, 'tags': List.filled(500, 'y')},
      ]),
    )!;
    expect(s.clips.single.title.length, 512);
    expect(s.clips.single.tags.length, 64);
  });
}
