import 'dart:convert';
import 'dart:io';

import 'package:mt_ai/companion.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_transcripts/mt_transcripts.dart' show TranscriptStore;
import 'package:test/test.dart';

import 'support/fixture.dart';

/// An assistant's summary: asked for through the companion, waiting for
/// the user, and checked again as Ember turns it into a card.
void main() {
  late LibraryFixture f;
  late SaveRequests requests;
  final now = DateTime.utc(2026, 11, 21, 9);
  final backups = clipIdFor(backupsUrl);
  final secret = clipIdFor(privateUrl);
  const paragraph =
      'A walk through home backups: the three, two, one rule, a nightly '
      'job, and a restore test at the end.';

  ArtifactStore results() => ArtifactStore(
    Directory([f.dir.path, 'ai', 'results'].join(Platform.pathSeparator)),
  );

  /// The sample library shared again, with saving and a summary language,
  /// and the backups clip's card file listed when [card] is set.
  Future<void> share({
    bool save = true,
    String? language = 'en',
    bool card = false,
  }) async {
    final old = LibrarySnapshot.decode(f.snapshotFile.readAsStringSync())!;
    await f.writeSnapshot(
      LibrarySnapshot(
        writtenAt: now,
        save: save,
        summaryLanguage: language,
        clips: [
          for (final c in old.clips)
            SnapshotClip(
              id: c.id,
              title: c.title,
              platform: c.platform,
              url: c.url,
              channel: c.channel,
              folder: c.folder,
              duration: c.duration,
              addedAt: c.addedAt,
              tags: c.tags,
              playlists: c.playlists,
              transcripts: c.transcripts,
              card: card && c.id == backups
                  ? TranscriptStore.nameFor(backupsUrl, 'en')
                  : null,
            ),
        ],
      ),
    );
  }

  Future<void> writeCard({bool edited = false, String? assistant}) =>
      results().write(
        Artifact(
          id: ArtifactId(ClipCard.kind, backupsUrl, 'en'),
          model: 'deepseek-chat',
          createdAt: DateTime.utc(2026, 11, 2),
          edited: edited,
          assistant: assistant,
          data: const ClipCard(
            summary: 'The card MeTube has.',
            basis: CardBasis(source: 'captions', language: 'en'),
            points: [(at: Duration(seconds: 300), text: 'Test the restore.')],
          ).toJson(),
        ),
        // A test sets one state after another.
        replaceEdited: true,
      );

  LibraryTools tools() => LibraryTools(LinkedLibrary(f.dir), clock: () => now);

  setUp(() async {
    f = await sampleLibrary();
    requests = SaveRequests(f.dir);
    await share();
  });
  tearDown(() => f.dispose());

  group('asking to save a summary', () {
    test('with saving off, nothing is written and it says where', () async {
      await share(save: false);
      final a = await tools().saveSummary(backups, paragraph);
      expect(a.isError, isTrue);
      expect(a.text, contains('Allow saving'));
      expect(await requests.waiting(), 0);
    });

    test('the request waits for the user, written in full', () async {
      final a = await tools().saveSummary(
        backups,
        paragraph,
        points: [
          {'at_sec': 300, 'text': 'Test the restore.'},
        ],
        mentions: [
          {
            'name': 'restic',
            'kind': 'tool',
            'at_sec': 120,
            'url': 'restic.net',
          },
        ],
        assistant: 'claude-ai',
      );
      expect(a.isError, isFalse, reason: a.text);
      final body = jsonDecode(a.text) as Map<String, dynamic>;
      expect(body['state'], 'waiting_for_user');
      expect(body['replaces_summary'], isFalse);
      expect(body['next'], contains('Nothing is saved yet'));
      final saved = (await requests.list()).single;
      expect(saved.kind, SaveKind.summary);
      expect(saved.name, 'en');
      expect(saved.clips, [backups]);
      expect(saved.assistant, 'claude-ai');
      final draft = saved.summary!;
      expect(draft.summary, paragraph);
      expect(draft.points.single.at, const Duration(seconds: 300));
      expect(draft.mentions.single.name, 'restic');
      expect(draft.mentions.single.kind, MentionKind.tool);
      expect(draft.mentions.single.url, 'restic.net');
    });

    test('**the guard**: a summary in another language than MeTube shows '
        'is refused, with the one to use', () async {
      await share(language: 'ar');
      final a = await tools().saveSummary(backups, paragraph);
      expect(a.isError, isTrue);
      expect(a.text, contains('"ar"'));
      expect(await requests.waiting(), 0);
    });

    test('a moment past the clip\'s end, or a bad point, says why', () async {
      final late = await tools().saveSummary(
        backups,
        paragraph,
        points: [
          {'at_sec': 900, 'text': 'After the end.'},
        ],
      );
      expect(late.text, contains('past the end'));
      final bad = await tools().saveSummary(
        backups,
        paragraph,
        points: [
          {'text': 'No moment.'},
        ],
      );
      expect(bad.text, contains('at_sec'));
      expect((await tools().saveSummary(backups, '')).isError, isTrue);
      expect(
        (await tools().saveSummary(backups, 'x' * 2001)).text,
        contains('2000'),
      );
      expect(
        (await tools().saveSummary(backups, 'A line\u0007$paragraph')).isError,
        isTrue,
      );
      expect(await requests.waiting(), 0);
    });

    test('a clip outside the choice gets the same answer as none', () async {
      final a = await tools().saveSummary(secret, paragraph);
      expect(a.refused, isTrue);
      expect(await requests.waiting(), 0);
    });

    test('**the guard**: a summary the user edited is never asked to be '
        'replaced', () async {
      await writeCard(edited: true);
      await share(card: true);
      final a = await tools().saveSummary(backups, paragraph);
      expect(a.isError, isTrue);
      expect(a.text, contains('edited the summary of this clip by hand'));
      expect(await requests.waiting(), 0);
    });

    test(
      'over a summary that was not edited, it says the user chooses',
      () async {
        await writeCard();
        await share(card: true);
        final a = await tools().saveSummary(backups, paragraph);
        final body = jsonDecode(a.text) as Map<String, dynamic>;
        expect(body['replaces_summary'], isTrue);
        expect(body['next'], contains('whether yours replaces it'));
        expect(await requests.waiting(), 1);
      },
    );
  });

  group('the card tool', () {
    test('says there is none, and how to save one when allowed', () async {
      final a = jsonDecode((await tools().card(backups)).text) as Map;
      expect(a['summary'], isNull);
      expect(a['summary_note'], contains('metube_save_summary'));
      expect(a['summary_note'], contains('"en"'));
      await share(save: false);
      final off = jsonDecode((await tools().card(backups)).text) as Map;
      expect(off['summary_note'], isNot(contains('metube_save_summary')));
    });

    test('**the guard**: returns the summary with who wrote it', () async {
      await writeCard(assistant: 'Claude Desktop');
      await share(card: true);
      final a = jsonDecode((await tools().card(backups)).text) as Map;
      expect(a['summary'], 'The card MeTube has.');
      expect(a['summary_by'], 'an assistant (Claude Desktop)');
      expect(a['points'], [
        {'at_sec': 300, 'text': 'Test the restore.'},
      ]);
      await writeCard(edited: true);
      final edited = jsonDecode((await tools().card(backups)).text) as Map;
      expect(edited['summary_by'], 'the user, by hand');
      expect(edited['summary_note'], contains('never replaces'));
      await writeCard();
      final made = jsonDecode((await tools().card(backups)).text) as Map;
      expect(made['summary_by'], 'the AI model deepseek-chat');
    });

    test('a card file the snapshot does not name is not read', () async {
      await writeCard();
      // On disk, but not listed: the companion never lists the folder.
      final a = jsonDecode((await tools().card(backups)).text) as Map;
      expect(a['summary'], isNull);
    });
  });

  group('the request file', () {
    SaveRequest request(SummaryDraft draft, {List<String>? clips}) =>
        SaveRequest(
          id: SaveRequest.newId(now),
          kind: SaveKind.summary,
          name: 'en',
          clips: clips ?? [backups],
          askedAt: now,
          summary: draft,
        );

    test('a long summary still fits the file and reads back whole', () async {
      final draft = SummaryDraft(
        summary: 'ب' * SummaryDraft.maxSummary,
        points: [
          for (var i = 0; i < SummaryDraft.maxPoints; i++)
            (at: Duration(seconds: i), text: 'ن' * SummaryDraft.maxPointText),
        ],
      );
      await requests.write(request(draft));
      final back = (await requests.list()).single.summary!;
      expect(back.summary.length, SummaryDraft.maxSummary);
      expect(back.points.length, SummaryDraft.maxPoints);
    });

    test('**the guard**: a summary for two clips, or without its text, is '
        'not a request', () {
      final good = request(const SummaryDraft(summary: paragraph)).toJson();
      expect(SaveRequest.fromJson(good), isNotNull);
      expect(
        SaveRequest.fromJson({
          ...good,
          'clips': [backups, secret],
        }),
        isNull,
      );
      expect(SaveRequest.fromJson({...good}..remove('summary')), isNull);
      expect(SaveRequest.fromJson({...good, 'name': '../x'}), isNull);
      expect(
        SaveRequest.fromJson({
          ...good,
          'summary': {'summary': 'a\u0000b'},
        }),
        isNull,
      );
    });
  });

  group('the card made from it', () {
    const basis = CardBasis(source: 'captions', language: 'en');
    ClipCard? card(
      SummaryDraft d, {
      String sent = '',
      String language = 'en',
    }) => cardFromDraft(
      d,
      sent: sent,
      duration: const Duration(minutes: 10),
      basis: basis,
      language: language,
    );

    test('**the guard**: an address stays only when the clip\'s text '
        'writes it', () {
      final c = card(
        const SummaryDraft(
          summary: paragraph,
          mentions: [
            CardMention(
              name: 'restic',
              kind: MentionKind.tool,
              evidence: MentionEvidence.spoken,
              url: 'https://restic.net',
            ),
            CardMention(
              name: 'Backblaze',
              kind: MentionKind.service,
              evidence: MentionEvidence.spoken,
              url: 'https://backblaze.example/made-up',
            ),
          ],
        ),
        sent: 'We use restic.net for the nightly job.',
      )!;
      expect(c.mentions.map((m) => m.url), ['restic.net', null]);
    });

    test('moments past the end go, the rest in order, one to a moment', () {
      final c = card(
        const SummaryDraft(
          summary: paragraph,
          points: [
            (at: Duration(seconds: 300), text: 'Second.'),
            (at: Duration(seconds: 60), text: 'First.'),
            (at: Duration(seconds: 60), text: 'Again on the first.'),
            (at: Duration(minutes: 20), text: 'After the end.'),
          ],
          mentions: [
            CardMention(
              name: 'Anti-Gravity',
              kind: MentionKind.program,
              evidence: MentionEvidence.screen,
              at: Duration(minutes: 30),
            ),
            CardMention(
              name: 'antigravity',
              kind: MentionKind.program,
              evidence: MentionEvidence.spoken,
            ),
          ],
        ),
      )!;
      expect(c.points.map((p) => p.text), ['First.', 'Second.']);
      expect(c.mentions.single.at, isNull);
      expect(c.basis.source, 'captions');
    });

    test('a summary in another language than the card\'s is no card', () {
      expect(
        card(const SummaryDraft(summary: paragraph), language: 'ar'),
        isNull,
      );
    });
  });

  test('a result remembers the assistant that wrote it', () {
    final a = Artifact(
      id: ArtifactId(ClipCard.kind, backupsUrl, 'en'),
      model: 'Claude Desktop',
      createdAt: now,
      data: const {},
      assistant: 'Claude Desktop',
    );
    expect(Artifact.fromJson(a.toJson())!.assistant, 'Claude Desktop');
    expect(
      Artifact.fromJson({...a.toJson(), 'assistant': 'x' * 41})!.assistant,
      isNull,
    );
    expect(
      Artifact.fromJson({...a.toJson()}..remove('assistant'))!.assistant,
      isNull,
    );
  });

  test('the snapshot carries the card file and the summary language', () {
    final s = LibrarySnapshot(
      writtenAt: now,
      summaryLanguage: 'ar',
      clips: [
        SnapshotClip(
          id: backups,
          title: 't',
          platform: 'YouTube',
          card: TranscriptStore.nameFor(backupsUrl, 'ar'),
        ),
        SnapshotClip(id: secret, title: 't', platform: 'YouTube', card: '..'),
      ],
    );
    final back = LibrarySnapshot.decode(s.encode())!;
    expect(back.summaryLanguage, 'ar');
    expect(back.clip(backups)!.card, TranscriptStore.nameFor(backupsUrl, 'ar'));
    expect(back.clip(secret)!.card, isNull);
  });
}
