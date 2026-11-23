/// Where the AI's tags are kept: three keys of their own beside the
/// user's `tags_index`, each in the stamped shape the sync file writes
/// ([StampedJson]), so a device syncs them as it reads them.
///
/// Apart from the user's tags on purpose: turning the AI's tags off hides
/// them all without a trace in the user's own, and only a tag the user
/// approves is ever written there.
abstract final class AutoTagKeys {
  /// Clip, then tag id: `{"c": confidence, "from": "title" | "text"}`.
  static const index = 'auto_tags_index';

  /// Clip, then tag id: the AI's tags the user took off that clip.
  static const rejected = 'auto_tags_rejected';

  /// Tag id: `{"name": ..., "aliases": [...], "starter": key}`.
  static const vocab = 'auto_tags_vocab';

  static const all = [index, rejected, vocab];
}
