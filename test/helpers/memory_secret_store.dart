import 'package:medrecords/core/security/secret_store.dart';

/// In-memory [SecretStore]; tests never touch the OS keystore.
class MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};
  bool failReads = false;

  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('keystore unavailable');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
