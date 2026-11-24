/// The secrets interface, implemented in the app over
/// flutter_secure_storage. The keys are
/// `username`, `password`, `backup_aes_key`, `cf_access_client_id` and
/// `cf_access_client_secret`. None of them **ever enters** a backup or a log.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// The approved secret keys, so no free-form strings appear at call sites.
abstract final class SecretKeys {
  static const String username = 'username';
  static const String password = 'password';
  static const String backupAesKey = 'backup_aes_key';

  /// The Cloudflare Access service token. Written only by
  /// Settings → Server and never restored from a backup.
  static const String cfAccessClientId = 'cf_access_client_id';
  static const String cfAccessClientSecret = 'cf_access_client_secret';

  /// An AI provider's API key, stored with the host it was pasted for so
  /// it is never sent anywhere else. Never in a backup, the sync folder or
  /// a log.
  static const String aiProviderKey = 'ai_provider_key';

  /// The key of the provider that hears clips with no text (Gemini), kept
  /// apart from [aiProviderKey] so each can be another provider's. Under
  /// the same rules.
  static const String aiHearKey = 'ai_hear_key';
}
