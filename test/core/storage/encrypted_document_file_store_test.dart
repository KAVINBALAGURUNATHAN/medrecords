import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/storage/encrypted_document_file_store.dart';

/// Synthetic bytes only. Never put real medical documents in tests.
final _fakePdf = Uint8List.fromList('%PDF-1.4 synthetic test document zebra-42'.codeUnits);

void main() {
  late Directory tmp;
  late Directory root;
  final key = Uint8List.fromList(List.generate(32, (i) => i));

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_files');
    root = Directory('${tmp.path}${Platform.pathSeparator}documents');
  });

  tearDown(() => tmp.delete(recursive: true));

  Future<File> source([Uint8List? bytes]) async {
    final f = File('${tmp.path}${Platform.pathSeparator}source.pdf');
    await f.writeAsBytes(bytes ?? _fakePdf);
    return f;
  }

  File stored(String ref) => File('${root.path}${Platform.pathSeparator}$ref');

  test('import stores ciphertext only and reads back the original in memory', () async {
    final store = EncryptedDocumentFileStore(root, key);
    final src = await source();
    final ref = await store.importCopy(src.path, extension: 'PDF');

    expect(ref, matches(RegExp(r'^[0-9a-f]{32}\.pdf$')));
    final onDisk = await stored(ref).readAsBytes();
    expect(EncryptedDocumentFileStore.isEncrypted(onDisk), isTrue);
    expect(String.fromCharCodes(onDisk).contains('synthetic'), isFalse);
    expect(await store.read(ref), _fakePdf);
    expect(await src.readAsBytes(), _fakePdf, reason: 'source untouched');
    // No temp file left behind.
    expect(await store.listRefs(), [ref]);
    expect(root.listSync(), hasLength(1));
  });

  test('wrong key or modified file fails authentication', () async {
    final store = EncryptedDocumentFileStore(root, key);
    final ref = await store.importCopy((await source()).path, extension: 'pdf');

    final other = EncryptedDocumentFileStore(root, Uint8List(32));
    await expectLater(other.read(ref), throwsA(isA<DocumentDecryptionException>()));

    final bytes = await stored(ref).readAsBytes();
    bytes[bytes.length - 20] ^= 0x01;
    await stored(ref).writeAsBytes(bytes);
    await expectLater(store.read(ref), throwsA(isA<DocumentDecryptionException>()));
  });

  test('a file cannot be swapped in under another reference', () async {
    final store = EncryptedDocumentFileStore(root, key);
    final a = await store.importCopy((await source()).path, extension: 'pdf');
    final b = await store.importCopy((await source()).path, extension: 'pdf');
    await stored(a).copy(stored(b).path);
    await expectLater(store.read(b), throwsA(isA<DocumentDecryptionException>()));
  });

  test('rejects references that are not ours (path traversal)', () async {
    final store = EncryptedDocumentFileStore(root, key);
    expect(() => store.read('../secret.pdf'), throwsArgumentError);
    expect(() => store.writeRef('..\\x.pdf', _fakePdf), throwsArgumentError);
  });

  group('migration of plaintext files from older versions', () {
    test('encrypts legacy files, keeps them readable, and is idempotent', () async {
      await root.create(recursive: true);
      const legacyRef = '0123456789abcdef0123456789abcdef.pdf';
      await stored(legacyRef).writeAsBytes(_fakePdf);
      final store = EncryptedDocumentFileStore(root, key);

      // Readable before migration (plaintext passthrough).
      expect(await store.read(legacyRef), _fakePdf);

      final report = await store.encryptLegacyFiles();
      expect(report.encrypted, 1);
      expect(report.failed, 0);
      expect(EncryptedDocumentFileStore.isEncrypted(await stored(legacyRef).readAsBytes()), isTrue);
      expect(await store.read(legacyRef), _fakePdf);

      final again = await store.encryptLegacyFiles();
      expect(again.encrypted, 0);
      expect(await store.read(legacyRef), _fakePdf);
    });

    test('resumes after an interrupted run: stale temp discarded, original encrypted', () async {
      await root.create(recursive: true);
      const ref = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.jpg';
      final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(64, 7)]);
      await stored(ref).writeAsBytes(jpeg);
      await File('${stored(ref).path}.tmp').writeAsBytes([1, 2, 3]); // crash leftover

      final store = EncryptedDocumentFileStore(root, key);
      final report = await store.encryptLegacyFiles();
      expect(report.encrypted, 1);
      expect(File('${stored(ref).path}.tmp').existsSync(), isFalse);
      expect(await store.read(ref), jpeg);
      expect(root.listSync(), hasLength(1));
    });

    test('ignores unrelated files and an empty or missing directory', () async {
      final store = EncryptedDocumentFileStore(root, key);
      expect((await store.encryptLegacyFiles()).encrypted, 0); // missing dir
      await root.create(recursive: true);
      await File('${root.path}${Platform.pathSeparator}notes.txt').writeAsString('x');
      expect((await store.encryptLegacyFiles()).encrypted, 0);
      expect(await File('${root.path}${Platform.pathSeparator}notes.txt').readAsString(), 'x');
    });
  });
}
