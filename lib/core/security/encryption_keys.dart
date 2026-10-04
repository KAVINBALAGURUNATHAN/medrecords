import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'secret_store.dart';

/// A stored key exists but cannot be used (wrong length / not base64).
/// Never "repaired" by generating a new key: that would make existing
/// encrypted data unreadable.
class CorruptKeyException implements Exception {
  const CorruptKeyException(this.name);
  final String name;
  @override
  String toString() => 'CorruptKeyException($name)';
}

/// The random 256-bit data keys of this installation.
///
/// Keys are generated on first use and kept only in the OS secure store
/// ([SecretStore]: Android Keystore-wrapped / iOS Keychain, this device
/// only). They are never written to files, the database or logs.
///
/// Two independent keys: one for the SQLCipher database, one for the
/// AES-256-GCM document files.
class EncryptionKeyManager {
  EncryptionKeyManager(this._store, {Random? random}) : _random = random ?? Random.secure();

  static const databaseKeyName = 'encryption.database_key.v1';
  static const fileKeyName = 'encryption.file_key.v1';
  static const keyLength = 32;

  final SecretStore _store;
  final Random _random;

  /// The database key, or null when none was created yet.
  /// Throws if the secure store cannot be read or holds a corrupt value.
  Future<Uint8List?> readDatabaseKey() => _read(databaseKeyName);

  Future<Uint8List> getOrCreateDatabaseKey() => _getOrCreate(databaseKeyName);

  Future<Uint8List> getOrCreateFileKey() => _getOrCreate(fileKeyName);

  Future<Uint8List?> _read(String name) async {
    final stored = await _store.read(name);
    if (stored == null) return null;
    final Uint8List bytes;
    try {
      bytes = base64Decode(stored);
    } on FormatException {
      throw CorruptKeyException(name);
    }
    if (bytes.length != keyLength) throw CorruptKeyException(name);
    return bytes;
  }

  /// A read error propagates (it is never treated as "no key yet"), so an
  /// existing key is never silently replaced.
  Future<Uint8List> _getOrCreate(String name) async {
    final existing = await _read(name);
    if (existing != null) return existing;
    final key = Uint8List.fromList(List.generate(keyLength, (_) => _random.nextInt(256)));
    await _store.write(name, base64Encode(key));
    // Read back: only use a key that is known to be persisted.
    final persisted = await _read(name);
    if (persisted == null || !_equal(persisted, key)) {
      throw StateError('Key was not persisted');
    }
    return key;
  }

  static bool _equal(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// Lower-case hex, used for SQLCipher raw keys (`x'<hex>'`).
String bytesToHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// SQLCipher raw-key literal for a 32-byte key: `x'<64 hex chars>'`.
/// A raw key skips SQLCipher's own PBKDF2 (the key is already random).
String sqlCipherKeyLiteral(Uint8List key) {
  if (key.length != EncryptionKeyManager.keyLength) {
    throw ArgumentError('Key must be ${EncryptionKeyManager.keyLength} bytes');
  }
  return "x'${bytesToHex(key)}'";
}
