import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/dart.dart';
import 'package:cryptography/cryptography.dart';

import '../security/app_logger.dart';
import '../utils/app_clock.dart';
import 'document_file_store.dart';

/// The stored file could not be decrypted (wrong key, damaged or modified).
class DocumentDecryptionException implements Exception {
  const DocumentDecryptionException();
  @override
  String toString() => 'DocumentDecryptionException';
}

/// The encrypted copy read back after writing did not match the original.
/// Nothing was stored under the reference.
class DocumentWriteVerificationException implements Exception {
  const DocumentWriteVerificationException();
  @override
  String toString() => 'DocumentWriteVerificationException';
}

/// Result of [EncryptedDocumentFileStore.encryptLegacyFiles].
class FileMigrationReport {
  const FileMigrationReport({required this.encrypted, required this.failed});
  final int encrypted;
  final int failed;
}

/// Result of [EncryptedDocumentFileStore.sweep].
class StorageSweepReport {
  const StorageSweepReport({
    required this.tempFilesDeleted,
    required this.quarantined,
    required this.purged,
    required this.skippedEmptyDatabase,
  });
  final int tempFilesDeleted;
  final int quarantined;
  final int purged;

  /// Unreferenced files were left alone because the database has no
  /// documents while files exist (possibly a reset or the wrong database).
  final bool skippedEmptyDatabase;
}

/// Document originals encrypted at rest with AES-256-GCM.
///
/// File layout: `MRENC` 0x01 | 12-byte random nonce | ciphertext | 16-byte tag.
/// The reference (the '/'-separated relative path, e.g.
/// `medical_records/2026/10/<32 hex>.pdf`) is authenticated as associated
/// data, so a file cannot be swapped in or moved under another name. The
/// 256-bit key comes from the OS secure store (EncryptionKeyManager) and is
/// never written to disk by this class.
///
/// New files are filed in monthly folders; flat files of older versions keep
/// their reference (see [DocumentRefs]). [read] decrypts into memory only; no
/// plaintext temp file is written. Flat files stored before encryption
/// existed are plaintext until [encryptLegacyFiles] converts them; [read]
/// returns those as they are. Plaintext under a monthly name is refused.
class EncryptedDocumentFileStore implements DocumentFileStore {
  EncryptedDocumentFileStore(this.root, Uint8List key)
      : _key = Uint8List.fromList(key) {
    if (key.length != 32) throw ArgumentError('Key must be 32 bytes');
  }

  /// Must be app-private, e.g. getApplicationSupportDirectory()/documents.
  final Directory root;
  final Uint8List _key;

  static const magic = [0x4D, 0x52, 0x45, 0x4E, 0x43, 0x01]; // "MRENC" v1
  static const _nonceLength = 12;
  static const _macLength = 16;
  static const _minSealedLength = 6 + _nonceLength + _macLength;
  static const _tmpSuffix = '.tmp';

  /// Unreferenced files younger than this are never quarantined.
  static const orphanMinAge = Duration(hours: 24);

  /// Quarantined files are deleted after this long.
  static const quarantineRetention = Duration(days: 30);

  static final _random = Random.secure();

  @override
  Future<String> importCopy(String sourcePath, {required String extension, DateTime? at}) async {
    final ref = DocumentRefs.create(at ?? appNow(), extension);
    await writeRef(ref, await File(sourcePath).readAsBytes());
    return ref;
  }

  /// Stores [plain] encrypted under [ref] (a valid reference). Written to a
  /// temp file, read back and decrypted to verify it, then renamed, so a
  /// crash or a bad write never leaves a partial or unreadable file under a
  /// real reference. Replaces an existing file with the same ref.
  Future<void> writeRef(String ref, Uint8List plain) async {
    final target = File(_pathFor(ref));
    await target.parent.create(recursive: true);
    final sealed = await encryptBytes(_key, plain, ref);
    final tmp = File('${target.path}$_tmpSuffix');
    try {
      await tmp.writeAsBytes(sealed, flush: true);
      final Uint8List check;
      try {
        check = await decryptBytes(_key, await tmp.readAsBytes(), ref);
      } on DocumentDecryptionException {
        throw const DocumentWriteVerificationException();
      }
      if (check.length != plain.length || !_equal(check, plain)) {
        throw const DocumentWriteVerificationException();
      }
      await tmp.rename(target.path);
    } catch (_) {
      await _deleteQuietly(tmp);
      rethrow;
    }
  }

  @override
  Future<Uint8List> read(String ref) async {
    final bytes = await File(_pathFor(ref)).readAsBytes();
    if (!isEncrypted(bytes)) {
      // Plaintext is only expected in flat files of older versions.
      if (DocumentRefs.isLegacy(ref)) return bytes;
      throw const DocumentDecryptionException();
    }
    return decryptBytes(_key, bytes, ref);
  }

  Future<bool> exists(String ref) => File(_pathFor(ref)).exists();

  /// A store in [dir] that uses the same key (restore staging).
  EncryptedDocumentFileStore withRoot(Directory dir) => EncryptedDocumentFileStore(dir, _key);

  @override
  Future<void> delete(String ref) async {
    final file = File(_pathFor(ref));
    if (await file.exists()) await file.delete();
  }

  /// All stored references: flat files at the top level and monthly files
  /// under `medical_records/`. Temp files, quarantined files and anything
  /// that is not a valid reference are left out.
  Future<List<String>> listRefs() async {
    if (!await root.exists()) return const [];
    final refs = <String>[];
    await for (final e in root.list(followLinks: false)) {
      if (e is File && DocumentRefs.isLegacy(_nameOf(e.path))) refs.add(_nameOf(e.path));
    }
    final monthly = Directory(_join(root.path, const [DocumentRefs.folder]));
    if (await monthly.exists()) {
      await for (final e in monthly.list(recursive: true, followLinks: false)) {
        if (e is! File) continue;
        final ref = _relative(e.path);
        if (ref != null && DocumentRefs.monthly.hasMatch(ref)) refs.add(ref);
      }
    }
    return refs;
  }

  /// Moves the stored file [ref] from this store into [target]'s directory
  /// (same filesystem; the key must be the same). Used by restore.
  Future<void> moveTo(EncryptedDocumentFileStore target, String ref) async {
    final to = File(target._pathFor(ref));
    await to.parent.create(recursive: true);
    await File(_pathFor(ref)).rename(to.path);
  }

  /// Encrypts every flat (top-level) file that is still plaintext; only the
  /// 6-byte header of each file is read to decide. Idempotent and
  /// resumable: encrypted files are skipped, a leftover temp file from an
  /// interrupted run is discarded, and each original is only replaced (by an
  /// atomic rename) after its encrypted copy was read back and verified.
  /// Monthly folders only ever hold encrypted files and are not visited.
  Future<FileMigrationReport> encryptLegacyFiles() async {
    if (!await root.exists()) return const FileMigrationReport(encrypted: 0, failed: 0);
    var encrypted = 0;
    var failed = 0;
    // Snapshot first: this loop creates and renames files in the directory.
    final entities = await root.list(followLinks: false).toList();
    for (final entity in entities) {
      if (entity is! File) continue;
      final name = _nameOf(entity.path);
      if (name.endsWith(_tmpSuffix)) {
        // Interrupted earlier: the original was not replaced yet.
        await _deleteQuietly(entity);
        continue;
      }
      if (!DocumentRefs.isLegacy(name)) continue;
      try {
        if (await hasEncryptedHeader(entity)) continue;
        final plain = await entity.readAsBytes();
        final sealed = await encryptBytes(_key, plain, name);
        final check = await decryptBytes(_key, sealed, name);
        if (!_equal(check, plain)) throw StateError('verification failed');
        final tmp = File('${entity.path}$_tmpSuffix');
        await tmp.writeAsBytes(sealed, flush: true);
        final written = await tmp.readAsBytes();
        if (!_equal(written, sealed)) {
          await tmp.delete();
          throw StateError('write verification failed');
        }
        await tmp.rename(entity.path);
        encrypted++;
      } catch (e) {
        failed++;
        AppLogger.error('document_file_encryption', e);
      }
    }
    if (encrypted > 0 || failed > 0) AppLogger.event('document_files_encrypted');
    return FileMigrationReport(encrypted: encrypted, failed: failed);
  }

  /// Whether [file] starts with the encrypted-file header. Reads only the
  /// header, never the whole file.
  static Future<bool> hasEncryptedHeader(File file) async {
    final raf = await file.open();
    try {
      if (await raf.length() < _minSealedLength) return false;
      return _startsWithMagic(await raf.read(magic.length));
    } finally {
      await raf.close();
    }
  }

  /// Startup recovery after a crash or an interrupted import / restore.
  /// Must run before the app uses the store (nothing may be writing).
  ///
  /// 1. Deletes every `*.tmp` file (a temp file only becomes a stored file
  ///    through its final rename, so none is ever referenced).
  /// 2. Moves files that [referenced] does not contain and that are older
  ///    than [orphanMinAge] into `medical_records/.orphans/`, unchanged and
  ///    still encrypted (see [quarantinePathFor]). Skipped when [referenced]
  ///    is null (the database could not be read), and when it is empty while
  ///    files exist.
  /// 3. Deletes quarantined files older than [quarantineRetention].
  ///
  /// Referenced files are never touched. Every step is idempotent; after a
  /// crash at any point each file is either in place or in quarantine.
  Future<StorageSweepReport> sweep({required Set<String>? referenced, required DateTime now}) async {
    if (!await root.exists()) {
      return const StorageSweepReport(tempFilesDeleted: 0, quarantined: 0, purged: 0, skippedEmptyDatabase: false);
    }
    var temps = 0;
    for (final e in await root.list(recursive: true, followLinks: false).toList()) {
      if (e is File && e.path.endsWith(_tmpSuffix) && await _deleteQuietly(e)) temps++;
    }

    var quarantined = 0;
    var skippedEmpty = false;
    if (referenced != null) {
      final unreferenced = [for (final r in await listRefs()) if (!referenced.contains(r)) r];
      if (referenced.isEmpty && unreferenced.isNotEmpty) {
        skippedEmpty = true;
        AppLogger.event('document_sweep_skipped_empty_db');
      } else {
        for (final ref in unreferenced) {
          try {
            if (await _quarantine(ref, now)) quarantined++;
          } catch (e) {
            AppLogger.error('document_sweep_quarantine', e);
          }
        }
      }
    }

    var purged = 0;
    final orphans = Directory(_join(root.path, const [DocumentRefs.folder, DocumentRefs.orphansFolder]));
    if (await orphans.exists()) {
      for (final e in await orphans.list(recursive: true, followLinks: false).toList()) {
        if (e is! File) continue;
        try {
          if (now.difference(await e.lastModified()) > quarantineRetention) {
            await e.delete();
            purged++;
          }
        } catch (err) {
          AppLogger.error('document_sweep_purge', err);
        }
      }
    }
    if (temps > 0 || quarantined > 0 || purged > 0) AppLogger.event('document_storage_swept');
    return StorageSweepReport(
      tempFilesDeleted: temps,
      quarantined: quarantined,
      purged: purged,
      skippedEmptyDatabase: skippedEmpty,
    );
  }

  /// Where the unreferenced file [ref] is kept in quarantine: the reference
  /// without its `medical_records/` prefix, under `medical_records/.orphans/`
  /// (so the original reference, its decryption AAD, can be recovered).
  String quarantinePathFor(String ref) {
    _pathFor(ref); // validates
    const prefix = '${DocumentRefs.folder}/';
    final rest = ref.startsWith(prefix) ? ref.substring(prefix.length) : ref;
    return _join(root.path, [DocumentRefs.folder, DocumentRefs.orphansFolder, ...rest.split('/')]);
  }

  Future<bool> _quarantine(String ref, DateTime now) async {
    final file = File(_pathFor(ref));
    if (now.difference(await file.lastModified()) <= orphanMinAge) return false;
    final dest = File(quarantinePathFor(ref));
    if (await dest.exists()) return false; // never overwrite
    await dest.parent.create(recursive: true);
    // Stamp the quarantine time first: a crash before the rename only makes
    // the file look recent, so it waits another day in place.
    await file.setLastModified(now);
    await file.rename(dest.path);
    return true;
  }

  static bool isEncrypted(List<int> bytes) => bytes.length >= _minSealedLength && _startsWithMagic(bytes);

  static bool _startsWithMagic(List<int> bytes) {
    if (bytes.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  /// AES-256-GCM on a background isolate (keeps the UI responsive).
  static Future<Uint8List> encryptBytes(Uint8List key, Uint8List plain, String ref) {
    final nonce = Uint8List.fromList(List.generate(_nonceLength, (_) => _random.nextInt(256)));
    return Isolate.run(() async {
      final box = await DartAesGcm.with256bits().encrypt(
        plain,
        secretKey: SecretKeyData(key),
        nonce: nonce,
        aad: utf8.encode(ref),
      );
      final out = BytesBuilder(copy: false)
        ..add(magic)
        ..add(box.nonce)
        ..add(box.cipherText)
        ..add(box.mac.bytes);
      return out.takeBytes();
    });
  }

  /// Throws [DocumentDecryptionException] when authentication fails.
  static Future<Uint8List> decryptBytes(Uint8List key, Uint8List sealed, String ref) async {
    if (!isEncrypted(sealed)) throw const DocumentDecryptionException();
    final plain = await Isolate.run(() async {
      const start = 6; // magic length
      final box = SecretBox(
        Uint8List.sublistView(sealed, start + _nonceLength, sealed.length - _macLength),
        nonce: Uint8List.sublistView(sealed, start, start + _nonceLength),
        mac: Mac(Uint8List.sublistView(sealed, sealed.length - _macLength)),
      );
      try {
        final plain = await DartAesGcm.with256bits().decrypt(
          box,
          secretKey: SecretKeyData(key),
          aad: utf8.encode(ref),
        );
        return plain is Uint8List ? plain : Uint8List.fromList(plain);
      } on SecretBoxAuthenticationError {
        return null;
      }
    });
    if (plain == null) throw const DocumentDecryptionException();
    return plain;
  }

  /// Rejects anything that is not a ref we generated, so a corrupted or
  /// malicious DB value can never point outside the store (path traversal).
  String _pathFor(String ref) {
    if (!DocumentRefs.isValid(ref)) {
      throw ArgumentError.value('<redacted>', 'ref', 'Invalid document reference');
    }
    return _join(root.path, ref.split('/'));
  }

  static String _join(String dir, List<String> parts) => [dir, ...parts].join(Platform.pathSeparator);

  /// [path] (inside [root]) as a '/'-separated relative path.
  String? _relative(String path) {
    if (!path.startsWith(root.path)) return null;
    final parts = path.substring(root.path.length).split(RegExp(r'[/\\]'))..removeWhere((p) => p.isEmpty);
    return parts.join('/');
  }

  static String _nameOf(String path) => path.split(RegExp(r'[/\\]')).last;

  static Future<bool> _deleteQuietly(File f) async {
    try {
      await f.delete();
      return true;
    } on FileSystemException {
      return false; // already gone or in use: next launch
    }
  }

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
