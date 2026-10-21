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

    expect(ref, matches(RegExp(r'^medical_records/\d{4}/\d{2}/[0-9a-f]{32}\.pdf$')));
    final onDisk = await stored(ref).readAsBytes();
    expect(EncryptedDocumentFileStore.isEncrypted(onDisk), isTrue);
    expect(String.fromCharCodes(onDisk).contains('synthetic'), isFalse);
    expect(await store.read(ref), _fakePdf);
    expect(await src.readAsBytes(), _fakePdf, reason: 'source untouched');
    // No temp file left behind.
    expect(await store.listRefs(), [ref]);
    expect(root.listSync(recursive: true).whereType<File>(), hasLength(1));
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

  File at(String ref) => File([root.path, ...ref.split('/')].join(Platform.pathSeparator));

  group('monthly layout (medical_records/YYYY/MM)', () {
    final march = RegExp(r'^medical_records/2026/03/[0-9a-f]{32}\.pdf$');

    test('import files the copy under the month of the import time and reads it back', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await store.importCopy((await source()).path, extension: 'PDF', at: DateTime(2026, 3, 31, 23, 59));
      expect(ref, matches(march));
      expect(EncryptedDocumentFileStore.isEncrypted(await at(ref).readAsBytes()), isTrue);
      expect(await store.read(ref), _fakePdf);
      expect(await store.listRefs(), [ref]);
      expect(root.listSync(recursive: true).whereType<File>(), hasLength(1), reason: 'no temp file left');
    });

    test('without a time the app clock picks the month', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await store.importCopy((await source()).path, extension: 'pdf');
      expect(ref, startsWith('medical_records/2026/10/'), reason: 'test clock: 2026-10-02');
    });

    test('year and month boundaries use the given time', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final dec = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2025, 12, 31, 23, 59, 59));
      final jan = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 1, 1));
      expect(dec, startsWith('medical_records/2025/12/'));
      expect(jan, startsWith('medical_records/2026/01/'));
    });

    test('a reset device clock falls back to a flat name instead of failing', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(1970));
      expect(ref, matches(RegExp(r'^[0-9a-f]{32}\.pdf$')));
      expect(await store.read(ref), _fakePdf);
    });

    test('rejects traversal and malformed references', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final name = '${'a' * 32}.pdf';
      for (final bad in [
        'medical_records/2026/../../$name',
        'medical_records/../$name',
        'medical_records/2026/13/$name',
        'medical_records/2026/00/$name',
        'medical_records/2026/1/$name',
        'medical_records/1999/01/$name',
        'medical_records\\2026\\01\\$name',
        'medical_records/2026\\01/$name',
        '/medical_records/2026/01/$name',
        'C:/medical_records/2026/01/$name',
        'medical_records/2026/01/$name/',
        'medical_records/.orphans/2026/01/$name',
        'other/2026/01/$name',
        'medical_records/2026/01/${'a' * 31}.pdf',
        'medical_records/2026/01/${'A' * 32}.pdf',
        'medical_records/2026/01/$name.tmp',
        'medical_records/2026/01/$name\n',
      ]) {
        expect(() => store.read(bad), throwsArgumentError, reason: bad);
        expect(() => store.writeRef(bad, _fakePdf), throwsArgumentError, reason: bad);
        expect(() => store.delete(bad), throwsArgumentError, reason: bad);
      }
      expect(root.existsSync(), isFalse, reason: 'nothing written');
    });

    test('a file moved to another month or name fails authentication', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 3, 5));
      final moved = ref.replaceFirst('/03/', '/04/');
      await at(moved).parent.create(recursive: true);
      await at(ref).copy(at(moved).path);
      await expectLater(store.read(moved), throwsA(isA<DocumentDecryptionException>()));
      final flat = ref.split('/').last;
      await at(ref).copy(at(flat).path);
      await expectLater(store.read(flat), throwsA(isA<DocumentDecryptionException>()));
      expect(await store.read(ref), _fakePdf, reason: 'the original still opens');
    });

    test('plaintext under a monthly name is refused; legacy flat plaintext still reads', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = 'medical_records/2026/03/${'b' * 32}.pdf';
      await at(ref).parent.create(recursive: true);
      await at(ref).writeAsBytes(_fakePdf);
      await expectLater(store.read(ref), throwsA(isA<DocumentDecryptionException>()));
      final flat = '${'c' * 32}.pdf';
      await at(flat).writeAsBytes(_fakePdf);
      expect(await store.read(flat), _fakePdf);
    });

    test('missing, truncated or corrupted files surface an error and never another file', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final a = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 3, 5));
      final b = await store.importCopy((await source(Uint8List.fromList('other synthetic'.codeUnits))).path,
          extension: 'pdf', at: DateTime(2026, 3, 5));
      await at(a).delete();
      await expectLater(store.read(a), throwsA(isA<FileSystemException>()));
      final bytes = await at(b).readAsBytes();
      await at(b).writeAsBytes(bytes.sublist(0, 10));
      await expectLater(store.read(b), throwsA(isA<DocumentDecryptionException>()));
      bytes[bytes.length - 1] ^= 0x01;
      await at(b).writeAsBytes(bytes);
      await expectLater(store.read(b), throwsA(isA<DocumentDecryptionException>()));
    });

    test('a failed write leaves nothing under the reference', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = 'medical_records/2026/03/${'d' * 32}.pdf';
      // A directory in the temp file's place makes the write fail.
      await Directory('${at(ref).path}.tmp').create(recursive: true);
      await expectLater(store.writeRef(ref, _fakePdf), throwsA(isA<FileSystemException>()));
      expect(at(ref).existsSync(), isFalse);
    });

    test('listRefs lists flat and monthly files, skipping temp, quarantine and unrelated files', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final m1 = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 3, 5));
      final m2 = await store.importCopy((await source()).path, extension: 'jpg', at: DateTime(2025, 11, 5));
      final flat = '${'e' * 32}.pdf';
      await store.writeRef(flat, _fakePdf);
      await File('${at(m1).path}.tmp').writeAsBytes([1]);
      await File('${at(flat).path}.tmp').writeAsBytes([1]);
      final orphan = at('medical_records/.orphans/2026/03/${'f' * 32}.pdf');
      await orphan.parent.create(recursive: true);
      await orphan.writeAsBytes([1]);
      await at('medical_records/2026/notes.txt').writeAsString('x');
      expect((await store.listRefs()).toSet(), {m1, m2, flat});
    });

    test('moveTo creates the month folders in the target', () async {
      final staging = EncryptedDocumentFileStore(Directory('${tmp.path}${Platform.pathSeparator}staging'), key);
      final ref = await staging.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 3, 5));
      final store = EncryptedDocumentFileStore(root, key);
      await staging.moveTo(store, ref);
      expect(await store.read(ref), _fakePdf);
      expect(await staging.listRefs(), isEmpty);
    });

    test('legacy encryption reads only the header and ignores monthly folders', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 3, 5));
      final before = await at(ref).readAsBytes();
      // Plaintext dropped into a monthly folder is not "migrated".
      final planted = 'medical_records/2026/03/${'9' * 32}.pdf';
      await at(planted).writeAsBytes(_fakePdf);
      final flat = '${'8' * 32}.pdf';
      await at(flat).writeAsBytes(_fakePdf);
      final report = await store.encryptLegacyFiles();
      expect(report.encrypted, 1);
      expect(await at(ref).readAsBytes(), before, reason: 'encrypted file untouched');
      expect(await at(planted).readAsBytes(), _fakePdf);
      expect(await EncryptedDocumentFileStore.hasEncryptedHeader(at(flat)), isTrue);
      expect(await EncryptedDocumentFileStore.hasEncryptedHeader(at(planted)), isFalse);
      // A short file starting with the magic is not treated as encrypted.
      await at(flat).writeAsBytes(EncryptedDocumentFileStore.magic);
      expect(await EncryptedDocumentFileStore.hasEncryptedHeader(at(flat)), isFalse);
    });
  });

  group('startup sweep', () {
    final now = DateTime(2026, 10, 2, 9);
    const otherRef = '22222222222222222222222222222222.pdf';

    Future<String> stored(EncryptedDocumentFileStore store, {required Duration age}) async {
      final ref = await store.importCopy((await source()).path, extension: 'pdf', at: DateTime(2026, 9, 1));
      await at(ref).setLastModified(now.subtract(age));
      return ref;
    }

    test('removes temp files, quarantines old unreferenced files, keeps referenced and recent ones', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final referencedOld = await stored(store, age: const Duration(days: 400));
      final orphanOld = await stored(store, age: const Duration(hours: 25));
      final orphanRecent = await stored(store, age: const Duration(hours: 23));
      final flatOrphan = '${'1' * 32}.pdf';
      await store.writeRef(flatOrphan, _fakePdf);
      await at(flatOrphan).setLastModified(now.subtract(const Duration(days: 3)));
      final tmpFile = File('${at(referencedOld).path}.tmp')..writeAsBytesSync([1, 2]);
      final referencedBytes = await at(referencedOld).readAsBytes();

      final report = await store.sweep(referenced: {referencedOld}, now: now);
      expect(report.tempFilesDeleted, 1);
      expect(report.quarantined, 2);
      expect(tmpFile.existsSync(), isFalse);
      expect(await at(referencedOld).readAsBytes(), referencedBytes, reason: 'referenced file untouched');
      expect(at(orphanRecent).existsSync(), isTrue, reason: 'younger than 24 h');
      expect(at(orphanOld).existsSync(), isFalse);
      expect(at(flatOrphan).existsSync(), isFalse);
      // Quarantined unchanged: still decrypts under the original reference.
      final q = File(store.quarantinePathFor(orphanOld));
      expect(q.path, contains('.orphans'));
      expect(await EncryptedDocumentFileStore.decryptBytes(key, await q.readAsBytes(), orphanOld), _fakePdf);
      expect(File(store.quarantinePathFor(flatOrphan)).existsSync(), isTrue);
      expect((await store.listRefs()).toSet(), {referencedOld, orphanRecent});

      final again = await store.sweep(referenced: {referencedOld}, now: now);
      expect([again.tempFilesDeleted, again.quarantined, again.purged], [0, 0, 0], reason: 'idempotent');
    });

    test('quarantine is purged after 30 days, not before', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final orphan = await stored(store, age: const Duration(days: 90));
      await store.sweep(referenced: {otherRef}, now: now);
      final q = File(store.quarantinePathFor(orphan));
      expect(q.existsSync(), isTrue, reason: 'quarantine age counts from the sweep, not the file');

      final day29 = await store.sweep(referenced: {otherRef}, now: now.add(const Duration(days: 29)));
      expect(day29.purged, 0);
      expect(q.existsSync(), isTrue);
      final day31 = await store.sweep(referenced: {otherRef}, now: now.add(const Duration(days: 31)));
      expect(day31.purged, 1);
      expect(q.existsSync(), isFalse);
    });

    test('an empty documents table while files exist quarantines nothing', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await stored(store, age: const Duration(days: 90));
      final report = await store.sweep(referenced: const {}, now: now);
      expect(report.skippedEmptyDatabase, isTrue);
      expect(report.quarantined, 0);
      expect(at(ref).existsSync(), isTrue);
    });

    test('an unreadable database (null) quarantines nothing but still removes temp files', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await stored(store, age: const Duration(days: 90));
      final tmpFile = File('${at(ref).path}.tmp')..writeAsBytesSync([1]);
      final report = await store.sweep(referenced: null, now: now);
      expect(report.quarantined, 0);
      expect(report.tempFilesDeleted, 1);
      expect(tmpFile.existsSync(), isFalse);
      expect(at(ref).existsSync(), isTrue);
    });

    test('never overwrites a file already in quarantine', () async {
      final store = EncryptedDocumentFileStore(root, key);
      final ref = await stored(store, age: const Duration(days: 2));
      final q = File(store.quarantinePathFor(ref));
      await q.parent.create(recursive: true);
      await q.writeAsBytes([7]);
      await q.setLastModified(now);
      final report = await store.sweep(referenced: {otherRef}, now: now);
      expect(report.quarantined, 0);
      expect(at(ref).existsSync(), isTrue);
      expect(await q.readAsBytes(), [7]);
    });

    test('missing store directory is fine', () async {
      final report = await EncryptedDocumentFileStore(root, key).sweep(referenced: const {}, now: now);
      expect(report.quarantined, 0);
    });
  });
}
