import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Password-encrypted backup container (`.mrbak`).
///
/// ```
/// header (AAD for every chunk), 71 bytes:
///   "MRBACKUP" | u16 format=1 | u8 kdf=1 (Argon2id)
///   | u32 memoryKiB | u32 iterations | u32 parallelism
///   | 16-byte salt | 8-byte nonce prefix | 16-byte password check
///   | u32 chunkSize
/// then chunks: u32 length | AES-256-GCM(ciphertext | 16-byte tag)
///   nonce = prefix | u32 chunk index; AAD = header | final-flag byte
/// ```
///
/// Argon2id(password, salt) yields 48 bytes: 32 for the AES key, 16 stored
/// as the password check (so a wrong password is told apart from a damaged
/// file). The chunk index in the nonce stops reordering; the final flag
/// stops truncation; the header is authenticated by every chunk.
///
/// Plaintext stream: entries of `u16 nameLength | name | u64 length | data`.
/// Nothing plaintext is ever written to disk: entries are encrypted chunk
/// by chunk straight into the output file.
abstract final class BackupFormat {
  static const magic = 'MRBACKUP';
  static const version = 1;
  static const kdfArgon2id = 1;
  static const headerLength = 8 + 2 + 1 + 4 + 4 + 4 + 16 + 8 + 16 + 4;
  static const defaultChunkSize = 1024 * 1024;
  static const maxChunkSize = 16 * 1024 * 1024;
  static const minPasswordLength = 8;
}

/// Argon2id cost. [recommended] follows the OWASP guidance (46 MiB, 2
/// passes); tests pass a cheaper one. Stored in the header, so restore
/// always uses the parameters the backup was made with.
class KdfParams {
  const KdfParams({required this.memoryKiB, required this.iterations, required this.parallelism});
  static const recommended = KdfParams(memoryKiB: 47104, iterations: 2, parallelism: 1);

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  bool get isWithinLimits =>
      parallelism >= 1 &&
      parallelism <= 8 &&
      iterations >= 1 &&
      iterations <= 16 &&
      memoryKiB >= 8 * parallelism &&
      memoryKiB <= 512 * 1024;
}

/// Not a MedRecords backup, or a format this version cannot read.
class InvalidBackupFileException implements Exception {
  const InvalidBackupFileException(this.reason);
  final String reason;
  @override
  String toString() => 'InvalidBackupFileException($reason)';
}

class WrongBackupPasswordException implements Exception {
  const WrongBackupPasswordException();
  @override
  String toString() => 'WrongBackupPasswordException';
}

/// The file was modified or is incomplete (authentication failed).
class DamagedBackupException implements Exception {
  const DamagedBackupException();
  @override
  String toString() => 'DamagedBackupException';
}

class _DerivedKeys {
  const _DerivedKeys(this.aesKey, this.check);
  final Uint8List aesKey;
  final Uint8List check;
}

Future<_DerivedKeys> _deriveKeys(String password, Uint8List salt, KdfParams p) async {
  final out = await Isolate.run(() async {
    final kdf = DartArgon2id(
      parallelism: p.parallelism,
      memory: p.memoryKiB,
      iterations: p.iterations,
      hashLength: 48,
    );
    final key = await kdf.deriveKeyFromPassword(password: password, nonce: salt);
    return Uint8List.fromList(await key.extractBytes());
  });
  return _DerivedKeys(Uint8List.sublistView(out, 0, 32), Uint8List.sublistView(out, 32, 48));
}

Uint8List _nonce(Uint8List prefix, int index) {
  final n = Uint8List(12)..setRange(0, 8, prefix);
  ByteData.sublistView(n).setUint32(8, index);
  return n;
}

Uint8List _aad(Uint8List header, bool isFinal) => Uint8List(header.length + 1)
  ..setRange(0, header.length, header)
  ..[header.length] = isFinal ? 1 : 0;

final _random = Random.secure();
Uint8List _randomBytes(int n) => Uint8List.fromList(List.generate(n, (_) => _random.nextInt(256)));

/// Streams entries into an encrypted `.mrbak` file.
class BackupWriter {
  BackupWriter._(this._out, this._header, this._key, this._noncePrefix, this._chunkSize);

  final RandomAccessFile _out;
  final Uint8List _header;
  final Uint8List _key;
  final Uint8List _noncePrefix;
  final int _chunkSize;
  final _buffer = BytesBuilder(copy: false);
  int _index = 0;
  bool _closed = false;

  static Future<BackupWriter> create(
    File file,
    String password, {
    KdfParams kdf = KdfParams.recommended,
    int chunkSize = BackupFormat.defaultChunkSize,
  }) async {
    if (password.length < BackupFormat.minPasswordLength) {
      throw ArgumentError('Password too short');
    }
    if (chunkSize < 1 || chunkSize > BackupFormat.maxChunkSize) throw ArgumentError('chunkSize');
    final salt = _randomBytes(16);
    final prefix = _randomBytes(8);
    final keys = await _deriveKeys(password, salt, kdf);
    final header = BytesBuilder()
      ..add(ascii.encode(BackupFormat.magic))
      ..add(_u16(BackupFormat.version))
      ..addByte(BackupFormat.kdfArgon2id)
      ..add(_u32(kdf.memoryKiB))
      ..add(_u32(kdf.iterations))
      ..add(_u32(kdf.parallelism))
      ..add(salt)
      ..add(prefix)
      ..add(keys.check)
      ..add(_u32(chunkSize));
    final headerBytes = header.takeBytes();
    assert(headerBytes.length == BackupFormat.headerLength);
    final out = await file.open(mode: FileMode.writeOnly);
    await out.writeFrom(headerBytes);
    return BackupWriter._(out, headerBytes, keys.aesKey, prefix, chunkSize);
  }

  Future<void> addEntry(String name, List<int> data) async {
    final nameBytes = utf8.encode(name);
    if (nameBytes.length > 0xFFFF) throw ArgumentError('name too long');
    _buffer
      ..add(_u16(nameBytes.length))
      ..add(nameBytes)
      ..add(_u64(data.length));
    await _flushFull();
    // Large entries are fed in slices so the buffer stays near chunkSize.
    var offset = 0;
    while (offset < data.length) {
      final end = min(offset + _chunkSize, data.length);
      _buffer.add(data is Uint8List ? Uint8List.sublistView(data, offset, end) : data.sublist(offset, end));
      offset = end;
      await _flushFull();
    }
  }

  Future<void> _flushFull() async {
    while (_buffer.length > _chunkSize) {
      final all = _buffer.takeBytes();
      await _writeChunk(Uint8List.sublistView(all, 0, _chunkSize), isFinal: false);
      _buffer.add(Uint8List.sublistView(all, _chunkSize));
    }
  }

  Future<void> _writeChunk(Uint8List plain, {required bool isFinal}) async {
    final key = _key;
    final nonce = _nonce(_noncePrefix, _index++);
    final aad = _aad(_header, isFinal);
    final sealed = await Isolate.run(() async {
      final box = await DartAesGcm.with256bits().encrypt(plain, secretKey: SecretKeyData(key), nonce: nonce, aad: aad);
      return (BytesBuilder(copy: false)
            ..add(box.cipherText)
            ..add(box.mac.bytes))
          .takeBytes();
    });
    await _out.writeFrom(_u32(sealed.length));
    await _out.writeFrom(sealed);
  }

  /// Writes the final chunk and closes the file.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _writeChunk(_buffer.takeBytes(), isFinal: true);
      await _out.flush();
    } finally {
      await _out.close();
    }
  }

  /// Closes without finishing (the caller deletes the file).
  Future<void> abort() async {
    if (_closed) return;
    _closed = true;
    await _out.close();
  }
}

class BackupEntry {
  const BackupEntry(this.name, this.data);
  final String name;
  final Uint8List data;
}

/// Reads and authenticates a `.mrbak` file.
class BackupReader {
  BackupReader._(this._in, this._header, this._key, this._noncePrefix, this._chunkSize);

  final RandomAccessFile _in;
  final Uint8List _header;
  final Uint8List _key;
  final Uint8List _noncePrefix;
  final int _chunkSize;

  /// Checks the header and the password. Throws [InvalidBackupFileException]
  /// or [WrongBackupPasswordException].
  static Future<BackupReader> open(File file, String password) async {
    final raf = await file.open();
    try {
      final header = await raf.read(BackupFormat.headerLength);
      if (header.length != BackupFormat.headerLength ||
          ascii.decode(header.sublist(0, 8), allowInvalid: true) != BackupFormat.magic) {
        throw const InvalidBackupFileException('not_a_backup');
      }
      final b = ByteData.sublistView(header);
      final version = b.getUint16(8);
      if (version != BackupFormat.version) throw const InvalidBackupFileException('unsupported_version');
      if (header[10] != BackupFormat.kdfArgon2id) throw const InvalidBackupFileException('unsupported_kdf');
      final params = KdfParams(memoryKiB: b.getUint32(11), iterations: b.getUint32(15), parallelism: b.getUint32(19));
      if (!params.isWithinLimits) throw const InvalidBackupFileException('bad_kdf_params');
      final salt = Uint8List.sublistView(header, 23, 39);
      final prefix = Uint8List.fromList(header.sublist(39, 47));
      final check = Uint8List.sublistView(header, 47, 63);
      final chunkSize = b.getUint32(63);
      if (chunkSize < 1 || chunkSize > BackupFormat.maxChunkSize) {
        throw const InvalidBackupFileException('bad_chunk_size');
      }
      final keys = await _deriveKeys(password, salt, params);
      if (!_constantTimeEquals(keys.check, check)) throw const WrongBackupPasswordException();
      return BackupReader._(raf, header, keys.aesKey, prefix, chunkSize);
    } catch (_) {
      await raf.close();
      rethrow;
    }
  }

  /// Decrypts chunk by chunk and yields complete entries. Throws
  /// [DamagedBackupException] on any authentication or structure error.
  /// Callers must treat entries as unverified until the stream completes.
  Stream<BackupEntry> entries() async* {
    var index = 0;
    var finished = false;
    final pending = BytesBuilder(copy: false);
    var needed = 0;
    try {
      while (!finished) {
        final lenBytes = await _in.read(4);
        if (lenBytes.length != 4) throw const DamagedBackupException(); // truncated
        final len = ByteData.sublistView(lenBytes).getUint32(0);
        if (len < 16 || len > _chunkSize + 16) throw const DamagedBackupException();
        final sealed = await _in.read(len);
        if (sealed.length != len) throw const DamagedBackupException();
        // A chunk is final iff it authenticates with the final flag set.
        final nonce = _nonce(_noncePrefix, index++);
        var plain = await _open(sealed, nonce, isFinal: false);
        if (plain == null) {
          plain = await _open(sealed, nonce, isFinal: true);
          if (plain == null) throw const DamagedBackupException();
          finished = true;
          if (await _in.position() != await _in.length()) throw const DamagedBackupException();
        }
        pending.add(plain);
        // Only concatenate once the next entry can be complete (avoids
        // re-copying a large entry on every chunk).
        if (pending.length < needed && !finished) continue;
        final data = pending.takeBytes();
        var offset = 0;
        while (true) {
          final (entry, next, need) = _tryParse(data, offset);
          if (entry == null) {
            needed = need;
            break;
          }
          yield entry;
          offset = next;
        }
        if (offset < data.length) pending.add(Uint8List.sublistView(data, offset));
      }
      if (pending.length != 0) throw const DamagedBackupException();
    } finally {
      await _in.close();
    }
  }

  Future<void> close() => _in.close().catchError((_) {});

  Future<Uint8List?> _open(Uint8List sealed, Uint8List nonce, {required bool isFinal}) {
    final key = _key;
    final aad = _aad(_header, isFinal);
    return Isolate.run(() async {
      try {
        final box = SecretBox(
          Uint8List.sublistView(sealed, 0, sealed.length - 16),
          nonce: nonce,
          mac: Mac(Uint8List.sublistView(sealed, sealed.length - 16)),
        );
        final plain = await DartAesGcm.with256bits().decrypt(box, secretKey: SecretKeyData(key), aad: aad);
        return plain is Uint8List ? plain : Uint8List.fromList(plain);
      } on SecretBoxAuthenticationError {
        return null;
      }
    });
  }

  /// Returns (entry, offset after it, 0) or, when incomplete,
  /// (null, offset, bytes needed from [offset] for the entry to complete).
  static (BackupEntry?, int, int) _tryParse(Uint8List data, int offset) {
    final available = data.length - offset;
    if (available < 2) return (null, offset, 2);
    final b = ByteData.sublistView(data);
    final nameLen = b.getUint16(offset);
    if (available < 2 + nameLen + 8) return (null, offset, 2 + nameLen + 8);
    final String name;
    try {
      name = utf8.decode(Uint8List.sublistView(data, offset + 2, offset + 2 + nameLen));
    } on FormatException {
      throw const DamagedBackupException();
    }
    final len = b.getUint64(offset + 2 + nameLen);
    if (len < 0 || len > 0x7FFFFFFF) throw const DamagedBackupException();
    final total = 2 + nameLen + 8 + len;
    if (available < total) return (null, offset, total);
    final start = offset + 2 + nameLen + 8;
    return (BackupEntry(name, Uint8List.sublistView(data, start, start + len)), offset + total, 0);
  }
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

Uint8List _u16(int v) => Uint8List(2)..buffer.asByteData().setUint16(0, v);
Uint8List _u32(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v);
Uint8List _u64(int v) => Uint8List(8)..buffer.asByteData().setUint64(0, v);
