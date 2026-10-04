import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/dart.dart';
import 'package:cryptography/cryptography.dart';

import '../security/app_logger.dart';
import 'document_file_store.dart';

/// The stored file could not be decrypted (wrong key, damaged or modified).
class DocumentDecryptionException implements Exception {
  const DocumentDecryptionException();
  @override
  String toString() => 'DocumentDecryptionException';
}

/// Result of [EncryptedDocumentFileStore.encryptLegacyFiles].
class FileMigrationReport {
  const FileMigrationReport({required this.encrypted, required this.failed});
  final int encrypted;
  final int failed;
}

/// Document originals encrypted at rest with AES-256-GCM.
///
/// File layout: `MRENC` 0x01 | 12-byte random nonce | ciphertext | 16-byte tag.
/// The reference (file name) is authenticated as associated data, so a file
/// cannot be swapped in under another record's name. The 256-bit key comes
/// from the OS secure store (EncryptionKeyManager) and is never written to
/// disk by this class.
///
/// [read] decrypts into memory only; no plaintext temp file is written.
/// Files stored before encryption existed are plaintext until
/// [encryptLegacyFiles] converts them; [read] returns those as they are.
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
  static const _tmpSuffix = '.tmp';

  static final _random = Random.secure();
  static final validRef = RegExp(r'^[0-9a-f]{32}\.[a-z0-9]{1,5}$');

  @override
  Future<String> importCopy(String sourcePath, {required String extension}) async {
    final ref = '${_randomHex(16)}.${extension.toLowerCase()}';
    await writeRef(ref, await File(sourcePath).readAsBytes());
    return ref;
  }

  /// Stores [plain] encrypted under [ref] (a valid reference). Written to a
  /// temp file first and renamed, so a crash never leaves a partial file
  /// under a real reference. Replaces an existing file with the same ref.
  Future<void> writeRef(String ref, Uint8List plain) async {
    final target = File(_pathFor(ref));
    await root.create(recursive: true);
    final sealed = await encryptBytes(_key, plain, ref);
    final tmp = File('${target.path}$_tmpSuffix');
    await tmp.writeAsBytes(sealed, flush: true);
    await tmp.rename(target.path);
  }

  @override
  Future<Uint8List> read(String ref) async {
    final bytes = await File(_pathFor(ref)).readAsBytes();
    if (!isEncrypted(bytes)) return bytes; // legacy, pending migration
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

  /// All stored references (temp files excluded).
  Future<List<String>> listRefs() async {
    if (!await root.exists()) return const [];
    return [
      await for (final e in root.list())
        if (e is File && validRef.hasMatch(_nameOf(e.path))) _nameOf(e.path),
    ];
  }

  /// Moves the stored file [ref] from this store into [target]'s directory
  /// (same filesystem; the key must be the same). Used by restore.
  Future<void> moveTo(EncryptedDocumentFileStore target, String ref) async {
    await target.root.create(recursive: true);
    await File(_pathFor(ref)).rename(target._pathFor(ref));
  }

  /// Encrypts every stored file that is still plaintext. Idempotent and
  /// resumable: encrypted files are skipped, a leftover temp file from an
  /// interrupted run is discarded, and each original is only replaced (by an
  /// atomic rename) after its encrypted copy was read back and verified.
  Future<FileMigrationReport> encryptLegacyFiles() async {
    if (!await root.exists()) return const FileMigrationReport(encrypted: 0, failed: 0);
    var encrypted = 0;
    var failed = 0;
    // Snapshot first: this loop creates and renames files in the directory.
    final entities = await root.list().toList();
    for (final entity in entities) {
      if (entity is! File) continue;
      final name = _nameOf(entity.path);
      if (name.endsWith(_tmpSuffix)) {
        // Interrupted earlier: the original was not replaced yet.
        try {
          await entity.delete();
        } on FileSystemException {
          // Already gone.
        }
        continue;
      }
      if (!validRef.hasMatch(name)) continue;
      try {
        final plain = await entity.readAsBytes();
        if (isEncrypted(plain)) continue;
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

  static bool isEncrypted(List<int> bytes) {
    if (bytes.length < magic.length + _nonceLength + _macLength) return false;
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
    if (!validRef.hasMatch(ref)) {
      throw ArgumentError.value('<redacted>', 'ref', 'Invalid document reference');
    }
    return '${root.path}${Platform.pathSeparator}$ref';
  }

  static String _nameOf(String path) => path.split(RegExp(r'[/\\]')).last;

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static String _randomHex(int bytes) => List.generate(
        bytes,
        (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
}
