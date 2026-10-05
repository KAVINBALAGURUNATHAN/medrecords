import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/database/database_encryption.dart';
import 'package:medrecords/core/security/encryption_keys.dart';
import 'package:sqlite3/sqlite3.dart';

/// Runs on the host with the SQLCipher build of package:sqlite3 (pubspec
/// hooks: source: sqlcipher), so the real export path is exercised here.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late File dbFile;
  final key = Uint8List.fromList(List.generate(32, (i) => i * 7 % 256));
  final literal = sqlCipherKeyLiteral(key);

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_dbenc');
    dbFile = File('${tmp.path}${Platform.pathSeparator}medrecords.sqlite');
  });

  tearDown(() async {
    await tmp.delete(recursive: true);
  });

  /// A plaintext database (current schema) like older app versions wrote (synthetic data).
  Future<void> createPlaintextDb({int documents = 3}) async {
    final db = AppDatabase(NativeDatabase(dbFile));
    await db.into(db.people).insert(PeopleCompanion.insert(name: 'Test Person'));
    for (var i = 0; i < documents; i++) {
      await db.into(db.documents).insert(DocumentsCompanion.insert(
            documentType: 'prescription',
            title: 'Synthetic $i',
            filePath: '${'a' * 31}$i.pdf',
            fileKind: 'pdf',
          ));
    }
    await db.close();
  }

  test('detects plaintext by the SQLite header', () async {
    expect(isPlaintextSqliteFile(dbFile), isFalse); // missing
    await createPlaintextDb();
    expect(isPlaintextSqliteFile(dbFile), isTrue);
  });

  test('migrates a plaintext database: encrypted, same rows, schema version kept, no plaintext left', () async {
    await createPlaintextDb(documents: 5);
    final migrator = DatabaseEncryptionMigrator(dbFile);
    expect(migrator.needsMigration, isTrue);

    expect(migrator.migrate(key), DatabaseMigrationOutcome.migrated);
    expect(isPlaintextSqliteFile(dbFile), isFalse);
    expect(File('${dbFile.path}.encrypting').existsSync(), isFalse);
    expect(File('${dbFile.path}.plaintext-old').existsSync(), isFalse);
    final bytes = dbFile.readAsBytesSync();
    expect(String.fromCharCodes(bytes).contains('Synthetic'), isFalse);

    // Without the key it is unreadable.
    final noKey = sqlite3.open(dbFile.path);
    expect(() => noKey.select('SELECT count(*) FROM sqlite_master'), throwsA(isA<SqliteException>()));
    noKey.close();

    // With the key, Drift opens it at the same schema version without re-running migrations.
    final db = AppDatabase(NativeDatabase(dbFile, setup: (d) => applySqlCipherKey(d, literal)));
    expect(await db.select(db.documents).get(), hasLength(5));
    expect(await db.select(db.people).get(), hasLength(1));
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, db.schemaVersion);
    await db.close();

    // Second run: nothing to do.
    expect(DatabaseEncryptionMigrator(dbFile).migrate(key), DatabaseMigrationOutcome.notNeeded);
  });

  test('wrong key is rejected when opening', () async {
    await createPlaintextDb();
    DatabaseEncryptionMigrator(dbFile).migrate(key);
    final other = sqlite3.open(dbFile.path);
    expect(() => applySqlCipherKey(other, sqlCipherKeyLiteral(Uint8List(32))), throwsA(isA<SqliteException>()));
    other.close();
  });

  test('a failing export keeps the original database untouched', () async {
    await createPlaintextDb();
    final original = dbFile.readAsBytesSync();
    final migrator = DatabaseEncryptionMigrator(dbFile, sqlCipher: _FailingExportEngine());
    expect(() => migrator.migrate(key), throwsA(isA<DatabaseMigrationException>()));
    expect(dbFile.readAsBytesSync(), original);
    expect(File('${dbFile.path}.encrypting').existsSync(), isFalse);
  });

  test('a row-count mismatch aborts the swap', () async {
    await createPlaintextDb();
    final original = dbFile.readAsBytesSync();
    final migrator = DatabaseEncryptionMigrator(dbFile, sqlCipher: _MiscountingEngine());
    expect(
      () => migrator.migrate(key),
      throwsA(isA<DatabaseMigrationException>().having((e) => e.reason, 'reason', 'row_count_mismatch')),
    );
    expect(dbFile.readAsBytesSync(), original);
    expect(File('${dbFile.path}.encrypting').existsSync(), isFalse);
  });

  group('recover after an interrupted run', () {
    test('leftover temp export is discarded', () async {
      await createPlaintextDb();
      File('${dbFile.path}.encrypting').writeAsStringSync('partial');
      DatabaseEncryptionMigrator(dbFile).recover();
      expect(File('${dbFile.path}.encrypting').existsSync(), isFalse);
      expect(isPlaintextSqliteFile(dbFile), isTrue);
    });

    test('crash between the renames puts the original back', () async {
      await createPlaintextDb();
      final original = dbFile.readAsBytesSync();
      dbFile.renameSync('${dbFile.path}.plaintext-old');
      DatabaseEncryptionMigrator(dbFile).recover();
      expect(dbFile.readAsBytesSync(), original);
      expect(File('${dbFile.path}.plaintext-old').existsSync(), isFalse);
    });

    test('crash after the swap deletes the old plaintext copy', () async {
      await createPlaintextDb();
      final plain = dbFile.readAsBytesSync();
      DatabaseEncryptionMigrator(dbFile).migrate(key);
      File('${dbFile.path}.plaintext-old').writeAsBytesSync(plain);
      DatabaseEncryptionMigrator(dbFile).recover();
      expect(File('${dbFile.path}.plaintext-old').existsSync(), isFalse);
      expect(isPlaintextSqliteFile(dbFile), isFalse);
    });
  });

  test('no database yet: nothing to migrate', () {
    expect(DatabaseEncryptionMigrator(dbFile).migrate(key), DatabaseMigrationOutcome.notNeeded);
    expect(dbFile.existsSync(), isFalse);
  });
}

class _FailingExportEngine implements SqlCipherEngine {
  @override
  void exportToEncrypted(String plainPath, String encryptedPath, String keyLiteral) {
    File(encryptedPath).writeAsStringSync('half written');
    throw const FileSystemException('disk full');
  }

  @override
  Map<String, int> rowCounts(String path, String? keyLiteral) => const {};
}

class _MiscountingEngine implements SqlCipherEngine {
  final _real = const NativeSqlCipherEngine();

  @override
  void exportToEncrypted(String plainPath, String encryptedPath, String keyLiteral) =>
      _real.exportToEncrypted(plainPath, encryptedPath, keyLiteral);

  @override
  Map<String, int> rowCounts(String path, String? keyLiteral) {
    final counts = _real.rowCounts(path, keyLiteral);
    return keyLiteral == null ? counts : {...counts, 'documents': (counts['documents'] ?? 0) - 1};
  }
}
