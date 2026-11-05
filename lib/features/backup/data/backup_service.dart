import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import '../../../core/config/app_info.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_encryption.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/security/encryption_keys.dart';
import '../../../core/storage/document_file_store.dart';
import '../../../core/storage/encrypted_document_file_store.dart';
import '../../../core/utils/app_clock.dart';
import 'backup_container.dart';

/// What a backup holds (shown before a restore).
class BackupCounts {
  const BackupCounts({required this.documents, required this.people, required this.files});
  final int documents;
  final int people;
  final int files;

  Map<String, Object?> toJson() => {'documents': documents, 'people': people, 'files': files};

  static BackupCounts fromJson(Object? json) {
    if (json is! Map) throw const InvalidBackupFileException('bad_manifest');
    int read(String k) {
      final v = json[k];
      if (v is! int || v < 0) throw const InvalidBackupFileException('bad_manifest');
      return v;
    }

    return BackupCounts(documents: read('documents'), people: read('people'), files: read('files'));
  }

  @override
  bool operator ==(Object other) =>
      other is BackupCounts && other.documents == documents && other.people == people && other.files == files;

  @override
  int get hashCode => Object.hash(documents, people, files);
}

/// `manifest.json`, the first entry of every backup.
class BackupManifest {
  const BackupManifest({
    required this.appVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.counts,
    required this.databaseKey,
  });

  static const app = 'medrecords';

  /// Written by this version. 2: document files may be in monthly folders
  /// (`files/medical_records/YYYY/MM/<name>`); 1: flat names only.
  static const format = 2;

  /// Formats this version can restore.
  static const readableFormats = {1, 2};

  final String appVersion;
  final int schemaVersion;
  final DateTime createdAt;
  final BackupCounts counts;

  /// Random key of the SQLCipher database copy inside this backup. Only
  /// ever stored inside the password-encrypted container.
  final Uint8List databaseKey;

  Uint8List toBytes() => utf8.encode(jsonEncode({
        'app': app,
        'format': format,
        'appVersion': appVersion,
        'schemaVersion': schemaVersion,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'counts': counts.toJson(),
        'databaseKey': base64Encode(databaseKey),
      }));

  static BackupManifest fromBytes(Uint8List bytes) {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const InvalidBackupFileException('bad_manifest');
    }
    if (json is! Map || json['app'] != app) throw const InvalidBackupFileException('not_a_backup');
    final fileFormat = json['format'];
    // A later layout: made by a newer version of the app.
    if (fileFormat is int && fileFormat > format) throw const NewerBackupException();
    if (!readableFormats.contains(fileFormat)) throw const InvalidBackupFileException('unsupported_version');
    final schema = json['schemaVersion'];
    final created = DateTime.tryParse('${json['createdAt']}');
    final key = json['databaseKey'];
    if (schema is! int || schema < 1 || created == null || key is! String) {
      throw const InvalidBackupFileException('bad_manifest');
    }
    final Uint8List keyBytes;
    try {
      keyBytes = base64Decode(key);
    } on FormatException {
      throw const InvalidBackupFileException('bad_manifest');
    }
    if (keyBytes.length != 32) throw const InvalidBackupFileException('bad_manifest');
    return BackupManifest(
      appVersion: '${json['appVersion']}',
      schemaVersion: schema,
      createdAt: created,
      counts: BackupCounts.fromJson(json['counts']),
      databaseKey: keyBytes,
    );
  }
}

/// The backup comes from a newer version of the app (newer database
/// schema). Restoring it could lose data, so it is refused.
class NewerBackupException implements Exception {
  const NewerBackupException();
  @override
  String toString() => 'NewerBackupException';
}

/// What the user confirms before a restore.
abstract interface class RestorePreview {
  BackupCounts get counts;
  DateTime get createdAt;
}

/// A decrypted, validated and staged backup, waiting for the user's
/// confirmation. Staged data stays encrypted on disk (SQLCipher database,
/// AES-GCM files) in the app-private work directory.
class PreparedRestore implements RestorePreview {
  PreparedRestore._(this.manifest, this.counts, this._staging, this._db, this._refs);

  final BackupManifest manifest;

  /// Counted in the staged database after any schema upgrade.
  @override
  final BackupCounts counts;

  @override
  DateTime get createdAt => manifest.createdAt;
  final Directory _staging;
  final File _db;
  final List<String> _refs;
}

/// Creates and restores password-encrypted backups (`.mrbak`).
class BackupService {
  BackupService({
    required AppDatabase database,
    required EncryptedDocumentFileStore fileStore,
    required this.workDir,
    this.kdf = KdfParams.recommended,
    DateTime Function()? now,
    this.appVersion = AppInfo.version,
  })  : _db = database,
        _files = fileStore,
        _now = now ?? appNow;

  final AppDatabase _db;
  final EncryptedDocumentFileStore _files;

  /// App-private directory for intermediate (always encrypted) files.
  final Directory workDir;
  final KdfParams kdf;
  final String appVersion;
  final DateTime Function() _now;

  static final _random = Random.secure();
  static const _dbEntry = 'database.sqlcipher';
  static const _manifestEntry = 'manifest.json';
  static const _filePrefix = 'files/';

  String fileNameFor(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'MedRecords-backup-${date.year}-${two(date.month)}-${two(date.day)}.mrbak';
  }

  /// Writes a backup of every record and document into [outputDir]
  /// (earlier backups there are deleted first) and returns the file.
  Future<File> createBackup(String password, {required Directory outputDir}) async {
    if (password.length < BackupFormat.minPasswordLength) throw ArgumentError('Password too short');
    await workDir.create(recursive: true);
    await _clearDir(outputDir);
    await outputDir.create(recursive: true);

    final exportKey = _randomBytes(32);
    final export = File(_join(workDir.path, 'export-${bytesToHex(_randomBytes(8))}.db'));
    final target = File(_join(outputDir.path, fileNameFor(_now())));
    final partial = File('${target.path}.partial');
    BackupWriter? writer;
    try {
      // 1. Consistent copy of the database, encrypted with a one-off key.
      final (:counts, :refs, :schema) = await _exportDatabase(export, exportKey);
      final present = [for (final r in refs) if (await _files.exists(r)) r];
      final manifest = BackupManifest(
        appVersion: appVersion,
        schemaVersion: schema,
        createdAt: _now(),
        counts: BackupCounts(documents: counts.documents, people: counts.people, files: present.length),
        databaseKey: exportKey,
      );
      // 2. Everything is encrypted with the password key as it is written.
      writer = await BackupWriter.create(partial, password, kdf: kdf);
      await writer.addEntry(_manifestEntry, manifest.toBytes());
      await writer.addEntry(_dbEntry, await export.readAsBytes());
      for (final ref in present) {
        await writer.addEntry('$_filePrefix$ref', await _files.read(ref));
      }
      await writer.close();
      writer = null;
      await partial.rename(target.path);
      AppLogger.event('backup_created');
      return target;
    } catch (e) {
      AppLogger.error('backup_create', e);
      await writer?.abort();
      await _deleteQuietly(partial);
      rethrow;
    } finally {
      await _deleteQuietly(export);
      await _deleteQuietly(File('${export.path}-journal'));
    }
  }

  Future<({BackupCounts counts, List<String> refs, int schema})> _exportDatabase(File export, Uint8List key) async {
    await _db.customStatement('ATTACH DATABASE ? AS mr_export KEY ?', [export.path, sqlCipherKeyLiteral(key)]);
    try {
      await _db.customSelect("SELECT sqlcipher_export('mr_export')").get();
      // Developer-only extraction runs (v23) never leave the phone.
      for (final t in developerOnlyTables) {
        await _db.customStatement('DELETE FROM mr_export."$t"');
      }
      final schema = await _userVersion('main');
      await _db.customStatement('PRAGMA mr_export.user_version = $schema');
      final documents = await _count('mr_export.documents');
      final people = await _count('mr_export.people');
      final refs = (await _db.customSelect(referencedFilesSql('mr_export')).get())
          .map((r) => r.read<String>('file_path'))
          .where(DocumentRefs.isValid)
          .toSet()
          .toList();
      return (counts: BackupCounts(documents: documents, people: people, files: refs.length), refs: refs, schema: schema);
    } finally {
      await _db.customStatement('DETACH DATABASE mr_export');
    }
  }

  /// Decrypts and validates [backup] into a staging area without touching
  /// the current records. Throws [WrongBackupPasswordException],
  /// [InvalidBackupFileException], [DamagedBackupException] or
  /// [NewerBackupException].
  Future<PreparedRestore> prepareRestore(File backup, String password) async {
    await workDir.create(recursive: true);
    final staging = Directory(_join(workDir.path, 'restore-${bytesToHex(_randomBytes(8))}'));
    final stagedFiles = _files.withRoot(Directory(_join(staging.path, 'files')));
    final stagedDb = File(_join(staging.path, 'restore.db'));
    try {
      final reader = await BackupReader.open(backup, password);
      await staging.create(recursive: true);
      BackupManifest? manifest;
      var hasDb = false;
      final refs = <String>[];
      await for (final entry in reader.entries()) {
        if (manifest == null) {
          if (entry.name != _manifestEntry) throw const InvalidBackupFileException('bad_manifest');
          manifest = BackupManifest.fromBytes(entry.data);
          if (manifest.schemaVersion > _db.schemaVersion) throw const NewerBackupException();
        } else if (entry.name == _dbEntry && !hasDb) {
          await stagedDb.writeAsBytes(entry.data, flush: true);
          hasDb = true;
        } else if (entry.name.startsWith(_filePrefix)) {
          final ref = entry.name.substring(_filePrefix.length);
          // Flat (older versions) or monthly; anything else could escape
          // the store. writeRef creates the monthly folders in staging.
          if (!DocumentRefs.isValid(ref) || refs.contains(ref)) {
            throw const InvalidBackupFileException('bad_entry');
          }
          await stagedFiles.writeRef(ref, entry.data);
          refs.add(ref);
        } else {
          throw const InvalidBackupFileException('bad_entry');
        }
      }
      if (manifest == null || !hasDb || refs.length != manifest.counts.files) {
        throw const InvalidBackupFileException('incomplete');
      }
      final counts = await _checkAndUpgradeStagedDb(stagedDb, manifest);
      if (counts.documents != manifest.counts.documents || counts.people != manifest.counts.people) {
        throw const InvalidBackupFileException('count_mismatch');
      }
      return PreparedRestore._(manifest, BackupCounts(documents: counts.documents, people: counts.people, files: refs.length), staging, stagedDb, refs);
    } catch (e) {
      AppLogger.error('backup_prepare_restore', e);
      await _deleteDirQuietly(staging);
      rethrow;
    }
  }

  /// Verifies the staged database opens with its key, refuses a newer
  /// schema, runs the app's migrations on an older one, and counts rows.
  Future<BackupCounts> _checkAndUpgradeStagedDb(File file, BackupManifest manifest) async {
    final literal = sqlCipherKeyLiteral(manifest.databaseKey);
    final int version;
    try {
      final raw = sql.sqlite3.open(file.path);
      try {
        applySqlCipherKey(raw, literal);
        version = raw.userVersion;
      } finally {
        raw.close();
      }
    } on sql.SqliteException {
      throw const InvalidBackupFileException('database_unreadable');
    }
    if (version > _db.schemaVersion) throw const NewerBackupException();
    if (version < 1) throw const InvalidBackupFileException('database_unreadable');

    final previous = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final staged = AppDatabase(NativeDatabase(file, setup: (db) => applySqlCipherKey(db, literal)));
    try {
      // Opening runs onUpgrade for an older schema (same code as the app).
      final documents = await _countIn(staged, 'documents');
      final people = await _countIn(staged, 'people');
      return BackupCounts(documents: documents, people: people, files: 0);
    } finally {
      await staged.close();
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = previous;
    }
  }

  /// Replaces all records and documents with the staged backup.
  ///
  /// Order keeps the previous data until the restore has fully succeeded:
  /// 1. staged (encrypted) files are moved next to the current ones (new
  ///    random names never clash with other records' files);
  /// 2. one database transaction deletes the old rows and copies the
  ///    restored rows — if it fails, nothing changes and the moved files
  ///    are removed again;
  /// 3. only then are files no longer referenced deleted.
  Future<BackupCounts> applyRestore(PreparedRestore restore) async {
    final stagedFiles = _files.withRoot(Directory(_join(restore._staging.path, 'files')));
    final before = (await _files.listRefs()).toSet();
    final added = <String>[];
    try {
      for (final ref in restore._refs) {
        await stagedFiles.moveTo(_files, ref);
        if (!before.contains(ref)) added.add(ref);
      }
      await _replaceRows(restore);
    } catch (e) {
      AppLogger.error('backup_apply_restore', e);
      for (final ref in added) {
        await _files.delete(ref).catchError((_) {});
      }
      rethrow;
    }
    _db.markTablesUpdated(_db.allTables);
    AppLogger.event('backup_restored');

    // Cleanup (flat and monthly files); failures only leave unreferenced
    // encrypted files behind, which the startup sweep quarantines.
    try {
      final referenced = (await _db.customSelect(referencedFilesSql()).get())
          .map((r) => r.read<String>('file_path'))
          .toSet();
      for (final ref in await _files.listRefs()) {
        if (!referenced.contains(ref)) await _files.delete(ref);
      }
    } catch (e) {
      AppLogger.error('backup_restore_cleanup', e);
    }
    await _deleteDirQuietly(restore._staging);
    return BackupCounts(
      documents: await _count('documents'),
      people: await _count('people'),
      files: restore._refs.length,
    );
  }

  Future<void> _replaceRows(PreparedRestore restore) async {
    final literal = sqlCipherKeyLiteral(restore.manifest.databaseKey);
    await _db.customStatement('ATTACH DATABASE ? AS mr_restore KEY ?', [restore._db.path, literal]);
    try {
      // Developer-only tables (v23) are not restored: runs of the records
      // being replaced are deleted, and a backup holds none.
      final tables = [
        for (final t in _db.allTables)
          if (!developerOnlyTables.contains(t.actualTableName)) t.actualTableName,
      ];
      final columns = <String, List<String>>{};
      for (final t in tables) {
        final live = await _columns('main', t);
        final restored = (await _columns('mr_restore', t)).toSet();
        columns[t] = [for (final c in live) if (restored.contains(c)) c];
      }
      await _db.transaction(() async {
        for (final t in developerOnlyTables) {
          await _db.customStatement('DELETE FROM main."$t"');
        }
        for (final t in tables.reversed) {
          await _db.customStatement('DELETE FROM main."$t"');
        }
        for (final t in tables) {
          final cols = columns[t]!.map((c) => '"$c"').join(', ');
          if (cols.isEmpty) continue;
          await _db.customStatement('INSERT INTO main."$t" ($cols) SELECT $cols FROM mr_restore."$t"');
        }
        // A cloud check that was running when the backup was made is sent
        // again (v22); finished results are kept as the cache.
        await _db.customStatement("UPDATE main.page_verifications SET status = 'pending' WHERE status = 'running'");
      });
    } finally {
      await _db.customStatement('DETACH DATABASE mr_restore');
    }
  }

  /// Deletes the staged data of a restore the user cancelled.
  Future<void> discardRestore(PreparedRestore restore) => _deleteDirQuietly(restore._staging);

  /// Removes leftovers of an interrupted backup or restore (all encrypted).
  Future<void> cleanUpLeftovers() async {
    if (!await workDir.exists()) return;
    await for (final e in workDir.list()) {
      try {
        await e.delete(recursive: true);
      } catch (_) {
        // In use; next launch.
      }
    }
  }

  Future<List<String>> _columns(String schema, String table) async =>
      (await _db.customSelect('PRAGMA $schema.table_info("$table")').get()).map((r) => r.read<String>('name')).toList();

  Future<int> _userVersion(String schema) async =>
      (await _db.customSelect('PRAGMA $schema.user_version').getSingle()).data.values.first as int;

  Future<int> _count(String table) => _countIn(_db, table);

  static Future<int> _countIn(AppDatabase db, String table) async =>
      (await db.customSelect('SELECT count(*) AS c FROM $table').getSingle()).read<int>('c');

  static Uint8List _randomBytes(int n) => Uint8List.fromList(List.generate(n, (_) => _random.nextInt(256)));

  static String _join(String dir, String name) => '$dir${Platform.pathSeparator}$name';

  static Future<void> _clearDir(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final e in dir.list()) {
      try {
        await e.delete(recursive: true);
      } catch (_) {
        // In use by another app (share target); removed next time.
      }
    }
  }

  static Future<void> _deleteQuietly(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static Future<void> _deleteDirQuietly(Directory d) async {
    try {
      if (await d.exists()) await d.delete(recursive: true);
    } catch (_) {}
  }
}
