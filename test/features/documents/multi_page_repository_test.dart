import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/security/secure_startup.dart';
import 'package:medrecords/core/storage/encrypted_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_pages.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

/// Synthetic page bytes only. Never put real medical documents in tests.
Uint8List _page(int n) => Uint8List.fromList('synthetic page image $n'.codeUnits);

void main() {
  final key = Uint8List.fromList(List.generate(32, (i) => i * 5));
  late Directory tmp;
  late Directory docsDir;
  late AppDatabase db;
  late EncryptedDocumentFileStore files;
  late DriftDocumentRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_pages');
    docsDir = Directory('${tmp.path}/documents');
    db = AppDatabase(NativeDatabase.memory());
    files = EncryptedDocumentFileStore(docsDir, key);
    repo = DriftDocumentRepository(db, files);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<List<NewPage>> pages(List<int> ns) async => [
        for (final n in ns)
          NewPage(
            sourcePath: (await File('${tmp.path}/p$n-${ns.join()}.jpg').writeAsBytes(_page(n))).path,
            contentHash: 'hash$n',
          ),
      ];

  NewDocumentMetadata meta(String title, List<int> ns, {List<LabResult> labs = const [], String? text}) =>
      NewDocumentMetadata(
        type: DocumentType.labReport,
        title: title,
        contentHash: combinedPagesHash([for (final n in ns) 'hash$n']),
        labResults: labs,
        extractedText: text,
      );

  int storedFiles() => docsDir.existsSync() ? docsDir.listSync(recursive: true).whereType<File>().length : 0;

  test('each page is stored encrypted as its own file, read back in order, and deleted with the record', () async {
    final doc = await repo.importPages(pages: await pages([1, 2, 3]), metadata: meta('Synthetic CBC', [1, 2, 3]));
    expect(doc.pageCount, 3);
    expect(doc.pages.map((p) => p.position), [0, 1, 2]);
    expect(doc.fileRef, doc.pages.first.fileRef, reason: 'page 1 is the main file');
    expect(storedFiles(), 3);
    for (final (i, p) in doc.pages.indexed) {
      final raw = await File([docsDir.path, ...p.fileRef.split('/')].join(Platform.pathSeparator)).readAsBytes();
      expect(EncryptedDocumentFileStore.isEncrypted(raw), isTrue);
      expect(await repo.readPage(p), _page(i + 1));
    }
    await repo.delete(doc);
    expect(storedFiles(), 0);
    expect(await db.select(db.documentPages).get(), isEmpty);
  });

  test('a single file is saved as one page', () async {
    final doc = await repo.importDocument(
        sourcePath: (await pages([7])).single.sourcePath, metadata: meta('One', [7]));
    expect(doc.pageCount, 1);
    expect(doc.pages.single.fileRef, doc.fileRef);
    expect(doc.contentHash, 'hash7');
  });

  test('the same pages saved again (any order) are an exact duplicate', () async {
    await repo.importPages(pages: await pages([1, 2]), metadata: meta('A', [1, 2]));
    await expectLater(
      repo.importPages(pages: await pages([2, 1]), metadata: meta('B', [2, 1])),
      throwsA(isA<DuplicateDocumentException>().having((e) => e.samePerson, 'samePerson', isTrue)),
    );
    expect(storedFiles(), 2, reason: 'nothing copied for the refused save');
  });

  test('startup sweep treats every page file as referenced', () async {
    await repo.importPages(pages: await pages([1, 2, 3]), metadata: meta('A', [1, 2, 3]));
    final report = await recoverDocumentStorage(
        database: db, files: files, now: () => DateTime.now().add(const Duration(days: 30))); // l10n-ignore
    expect(report.quarantined, 0);
    expect(storedFiles(), 3);
  });

  test('reorder and rotation are saved; page 1 becomes the main file', () async {
    final doc = await repo.importPages(pages: await pages([1, 2, 3]), metadata: meta('A', [1, 2, 3]));
    final ids = [for (final p in doc.pages) p.id!];
    await repo.reorderPages(doc.id, [ids[2], ids[0], ids[1]]);
    await repo.setPageRotation(ids[0], 5);
    final again = (await repo.findById(doc.id))!;
    expect(again.pages.map((p) => p.id), [ids[2], ids[0], ids[1]]);
    expect(again.fileRef, again.pages.first.fileRef);
    expect(again.pages[1].rotation, 1);
    expect(() => repo.reorderPages(doc.id, [ids[0]]), throwsArgumentError);
  });

  test('combining appends pages and lists without repeats and removes the other record only', () async {
    final a = await repo.importPages(
      pages: await pages([1, 2]),
      metadata: meta('Synthetic A', [1, 2],
          labs: const [LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL', page: 1)], text: 'page one'),
    );
    final b = await repo.importPages(
      pages: await pages([3]),
      metadata: meta('Synthetic B', [3],
          labs: const [
            LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL', page: 1),
            LabResult(testName: 'Platelets', value: '2.5', unit: 'lakh/cumm', page: 1),
          ],
          text: 'page three'),
    );
    final combined = await repo.combineRecords(targetId: a.id, otherId: b.id);
    expect(combined.title, 'Synthetic A');
    expect(combined.pageCount, 3);
    expect(combined.labResults.map((l) => (l.testName, l.page)), [('Haemoglobin', 1), ('Platelets', 3)]);
    expect(combined.extractedText, 'page one\n\npage three');
    expect(combined.contentHash, combinedPagesHash(['hash1', 'hash2', 'hash3']));
    expect(await repo.findById(b.id), isNull);
    expect(storedFiles(), 3, reason: 'no page file is deleted');
  });
}
