import '../card/clip_card.dart';
import 'artifact_store.dart';

/// Every summary kept here, as the transcripts file carries them: the
/// whole result, with who made it and whether it was edited by hand.
Future<List<Object?>> summariesForBundle(ArtifactStore? store) async => [
  if (store != null)
    await for (final a in store.readAll(kind: ClipCard.kind)) a.toJson(),
];

/// Writes the summaries a transcripts file carried, each only where its
/// clip has none in that language: an import restores what is missing and
/// never replaces a summary here. Returns how many were added.
Future<int> importSummaries(ArtifactStore? store, List<Object?> raw) async {
  if (store == null) return 0;
  var added = 0;
  for (final entry in raw) {
    final summary = Artifact.fromJson(entry);
    if (summary == null || summary.id.kind != ClipCard.kind) continue;
    if (ClipCard.fromJson(summary.data) == null) continue;
    if (await store.read(summary.id) != null) continue;
    await store.write(summary);
    added++;
  }
  return added;
}
