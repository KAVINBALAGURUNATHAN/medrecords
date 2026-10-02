import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal key/value backend for secrets. Injectable so tests never touch
/// the real OS keystore.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// [SecretStore] backed by the OS secure store: Android Keystore-wrapped
/// encryption, iOS Keychain (this device only, never synced to iCloud).
class OsSecretStore implements SecretStore {
  OsSecretStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
                synchronizable: false,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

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
