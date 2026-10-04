import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';

import '../security/app_logger.dart';
import '../security/encryption_keys.dart';

/// Every unencrypted SQLite file starts with these 16 bytes. A SQLCipher
/// file starts with random-looking bytes (the salt) instead.
const sqlitePlaintextHeader = 'SQLite format 3\u0000';

/// True when [file] exists and is an unencrypted SQLite database.
bool isPlaintextSqliteFile(File file) {
  if (!file.existsSync()) return false;
  final raf = file.openSync();
  try {
    final head = raf.readSync(16);
    return head.length == 16 && String.fromCharCodes(head) == sqlitePlaintextHeader;
  } finally {
    raf.closeSync();
  }
}

/// Keys a freshly opened connection and fails fast when it cannot be used.
///
/// Must run before any other statement. Throws [StateError] if the loaded
/// SQLite library is not SQLCipher (then PRAGMA key would be silently
/// ignored and data written unencrypted), and a [SqliteException] when the
/// key does not match the file.
void applySqlCipherKey(CommonDatabase db, String keyLiteral) {
  db.execute('PRAGMA key = "$keyLiteral"');
  final cipher = db.select('PRAGMA cipher_version');
  if (cipher.isEmpty || '${cipher.first.values.first}'.isEmpty) {
    throw StateError('SQLCipher is not available');
  }
  // Reading the schema decrypts page 1: a wrong key fails here.
  db.select('SELECT count(*) FROM sqlite_master');
}

/// The SQLCipher operations the migration needs. Behind an interface so the
/// migration's decision and swap logic is testable on its own.
abstract interface class SqlCipherEngine {
  /// Copies the plaintext database at [plainPath] into a new encrypted file
  /// at [encryptedPath] (ATTACH ... KEY + sqlcipher_export), including
  /// PRAGMA user_version (the Drift schema version).
  void exportToEncrypted(String plainPath, String encryptedPath, String keyLiteral);

  /// Row count per user table. [keyLiteral] null opens without a key.
  Map<String, int> rowCounts(String path, String? keyLiteral);
}

class NativeSqlCipherEngine implements SqlCipherEngine {
  const NativeSqlCipherEngine();

  @override
  void exportToEncrypted(String plainPath, String encryptedPath, String keyLiteral) {
    final db = sqlite3.open(plainPath);
    try {
      final version = db.userVersion;
      db.execute('ATTACH DATABASE ? AS encrypted KEY ?', [encryptedPath, keyLiteral]);
      try {
        db.select("SELECT sqlcipher_export('encrypted')");
        // sqlcipher_export does not copy user_version; Drift relies on it.
        db.execute('PRAGMA encrypted.user_version = $version');
      } finally {
        db.execute('DETACH DATABASE encrypted');
      }
    } finally {
      db.close();
    }
  }

  @override
  Map<String, int> rowCounts(String path, String? keyLiteral) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      if (keyLiteral != null) applySqlCipherKey(db, keyLiteral);
      return countRows(db);
    } finally {
      db.close();
    }
  }
}

/// Row count of every user table in [db] (schema "main").
Map<String, int> countRows(CommonDatabase db) {
  final tables = db
      .select("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
      .map((r) => r['name'] as String)
      .toList();
  return {
    for (final t in tables) t: db.select('SELECT count(*) AS c FROM "${t.replaceAll('"', '""')}"').first['c'] as int,
  };
}

enum DatabaseMigrationOutcome { notNeeded, migrated }

/// The migration failed; the original (unencrypted) database was kept.
class DatabaseMigrationException implements Exception {
  const DatabaseMigrationException(this.reason);
  final String reason;
  @override
  String toString() => 'DatabaseMigrationException($reason)';
}

/// One-time upgrade of an existing unencrypted database to SQLCipher.
///
/// Steps (never deletes the only copy of the data):
/// 1. export the plaintext DB into `<db>.encrypting` with the new key;
/// 2. verify every table's row count matches and the new file is not
///    plaintext;
/// 3. swap: rename `<db>` to `<db>.plaintext-old`, rename `<db>.encrypting`
///    to `<db>`, then delete `<db>.plaintext-old`.
///
/// [recover] makes an interrupted run safe: a leftover `.encrypting` file is
/// deleted (it was never swapped in), and a leftover `.plaintext-old` is
/// either deleted (swap had completed) or renamed back (swap had not).
class DatabaseEncryptionMigrator {
  DatabaseEncryptionMigrator(this.databaseFile, {SqlCipherEngine sqlCipher = const NativeSqlCipherEngine()})
      : _engine = sqlCipher;

  final File databaseFile;
  final SqlCipherEngine _engine;

  File get _tmp => File('${databaseFile.path}.encrypting');
  File get _old => File('${databaseFile.path}.plaintext-old');

  bool get needsMigration => isPlaintextSqliteFile(databaseFile);

  void recover() {
    if (_tmp.existsSync()) _tmp.deleteSync();
    if (_old.existsSync()) {
      if (databaseFile.existsSync() && !isPlaintextSqliteFile(databaseFile)) {
        // Swap completed; only the cleanup was interrupted.
        _old.deleteSync();
        _deleteSidecars(_old.path);
      } else if (!databaseFile.existsSync()) {
        // Interrupted between the two renames: put the original back.
        _old.renameSync(databaseFile.path);
      } else {
        // Both plaintext: the live file is authoritative and complete.
        _old.deleteSync();
      }
    }
  }

  DatabaseMigrationOutcome migrate(Uint8List key) {
    final keyLiteral = sqlCipherKeyLiteral(key);
    recover();
    if (!needsMigration) return DatabaseMigrationOutcome.notNeeded;
    AppLogger.event('database_encryption_migration_started');
    try {
      _engine.exportToEncrypted(databaseFile.path, _tmp.path, keyLiteral);
      if (!_tmp.existsSync() || isPlaintextSqliteFile(_tmp)) {
        throw const DatabaseMigrationException('export_not_encrypted');
      }
      final before = _engine.rowCounts(databaseFile.path, null);
      final after = _engine.rowCounts(_tmp.path, keyLiteral);
      if (!_sameCounts(before, after)) {
        throw const DatabaseMigrationException('row_count_mismatch');
      }
      // The plaintext DB was closed cleanly by the export, so any journal or
      // WAL file left now is stale; it must not be paired with the new file.
      _deleteSidecars(databaseFile.path);
      databaseFile.renameSync(_old.path);
      try {
        _tmp.renameSync(databaseFile.path);
      } catch (_) {
        _old.renameSync(databaseFile.path);
        rethrow;
      }
      try {
        _old.deleteSync();
      } catch (e) {
        // The swap is complete; recover() removes the old copy next launch.
        AppLogger.error('database_encryption_migration_cleanup', e);
      }
      AppLogger.event('database_encryption_migration_done');
      return DatabaseMigrationOutcome.migrated;
    } catch (e) {
      AppLogger.error('database_encryption_migration', e);
      try {
        if (_tmp.existsSync()) _tmp.deleteSync();
        if (!databaseFile.existsSync() && _old.existsSync()) _old.renameSync(databaseFile.path);
      } catch (cleanup) {
        AppLogger.error('database_encryption_migration_cleanup', cleanup);
      }
      if (e is DatabaseMigrationException) rethrow;
      throw DatabaseMigrationException(e.runtimeType.toString());
    }
  }

  static bool _sameCounts(Map<String, int> a, Map<String, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  static void _deleteSidecars(String path) {
    for (final suffix in const ['-journal', '-wal', '-shm']) {
      final f = File('$path$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }
}
