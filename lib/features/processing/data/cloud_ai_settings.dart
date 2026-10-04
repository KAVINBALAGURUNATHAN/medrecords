import '../../../core/security/secret_store.dart';

export '../../../core/security/secret_store.dart';

/// The user's own Anthropic API key for optional cloud extraction.
///
/// The key lives only in the OS secure store. It is never written to SQLite,
/// files, SharedPreferences or logs.
class CloudAiSettings {
  CloudAiSettings({SecretStore? store}) : _store = store ?? OsSecretStore();

  static const _apiKeyName = 'cloud_ai.anthropic_api_key';

  final SecretStore _store;

  /// The stored key, or null. Returns null (never throws) if the secure
  /// store cannot be read.
  Future<String?> getApiKey() async {
    try {
      final value = await _store.read(_apiKeyName);
      if (value == null || value.trim().isEmpty) return null;
      return value.trim();
    } catch (_) {
      return null;
    }
  }

  /// Stores [apiKey] after trimming. Throws [ArgumentError] when it is
  /// empty or contains whitespace (the message never includes the key).
  Future<void> setApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (!isPlausibleKey(trimmed)) {
      throw ArgumentError('Invalid API key format');
    }
    await _store.write(_apiKeyName, trimmed);
  }

  Future<void> deleteApiKey() => _store.delete(_apiKeyName);

  Future<bool> get hasKey async => (await getApiKey()) != null;

  /// Last 4 characters masked for display, e.g. "••••abcd".
  static String mask(String apiKey) {
    final tail =
        apiKey.length <= 4 ? apiKey : apiKey.substring(apiKey.length - 4);
    return '••••$tail';
  }

  /// Format-only check (no network): non-empty, no internal whitespace.
  static bool isPlausibleKey(String key) =>
      key.length >= 8 && !RegExp(r'\s').hasMatch(key);
}
