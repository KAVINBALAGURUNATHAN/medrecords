import 'dart:io';
import 'dart:typed_data';

import '../database/app_database.dart';
import '../database/database_encryption.dart';
import '../storage/encrypted_document_file_store.dart';
import '../perf/frame_stats.dart';
import '../utils/app_clock.dart';
import 'app_logger.dart';
import 'encryption_keys.dart';
import 'secret_store.dart';

/// Why the records could not be opened. No data was deleted in any case.
enum StartupFailureKind {
  /// The secure store (Keystore / Keychain) could not be read.
  keyStoreUnavailable,

  /// An encrypted database exists but its key is missing from the secure
  /// store (e.g. the OS cleared the app's keys). A new key is never created
  /// in this case.
  keyMissing,

  /// Converting the old unencrypted database failed; it was kept as it was.
  migrationFailed,

  /// The database could not be opened with its key.
  openFailed,
}

sealed class StartupResult {
  const StartupResult();
}

class SecureStorageReady extends StartupResult {
  const SecureStorageReady({required this.database, required this.files, required this.databaseFile});
  final AppDatabase database;
  final EncryptedDocumentFileStore files;
  final File databaseFile;
}

class StartupFailure extends StartupResult {
  const StartupFailure(this.kind);
  final StartupFailureKind kind;
}

/// Opens the encrypted database and document store, upgrading data stored
/// by older versions of the app (unencrypted database / files) first.
///
/// [openDatabase] is injectable for tests; the app uses
/// [AppDatabase.openEncrypted].
Future<StartupResult> openSecureStorage({
  required Directory supportDir,
  required SecretStore secrets,
  SqlCipherEngine engine = const NativeSqlCipherEngine(),
  AppDatabase Function(File file, Uint8List key)? openDatabase,
}) async {
  final sep = Platform.pathSeparator;
  final dbFile = File('${supportDir.path}$sep${AppDatabase.fileName}');
  final keys = EncryptionKeyManager(secrets);
  final migrator = DatabaseEncryptionMigrator(dbFile, sqlCipher: engine);

  try {
    migrator.recover();
  } catch (e) {
    AppLogger.error('database_migration_recover', e);
    return const StartupFailure(StartupFailureKind.migrationFailed);
  }

  final Uint8List dbKey;
  try {
    final encryptedExists = dbFile.existsSync() && !migrator.needsMigration;
    if (encryptedExists) {
      final existing = await keys.readDatabaseKey();
      if (existing == null) return const StartupFailure(StartupFailureKind.keyMissing);
      dbKey = existing;
    } else {
      dbKey = await keys.getOrCreateDatabaseKey();
    }
  } catch (e) {
    AppLogger.error('database_key', e);
    return const StartupFailure(StartupFailureKind.keyStoreUnavailable);
  }

  FrameStats.mark('ss_db_key');
  if (migrator.needsMigration) {
    try {
      migrator.migrate(dbKey);
    } catch (e) {
      // Logged by the migrator (error type only). The old DB is untouched.
      return const StartupFailure(StartupFailureKind.migrationFailed);
    }
  }

  final database = (openDatabase ?? (f, k) => AppDatabase.openEncrypted(file: f, key: k))(dbFile, dbKey);
  try {
    // Forces the connection open: applies the key, verifies it and runs
    // pending schema migrations now rather than on the first screen.
    await database.customSelect('SELECT count(*) FROM sqlite_master').get();
  } catch (e) {
    AppLogger.error('database_open', e);
    await database.close().catchError((_) {});
    return const StartupFailure(StartupFailureKind.openFailed);
  }

  FrameStats.mark('ss_db_open');
  final EncryptedDocumentFileStore files;
  try {
    final fileKey = await keys.getOrCreateFileKey();
    files = EncryptedDocumentFileStore(Directory('${supportDir.path}${sep}documents'), fileKey);
  } catch (e) {
    AppLogger.error('file_key', e);
    await database.close().catchError((_) {});
    return const StartupFailure(StartupFailureKind.keyStoreUnavailable);
  }

  FrameStats.mark('ss_file_key');
  // Files saved before encryption existed. Failures are logged and retried
  // on the next launch; such files stay readable meanwhile.
  try {
    await files.encryptLegacyFiles();
  } catch (e) {
    AppLogger.error('document_files_migration', e);
  }

  FrameStats.mark('ss_legacy_files');
  // Leftovers of a crash during an import, delete or restore. Never fatal.
  try {
    await recoverDocumentStorage(database: database, files: files);
  } catch (e) {
    AppLogger.error('document_storage_sweep', e);
  }

  FrameStats.mark('ss_storage_sweep');
  return SecureStorageReady(database: database, files: files, databaseFile: dbFile);
}

/// Startup sweep of the document store against the database (see
/// [EncryptedDocumentFileStore.sweep]). When the referenced paths cannot be
/// read, only temp files and expired quarantine are cleaned.
Future<StorageSweepReport> recoverDocumentStorage({
  required AppDatabase database,
  required EncryptedDocumentFileStore files,
  DateTime Function() now = appNow,
}) async {
  Set<String>? referenced;
  try {
    referenced = {
      for (final r in await database.customSelect('SELECT file_path FROM documents').get()) r.read<String>('file_path'),
    };
  } catch (e) {
    AppLogger.error('document_storage_sweep_query', e);
  }
  return files.sweep(referenced: referenced, now: now());
}
