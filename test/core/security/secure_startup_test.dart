import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/config/app_info.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/database/database_encryption.dart';
import 'package:medrecords/core/security/encryption_keys.dart';
import 'package:medrecords/core/security/secure_startup.dart';
import 'package:medrecords/core/storage/encrypted_document_file_store.dart';

import '../../helpers/memory_secret_store.dart';

/// The startup sequence on the host. On a phone the only differences are
/// the secure store (Keystore / Keychain) and drift's background isolate,
/// replaced here by an in-memory store and a same-isolate connection.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory support;
  late MemorySecretStore secrets;

  AppDatabase open(File f, Uint8List k) =>
      AppDatabase(NativeDatabase(f, setup: (d) => applySqlCipherKey(d, sqlCipherKeyLiteral(k))));

  setUp(() async {
    support = await Directory.systemTemp.createTemp('medrecords_startup');
    secrets = MemorySecretStore();
  });

  tearDown(() => support.delete(recursive: true));

  File dbFile() => File('${support.path}${Platform.pathSeparator}${AppDatabase.fileName}');

  test('first run: creates keys and an encrypted database', () async {
    final result = await openSecureStorage(supportDir: support, secrets: secrets, openDatabase: open);
    expect(result, isA<SecureStorageReady>());
    final ready = result as SecureStorageReady;
    await ready.database.into(ready.database.people).insert(PeopleCompanion.insert(name: 'Synthetic'));
    await ready.database.close();
    expect(isPlaintextSqliteFile(dbFile()), isFalse);
    expect(secrets.values.keys, containsAll([EncryptionKeyManager.databaseKeyName, EncryptionKeyManager.fileKeyName]));

    // Second launch opens the same data with the stored key.
    final again = await openSecureStorage(supportDir: support, secrets: secrets, openDatabase: open) as SecureStorageReady;
    expect(await again.database.select(again.database.people).get(), hasLength(1));
    await again.database.close();
  });

  test('upgrade: plaintext database and files from an older version are encrypted', () async {
    final legacy = AppDatabase(NativeDatabase(dbFile()));
    await legacy.into(legacy.documents).insert(DocumentsCompanion.insert(
          documentType: 'prescription',
          title: 'Synthetic old record',
          filePath: '${'c' * 32}.pdf',
          fileKind: 'pdf',
        ));
    await legacy.close();
    final docs = Directory('${support.path}${Platform.pathSeparator}documents')..createSync();
    final legacyFile = File('${docs.path}${Platform.pathSeparator}${'c' * 32}.pdf')
      ..writeAsBytesSync('%PDF-1.4 synthetic'.codeUnits);
    expect(isPlaintextSqliteFile(dbFile()), isTrue);

    final ready = await openSecureStorage(supportDir: support, secrets: secrets, openDatabase: open) as SecureStorageReady;
    expect(isPlaintextSqliteFile(dbFile()), isFalse);
    expect((await ready.database.select(ready.database.documents).get()).single.title, 'Synthetic old record');
    expect(EncryptedDocumentFileStore.isEncrypted(legacyFile.readAsBytesSync()), isTrue);
    expect(await ready.files.read('${'c' * 32}.pdf'), '%PDF-1.4 synthetic'.codeUnits);
    await ready.database.close();
  });

  test('encrypted database whose key is missing: error, and no new key or data loss', () async {
    final first = await openSecureStorage(supportDir: support, secrets: secrets, openDatabase: open) as SecureStorageReady;
    await first.database.close();
    final before = dbFile().readAsBytesSync();
    secrets.values.remove(EncryptionKeyManager.databaseKeyName);

    final result = await openSecureStorage(supportDir: support, secrets: secrets, openDatabase: open);
    expect((result as StartupFailure).kind, StartupFailureKind.keyMissing);
    expect(secrets.values.containsKey(EncryptionKeyManager.databaseKeyName), isFalse);
    expect(dbFile().readAsBytesSync(), before);
  });

  test('unreadable secure store: error, nothing created', () async {
    secrets.failReads = true;
    final result = await openSecureStorage(supportDir: support, secrets: secrets, openDatabase: open);
    expect((result as StartupFailure).kind, StartupFailureKind.keyStoreUnavailable);
    expect(dbFile().existsSync(), isFalse);
  });

  test('failed migration keeps the plaintext database and reports it', () async {
    final legacy = AppDatabase(NativeDatabase(dbFile()));
    await legacy.into(legacy.people).insert(PeopleCompanion.insert(name: 'Synthetic'));
    await legacy.close();
    final before = dbFile().readAsBytesSync();

    final result = await openSecureStorage(
      supportDir: support,
      secrets: secrets,
      engine: _BrokenEngine(),
      openDatabase: open,
    );
    expect((result as StartupFailure).kind, StartupFailureKind.migrationFailed);
    expect(dbFile().readAsBytesSync(), before);
  });

  test('AppInfo.version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(AppInfo.version, version);
  });
}

class _BrokenEngine implements SqlCipherEngine {
  @override
  void exportToEncrypted(String plainPath, String encryptedPath, String keyLiteral) =>
      throw const FileSystemException('no space');

  @override
  Map<String, int> rowCounts(String path, String? keyLiteral) => const {};
}
