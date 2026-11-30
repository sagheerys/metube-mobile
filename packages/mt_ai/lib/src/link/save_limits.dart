abstract final class SaveLimits {
  /// Clips in one request: enough for a real list, few enough to review.
  static const maxClips = 50;

  /// Requests waiting together; past it the assistant is told to wait for
  /// the user rather than pile more up.
  static const maxWaiting = 20;

  /// The app's own limit on a tag's name. The companion cannot import the
  /// library that holds it, so a test in Ember checks the two agree.
  static const maxTagLength = 24;

  static const maxPlaylistName = 80;
  static const maxAssistantName = 40;

  /// Far above any request written here, a summary at its longest
  /// included; past it the file is not one.
  static const maxFileBytes = 64 * 1024;

  /// The same for a translation, which holds a whole transcript: every
  /// line at its longest, in a script of two bytes a letter.
  static const maxTranslationBytes = 8 * 1024 * 1024;
}
