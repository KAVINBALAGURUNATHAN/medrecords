import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/identity.dart';
import '../../helpers/test_clock.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/security/secure_startup.dart';
import 'package:medrecords/core/storage/document_file_store.dart';
import 'package:medrecords/core/storage/encrypted_document_file_store.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/follow_up.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

/// Synthetic test bytes only. Never put real medical documents in tests.
final _fakePdf = Uint8List.fromList('%PDF-1.4 fake test document'.codeUnits);

void main() {
  late Directory tmp;
  late Directory storeDir;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_test');
    storeDir = Directory('${tmp.path}/store');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(storeDir));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<File> sourceFile(String name, [Uint8List? bytes]) async {
    final f = File('${tmp.path}/$name');
    await f.writeAsBytes(bytes ?? _fakePdf);
    return f;
  }

  NewDocumentMetadata meta(String title, DateTime date) => NewDocumentMetadata(
        type: DocumentType.prescription,
        title: title,
        documentDate: date,
        doctor: '  Dr. Test ',
        hospital: '',
      );

  group('analyzing a saved record', () {
    Future<MedicalDocument> fileOnly() async => repo.importDocument(
          sourcePath: (await sourceFile('synthetic.pdf')).path,
          metadata: const NewDocumentMetadata(
            type: DocumentType.other,
            title: 'Other',
            extractionSource: ExtractionSource.manual,
          ),
        );

    test('stores the reading, with hospital identifiers removed', () async {
      final saved = await fileOnly();
      final after = await repo.updateDocument(
        saved,
        const NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Synthetic',
          replacesReading: true,
          extractedText: 'UHID: SYN12345\nHaemoglobin 13.5',
          extractionSource: ExtractionSource.ocr,
          extractionEngine: ExtractionEngine.rules,
        ),
      );
      expect(after.extractionSource, ExtractionSource.ocr);
      expect(after.extractionEngine, ExtractionEngine.rules);
      expect(after.extractedText, contains('Haemoglobin 13.5'));
      expect(after.extractedText, isNot(contains('SYN12345')));
      expect(after.fileRef, saved.fileRef);
    });

    test('an ordinary edit still leaves the reading alone', () async {
      final saved = await fileOnly();
      final after = await repo.updateDocument(
        saved,
        const NewDocumentMetadata(type: DocumentType.other, title: 'Renamed', extractedText: 'changed', extractionSource: ExtractionSource.ocr),
      );
      expect(after.extractedText, saved.extractedText);
      expect(after.extractionSource, ExtractionSource.manual);
    });
  });

  test('import copies file privately, leaves source unchanged, saves row',
      () async {
    final source = await sourceFile('Patient_Name_report.pdf');

    final doc = await repo.importDocument(
      sourcePath: source.path,
      metadata: meta('Report', DateTime(2026, 9, 28, 15, 30)),
    );

    expect(doc.fileKind, DocumentFileKind.pdf);
    expect(doc.documentDate, DateTime(2026, 9, 28));
    expect(doc.doctor, 'Dr. Test');
    expect(doc.hospital, isNull);
    // Stored name is random: original file name never reaches the store.
    expect(doc.fileRef, isNot(contains('Patient')));
    expect(await source.readAsBytes(), _fakePdf);
    expect(await repo.readOriginal(doc), _fakePdf);
    expect(storeDir.listSync(recursive: true).whereType<File>(), hasLength(1));
  });

  test('date-only values keep their calendar day (UTC input, late evening)', () async {
    final source = await sourceFile('d.pdf');
    final doc = await repo.importDocument(
      sourcePath: source.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Report',
        // A UTC midnight (as parsed from "2026-09-15T00:00:00Z") and times
        // late in the day must not move to the day before or after.
        documentDate: DateTime.utc(2026, 9, 15),
        reportDate: DateTime(2026, 9, 16, 23, 59),
        followUpDate: DateTime.utc(2026, 10, 20, 23, 30),
      ),
    );
    final read = (await repo.watchAll().first).single;
    for (final d in [doc, read]) {
      expect(d.documentDate, DateTime(2026, 9, 15));
      expect(d.documentDate!.isUtc, isFalse);
      expect(d.reportDate, DateTime(2026, 9, 16));
      expect(d.followUpDate, DateTime(2026, 10, 20));
    }
  });

  test('timeline is ordered newest document date first', () async {
    final a = await sourceFile('a.pdf');
    final b = await sourceFile('b.jpg');
    await repo.importDocument(
        sourcePath: a.path, metadata: meta('Older', DateTime(2026, 9, 26)));
    await repo.importDocument(
        sourcePath: b.path, metadata: meta('Newer', DateTime(2026, 9, 28)));

    final docs = await repo.watchAll().first;
    expect(docs.map((d) => d.title), ['Newer', 'Older']);
    expect(docs.first.fileKind, DocumentFileKind.image);
  });

  test('unsupported extension is rejected without storing anything',
      () async {
    final source = await sourceFile('notes.docx');
    await expectLater(
      repo.importDocument(
          sourcePath: source.path, metadata: meta('x', DateTime(2026))),
      throwsA(isA<UnsupportedDocumentFormatException>()),
    );
    expect(storeDir.existsSync(), isFalse);
  });

  test('failed DB insert removes the copied file (no orphans)', () async {
    final source = await sourceFile('a.pdf');
    // Empty title violates the column length constraint.
    await expectLater(
      repo.importDocument(
          sourcePath: source.path, metadata: meta('   ', DateTime(2026))),
      throwsA(anything),
    );
    expect(storeDir.listSync(recursive: true).whereType<File>(), isEmpty);
    expect(await repo.watchAll().first, isEmpty);
  });

  test('delete removes row and stored file', () async {
    final source = await sourceFile('a.pdf');
    final doc = await repo.importDocument(
        sourcePath: source.path, metadata: meta('x', DateTime(2026)));

    await repo.delete(doc);

    expect(await repo.findById(doc.id), isNull);
    expect(storeDir.listSync(recursive: true).whereType<File>(), isEmpty);
    expect(source.existsSync(), isTrue);
  });

  test('file store rejects refs that could escape its directory', () async {
    final store = LocalDocumentFileStore(storeDir);
    expect(() => store.read('../../secrets.db'), throwsArgumentError);
    expect(() => store.delete('/etc/passwd'), throwsArgumentError);
  });

  group('schema v2 details', () {
    NewDocumentMetadata fullMeta({DateTime? documentDate, DateTime? followUpDate, String hash = 'hash-abc-123'}) =>
        NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Synthetic Lab Report',
          documentDate: documentDate,
          doctor: 'Dr. Test Name',
          hospital: 'Test Clinic',
          patientName: 'Test Patient',
          notes: 'Synthetic note',
          followUpDate: followUpDate,
          extractedText: 'SYNTHETIC TEST DATA',
          extractionSource: ExtractionSource.ocr,
          contentHash: hash,
          labResults: const [
            LabResult(
                testName: 'Haemoglobin',
                value: '13.1',
                unit: 'g/dL',
                referenceRange: '12.0 - 15.0',
                flag: 'L'),
            LabResult(testName: 'Platelets', value: '250', unit: '10^3/uL'),
          ],
          medicines: const [
            Medicine(
                name: 'Testamol 10 mg tablet',
                dosage: '1 tablet',
                frequency: 'Once daily',
                duration: '5 days',
                instructions: 'After food'),
          ],
          imaging: const ImagingReport(
              scanType: 'X-ray',
              bodyPart: 'Chest',
              findings: 'Synthetic findings',
              impression: 'Synthetic impression'),
          bill: const MedicalBill(
            billNumber: 'TB-001',
            totalAmount: '1,500.00',
            items: [
              BillItem(description: 'Consultation', amount: '500.00'),
              BillItem(description: 'Lab tests', amount: '1,000.00'),
            ],
          ),
        );

    test('import with full metadata round-trips through findById', () async {
      final source = await sourceFile('full.pdf');
      final imported = await repo.importDocument(
        sourcePath: source.path,
        metadata: fullMeta(
            documentDate: DateTime(2026, 9, 15, 10, 45),
            followUpDate: DateTime(2026, 10, 10)),
      );

      final doc = (await repo.findById(imported.id))!;
      expect(doc.type, DocumentType.labReport);
      expect(doc.title, 'Synthetic Lab Report');
      expect(doc.documentDate, DateTime(2026, 9, 15));
      expect(doc.followUpDate, DateTime(2026, 10, 10));
      expect(doc.doctor, 'Dr. Test Name');
      expect(doc.hospital, 'Test Clinic');
      expect(doc.patientName, 'Test Patient');
      expect(doc.notes, 'Synthetic note');
      expect(doc.extractedText, 'SYNTHETIC TEST DATA');
      expect(doc.extractionSource, ExtractionSource.ocr);

      expect(doc.labResults.map((t) => t.testName), ['Haemoglobin', 'Platelets']);
      final hb = doc.labResults.first;
      expect(hb.value, '13.1');
      expect(hb.unit, 'g/dL');
      expect(hb.referenceRange, '12.0 - 15.0');
      expect(hb.flag, 'L');
      expect(doc.labResults[1].referenceRange, isNull);
      expect(doc.labResults[1].flag, isNull);

      final med = doc.medicines.single;
      expect(med.name, 'Testamol 10 mg tablet');
      expect(med.dosage, '1 tablet');
      expect(med.frequency, 'Once daily');
      expect(med.duration, '5 days');
      expect(med.instructions, 'After food');

      expect(doc.imaging!.scanType, 'X-ray');
      expect(doc.imaging!.bodyPart, 'Chest');
      expect(doc.imaging!.findings, 'Synthetic findings');
      expect(doc.imaging!.impression, 'Synthetic impression');

      expect(doc.bill!.billNumber, 'TB-001');
      expect(doc.bill!.totalAmount, '1,500.00');
      expect(doc.bill!.items.map((i) => (i.description, i.amount)),
          [('Consultation', '500.00'), ('Lab tests', '1,000.00')]);

      // contentHash is not exposed on MedicalDocument; verify via lookup.
      expect((await repo.findByContentHash('hash-abc-123'))?.id, imported.id);
    });

    test('missing values are stored as NULL, never placeholder text', () async {
      final source = await sourceFile('sparse.pdf');
      final imported = await repo.importDocument(
        sourcePath: source.path,
        metadata: const NewDocumentMetadata(
          type: DocumentType.other,
          title: 'Undated note',
          documentDate: null,
          doctor: null,
          hospital: '  ',
          notes: '  ',
          patientName: '',
        ),
      );

      final doc = (await repo.findById(imported.id))!;
      expect(doc.documentDate, isNull);
      expect(doc.doctor, isNull);
      expect(doc.hospital, isNull);
      expect(doc.notes, isNull);
      expect(doc.patientName, isNull);
      expect(doc.followUpDate, isNull);
      expect(doc.extractionSource, isNull);
      expect(doc.labResults, isEmpty);
      expect(doc.medicines, isEmpty);
      expect(doc.imaging, isNull);
      expect(doc.bill, isNull);

      final rows = await db
          .customSelect('SELECT document_date, doctor, hospital, notes, '
              'patient_name, follow_up_date, content_hash FROM documents')
          .get();
      final data = rows.single.data;
      for (final column in [
        'document_date',
        'doctor',
        'hospital',
        'notes',
        'patient_name',
        'follow_up_date',
        'content_hash',
      ]) {
        expect(data[column], isNull, reason: '$column must be SQL NULL');
      }
      // Empty details produce no detail rows.
      expect(await db.select(db.imagingReports).get(), isEmpty);
      expect(await db.select(db.medicalBills).get(), isEmpty);
    });

    test('blank list rows are skipped, remaining order preserved', () async {
      final source = await sourceFile('blank_rows.pdf');
      final imported = await repo.importDocument(
        sourcePath: source.path,
        metadata: const NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Rows',
          labResults: [
            LabResult(testName: 'Glucose', value: '95'),
            LabResult(testName: '', value: '7'),
            LabResult(testName: '   ', value: '8'),
            LabResult(testName: 'Creatinine', value: '0.9'),
          ],
          medicines: [Medicine(name: ' '), Medicine(name: 'Testamol')],
          bill: MedicalBill(items: [
            BillItem(description: '', amount: '10'),
            BillItem(description: 'Room', amount: '20'),
          ]),
        ),
      );

      final doc = (await repo.findById(imported.id))!;
      expect(doc.labResults.map((t) => t.testName), ['Glucose', 'Creatinine']);
      expect(doc.medicines.map((m) => m.name), ['Testamol']);
      expect(doc.bill!.items.map((i) => i.description), ['Room']);
      expect(await db.select(db.labResults).get(), hasLength(2));
      expect(await db.select(db.medicines).get(), hasLength(1));
      expect(await db.select(db.billItems).get(), hasLength(1));
    });

    test('findByContentHash finds by hash and returns null when unknown',
        () async {
      final a = await sourceFile('a.pdf');
      final b = await sourceFile('b.pdf');
      final first = await repo.importDocument(
        sourcePath: a.path,
        metadata: const NewDocumentMetadata(
            type: DocumentType.other, title: 'First', contentHash: 'hash-1'),
      );
      await repo.importDocument(
        sourcePath: b.path,
        metadata: const NewDocumentMetadata(
            type: DocumentType.other, title: 'Second', contentHash: 'hash-2'),
      );

      final found = await repo.findByContentHash('hash-1');
      expect(found?.id, first.id);
      expect(found?.title, 'First');
      expect(await repo.findByContentHash('hash-unknown'), isNull);
    });

    test('deleting a document cascades to all detail tables', () async {
      final keep = await sourceFile('keep.pdf');
      final remove = await sourceFile('remove.pdf');
      final kept = await repo.importDocument(
          sourcePath: keep.path,
          metadata: fullMeta(documentDate: DateTime(2026, 1, 1)));
      final doomed = await repo.importDocument(
          sourcePath: remove.path,
          metadata: fullMeta(documentDate: DateTime(2026, 2, 1), hash: 'hash-remove'));

      Future<Map<String, int>> countsFor(int id) async => {
            'lab_results': (await (db.select(db.labResults)
                      ..where((t) => t.documentId.equals(id)))
                    .get())
                .length,
            'medicines': (await (db.select(db.medicines)
                      ..where((t) => t.documentId.equals(id)))
                    .get())
                .length,
            'imaging_reports': (await (db.select(db.imagingReports)
                      ..where((t) => t.documentId.equals(id)))
                    .get())
                .length,
            'medical_bills': (await (db.select(db.medicalBills)
                      ..where((t) => t.documentId.equals(id)))
                    .get())
                .length,
            'bill_items': (await (db.select(db.billItems)
                      ..where((t) => t.documentId.equals(id)))
                    .get())
                .length,
          };

      const fullCounts = {
        'lab_results': 2,
        'medicines': 1,
        'imaging_reports': 1,
        'medical_bills': 1,
        'bill_items': 2,
      };
      expect(await countsFor(doomed.id), fullCounts);

      await repo.delete(doomed);

      expect(await countsFor(doomed.id), {
        'lab_results': 0,
        'medicines': 0,
        'imaging_reports': 0,
        'medical_bills': 0,
        'bill_items': 0,
      });
      // The other document's details are untouched.
      expect(await countsFor(kept.id), fullCounts);
    });

    test('watchAll orders dated documents newest first, undated last',
        () async {
      Future<void> add(String title, DateTime? date) async {
        final f = await sourceFile('$title.pdf');
        await repo.importDocument(
          sourcePath: f.path,
          metadata: NewDocumentMetadata(
              type: DocumentType.other, title: title, documentDate: date),
        );
      }

      await add('Undated', null);
      await add('Oldest', DateTime(2025, 1, 5));
      await add('Newest', DateTime(2026, 9, 30));
      await add('Middle', DateTime(2026, 3, 12));

      final docs = await repo.watchAll().first;
      expect(docs.map((d) => d.title), ['Newest', 'Middle', 'Oldest', 'Undated']);
    });

    test('updateDocument replaces fields and details; file, text and hash untouched', () async {
      final source = await sourceFile('lab.pdf');
      final doc = await repo.importDocument(
        sourcePath: source.path,
        metadata: const NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Lab',
          hospital: 'Testville Diagnostics',
          patientAge: '61 Y',
          extractedText: 'synthetic text',
          contentHash: 'hash-1',
          labResults: [
            LabResult(testName: 'Creatinine', value: '0.7', unit: 'mg/dL', method: 'Jaffe'),
            LabResult(testName: 'Urea', value: '21'),
          ],
        ),
      );
      final updated = await repo.updateDocument(
        doc,
        const NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Kidney panel',
          hospital: null,
          patientAge: '61 Y 4 M',
          patientSex: 'F',
          doctor: 'Dr.SELF',
          doctorRole: 'Referring doctor',
          doctorSourceLabel: 'Ref Doctor',
          labResults: [LabResult(testName: 'Creatinine', value: '0.72', unit: 'mg/dL', method: 'Jaffe')],
        ),
      );
      expect(updated.id, doc.id);
      expect(updated.title, 'Kidney panel');
      expect(updated.hospital, isNull, reason: 'a cleared field is saved as NULL');
      expect(updated.patientAge, '61 Y 4 M');
      expect(updated.patientSex, 'F');
      expect(updated.doctorRole, 'Referring doctor');
      expect(updated.doctorSourceLabel, 'Ref Doctor');
      expect(updated.labResults.map((l) => '${l.testName}=${l.value} ${l.method}'), ['Creatinine=0.72 Jaffe']);
      // Never changed by an edit.
      expect(updated.fileRef, doc.fileRef);
      expect(updated.createdAt, doc.createdAt);
      expect(updated.extractedText, 'synthetic text');
      expect(await repo.findByContentHash('hash-1'), isNotNull);
    });
  });
  test('saves what the document says about the follow-up, never a made-up date', () async {
    final source = await sourceFile('rx.pdf');
    final doc = await repo.importDocument(
      sourcePath: source.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Prescription',
        documentDate: DateTime(2026, 9, 15),
        followUpInstructions: 'Review after 4 weeks',
      ),
    );
    var saved = (await repo.findById(doc.id))!;
    expect(saved.followUpDate, isNull, reason: 'an interval is never turned into a date');
    expect(saved.followUpKind, FollowUpKind.interval);
    expect(saved.followUpIntervalValue, 4);
    expect(saved.followUpIntervalUnit, FollowUpIntervalUnit.weeks);

    saved = await repo.updateDocument(
      saved,
      NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Prescription',
        documentDate: DateTime(2026, 9, 15),
        followUpInstructions: 'No follow-up required',
      ),
    );
    saved = (await repo.findById(doc.id))!;
    expect(saved.followUpKind, FollowUpKind.none);
    expect(saved.followUpIntervalValue, isNull);
    expect(saved.followUpDate, isNull);
  });

  group('lab rows are stored once (Records and Health read the same rows)', () {
    const kidney = [
      // Synthetic: one value printed in two panels is stored as two rows,
      // exactly as printed; nothing is merged or dropped when saving.
      LabResult(testName: 'BLOOD UREA NITROGEN , SERUM', value: '14', unit: 'mg/dL'),
      LabResult(testName: 'BLOOD UREA NITROGEN', value: '14', unit: 'mg/dL'),
      LabResult(testName: 'CREATININE', value: '0.8', unit: 'mg/dL', page: 1),
    ];

    Future<int> labRowCount() async => (await db.select(db.labResults).get()).length;

    Future<MedicalDocument> importLab(String name, {int? personId, String? hospital}) async =>
        repo.importDocument(
          sourcePath: (await sourceFile(name)).path,
          metadata: NewDocumentMetadata(
            type: DocumentType.labReport,
            title: name,
            hospital: hospital,
            personId: personId, identity: chosenBy(personId),
            labResults: kidney,
          ),
        );

    test('saving the review again replaces the rows; it never appends', () async {
      final doc = await importLab('a.pdf');
      expect(await labRowCount(), 3);
      var current = doc;
      for (var i = 0; i < 3; i++) {
        current = await repo.updateDocument(
          current,
          NewDocumentMetadata(type: DocumentType.labReport, title: 'Edited $i', labResults: current.labResults),
        );
      }
      expect(await labRowCount(), 3);
      expect(current.labResults.map((l) => l.testName), kidney.map((l) => l.testName));
      expect(current.labResults.map((l) => l.page), [null, null, 1]);
    });

    test('re-saving with a user-edited value keeps the edit and adds no row', () async {
      final doc = await importLab('edit.pdf');
      final edited = [
        for (final l in doc.labResults)
          l.testName == 'CREATININE'
              ? LabResult(testName: l.testName, value: '0.9', unit: l.unit, page: l.page)
              : l,
      ];
      final saved = await repo.updateDocument(
        doc,
        NewDocumentMetadata(type: DocumentType.labReport, title: 'Edited', labResults: edited),
      );
      expect(await labRowCount(), 3);
      expect(saved.labResults.map((l) => l.value), ['14', '14', '0.9']);
    });

    test('the same file saved twice: both kept, its hash read back, results counted once', () async {
      // Unassigned first; the second for someone, after "Add anyway" (two
      // unassigned copies count as the same person and are refused).
      final someone = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Synthetic C'));
      Future<MedicalDocument> save(String name, {bool confirmed = false, int? personId}) async => repo.importDocument(
            sourcePath: (await sourceFile(name)).path,
            metadata: NewDocumentMetadata(
              type: DocumentType.labReport,
              title: 'Kidney screen',
              documentDate: DateTime(2026, 3, 14),
              contentHash: 'synthetic-hash',
              labResults: kidney,
              sharedFileConfirmed: confirmed,
              personId: personId,
              identity: chosenBy(personId),
            ),
          );
      final first = await save('a.pdf');
      final second = await save('b.pdf', confirmed: true, personId: someone);
      expect(first.contentHash, 'synthetic-hash');
      expect(await labRowCount(), 6, reason: 'nothing is deleted or merged in the database');
      final docs = await repo.watchSummaries().first;
      expect(docs.map((d) => d.contentHash), ['synthetic-hash', 'synthetic-hash']);
      expect(sameReportCopyRows(docs), {second.id: {0, 2}});
      final view = buildTestResults(docs, now: DateTime(2026, 10, 1));
      expect({for (final t in view.tests) t.name: t.results.length}, {'BUN (Blood Urea Nitrogen)': 1, 'Creatinine': 1});
    });

    test('a failed re-save leaves the earlier rows (one transaction)', () async {
      final doc = await importLab('b.pdf');
      await expectLater(
        repo.updateDocument(
          doc,
          // person 999 does not exist: the foreign key fails after the old
          // rows were deleted inside the transaction.
          const NewDocumentMetadata(type: DocumentType.labReport, title: 'X', personId: 999, labResults: kidney),
        ),
        throwsA(anything),
      );
      expect(await labRowCount(), 3);
      expect((await repo.findById(doc.id))!.labResults, hasLength(3));
    });

    test('reads never multiply rows by people, hospitals or visits', () async {
      final amma = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Synthetic A'));
      final appa = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Synthetic B'));
      // Same hospital for both people, two visits each.
      final a = await importLab('a.pdf', personId: amma, hospital: 'Testville Lab');
      final b = await importLab('b.pdf', personId: appa, hospital: 'Testville Lab');
      final hospitalId = a.hospitalId!;
      expect(b.hospitalId, hospitalId);
      for (final p in [amma, amma, appa, appa]) {
        await db.into(db.hospitalVisits).insert(HospitalVisitsCompanion.insert(personId: p, hospitalId: Value(hospitalId)));
      }
      expect(await labRowCount(), 6);
      for (final docs in [await repo.watchAll().first, await repo.watchSummaries().first]) {
        expect(docs, hasLength(2));
        for (final d in docs) {
          expect(d.labResults, hasLength(3), reason: 'document ${d.id}');
        }
        // Each person sees only their own document's rows.
        expect(docs.where((d) => d.personId == amma).single.id, a.id);
        expect(docs.where((d) => d.personId == appa).single.id, b.id);
      }
      expect((await repo.findById(a.id))!.labResults, hasLength(3));
    });
  });

  test('reference sections are saved per record, replaced on edit and deleted with it', () async {
    const ref = ReferenceSection(title: 'Comment:', body: 'G1 Normal or high >=90\nG2 Mildly decreased 60-89', page: 3, firstLine: 64);
    NewDocumentMetadata lab(String title, int person, List<ReferenceSection> refs) => NewDocumentMetadata(
          type: DocumentType.labReport,
          title: title,
          documentDate: DateTime(2026, 3, 14),
          personId: person, identity: chosenBy(person),
          labResults: const [LabResult(testName: 'eGFR', value: '88.10')],
          referenceSections: refs,
        );
    final asha = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Synthetic Asha'));
    final ravi = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Synthetic Ravi'));
    final a = await repo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: lab('A', asha, const [ref]));
    final b = await repo.importDocument(sourcePath: (await sourceFile('b.pdf')).path, metadata: lab('B', ravi, const []));
    final loadedA = (await repo.findById(a.id))!;
    expect(loadedA.referenceSections.single.body, ref.body);
    expect(loadedA.referenceSections.single.page, 3);
    expect(loadedA.referenceSections.single.firstLine, 64);
    expect(loadedA.labResults.single.testName, 'eGFR', reason: 'reference rows are never lab results');
    // Patient isolation: another person's record has none.
    expect((await repo.findById(b.id))!.referenceSections, isEmpty);
    final all = await repo.watchAll().first;
    expect(all.firstWhere((d) => d.id == b.id).referenceSections, isEmpty);
    expect(all.firstWhere((d) => d.id == a.id).referenceSections, hasLength(1));
    // Edit replaces the list as a whole.
    await repo.updateDocument(loadedA, lab('A', asha, const []));
    expect((await repo.findById(a.id))!.referenceSections, isEmpty);
    await repo.updateDocument(loadedA, lab('A', asha, const [ref, ref]));
    expect((await repo.findById(a.id))!.referenceSections, hasLength(2));
    // Cascade on delete.
    await repo.delete((await repo.findById(a.id))!);
    expect(await db.select(db.referenceSections).get(), isEmpty);
  });

  group('encrypted monthly storage', () {
    final key = Uint8List.fromList(List.generate(32, (i) => i * 3));
    late Directory docsDir;
    late EncryptedDocumentFileStore files;
    late DriftDocumentRepository encRepo;

    setUp(() {
      docsDir = Directory('${tmp.path}/documents');
      files = EncryptedDocumentFileStore(docsDir, key);
      encRepo = DriftDocumentRepository(db, files);
    });

    File fileOf(String ref) => File([docsDir.path, ...ref.split('/')].join(Platform.pathSeparator));
    int storedFiles() => docsDir.existsSync() ? docsDir.listSync(recursive: true).whereType<File>().length : 0;
    Future<int> rows() async => (await db.select(db.documents).get()).length;

    test('import files under medical_records/YYYY/MM of the save time, same month as createdAt', () async {
      setTestToday(DateTime(2026, 3, 14, 10));
      final doc = await encRepo.importDocument(
          sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('Monthly', DateTime(2025, 1, 2)));
      expect(doc.fileRef, matches(RegExp(r'^medical_records/2026/03/[0-9a-f]{32}\.pdf$')),
          reason: 'filed by save time, not the document date');
      expect(doc.createdAt.year, 2026);
      expect(doc.createdAt.month, 3);
      expect(EncryptedDocumentFileStore.isEncrypted(await fileOf(doc.fileRef).readAsBytes()), isTrue);
      expect(await encRepo.readOriginal(doc), _fakePdf);
      final row = await (db.select(db.documents)..where((d) => d.id.equals(doc.id))).getSingle();
      expect(row.filePath, doc.fileRef);
    });

    test('a save just before midnight on 31 December stays in December of that year', () async {
      setTestToday(DateTime(2025, 12, 31, 23, 59, 59));
      final doc = await encRepo.importDocument(
          sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('Year end', DateTime(2025, 12, 1)));
      expect(doc.fileRef, startsWith('medical_records/2025/12/'));
      expect((doc.createdAt.year, doc.createdAt.month), (2025, 12));
    });

    test('a failed transaction leaves no file', () async {
      await expectLater(
        encRepo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('   ', DateTime(2026))),
        throwsA(anything),
      );
      expect(await rows(), 0);
      expect(storedFiles(), 0);
    });

    test('a failure reading the row back after the commit keeps the file of the committed row', () async {
      final failing = _FailingFindRepository(db, files);
      await expectLater(
        failing.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('Kept', DateTime(2026))),
        throwsA(isA<StateError>()),
      );
      final row = (await db.select(db.documents).get()).single;
      expect(fileOf(row.filePath).existsSync(), isTrue);
      expect(await files.read(row.filePath), _fakePdf);
    });

    test('an encryption failure stores nothing and saves no row', () async {
      final broken = DriftDocumentRepository(db, _ThrowingStore());
      await expectLater(
        broken.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('x', DateTime(2026))),
        throwsA(isA<StateError>()),
      );
      expect(await rows(), 0);
    });

    test('an identity rejection writes no file', () async {
      final mother = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Sample Mother'));
      await expectLater(
        encRepo.importDocument(
          sourcePath: (await sourceFile('a.pdf')).path,
          metadata: NewDocumentMetadata(
              type: DocumentType.labReport, title: 'x', patientName: 'MRS TESTA', personId: mother),
        ),
        throwsA(anything),
      );
      expect(await rows(), 0);
      expect(storedFiles(), 0);
    });

    test('the same content imported twice is still detected and gets two distinct files', () async {
      // The second copy is for someone (two unassigned copies are refused).
      final someone = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Synthetic C'));
      NewDocumentMetadata hashed(String t) => NewDocumentMetadata(
          type: DocumentType.labReport,
          title: t,
          contentHash: 'synthetic-hash',
          sharedFileConfirmed: t == 'Two',
          personId: t == 'Two' ? someone : null,
          identity: chosenBy(t == 'Two' ? someone : null));
      final first = await encRepo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: hashed('One'));
      expect((await encRepo.findByContentHash('synthetic-hash'))?.id, first.id);
      final second = await encRepo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: hashed('Two'));
      expect(second.fileRef, isNot(first.fileRef));
      expect(storedFiles(), 2);
      expect(await encRepo.readOriginal(second), _fakePdf);
    });

    test('delete removes the file the row points to, not the caller copy', () async {
      final a = await encRepo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('A', DateTime(2026)));
      final b = await encRepo.importDocument(sourcePath: (await sourceFile('b.pdf')).path, metadata: meta('B', DateTime(2026)));
      final stale = MedicalDocument(
          id: a.id, type: a.type, title: a.title, fileRef: b.fileRef, fileKind: a.fileKind, createdAt: a.createdAt);
      await encRepo.delete(stale);
      expect(await encRepo.findById(a.id), isNull);
      expect(fileOf(a.fileRef).existsSync(), isFalse);
      expect(fileOf(b.fileRef).existsSync(), isTrue, reason: "another record's file is never deleted");
      expect(await encRepo.readOriginal(b), _fakePdf);
    });

    test('legacy flat documents (encrypted or still plaintext) open and delete', () async {
      final encrypted = '${'a' * 32}.pdf';
      final plain = '${'b' * 32}.pdf';
      await files.writeRef(encrypted, _fakePdf);
      await fileOf(plain).writeAsBytes(_fakePdf);
      for (final ref in [encrypted, plain]) {
        await db.into(db.documents).insert(DocumentsCompanion.insert(
            documentType: 'prescription', title: 'Old $ref', filePath: ref, fileKind: 'pdf'));
      }
      final docs = await encRepo.watchAll().first;
      expect(docs, hasLength(2));
      for (final d in docs) {
        expect(await encRepo.readOriginal(d), _fakePdf);
        await encRepo.delete(d);
        expect(fileOf(d.fileRef).existsSync(), isFalse);
      }
      expect(await rows(), 0);
    });

    test('missing, corrupted or swapped files surface an error and never open another file', () async {
      final a = await encRepo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('A', DateTime(2026)));
      final other = Uint8List.fromList('%PDF-1.4 other synthetic'.codeUnits);
      final b = await encRepo.importDocument(
          sourcePath: (await sourceFile('b.pdf', other)).path, metadata: meta('B', DateTime(2026)));
      // B's file copied over A's: A must not show B's content.
      await fileOf(b.fileRef).copy(fileOf(a.fileRef).path);
      await expectLater(encRepo.readOriginal(a), throwsA(isA<DocumentDecryptionException>()));
      final bytes = await fileOf(b.fileRef).readAsBytes();
      bytes[40] ^= 0xFF;
      await fileOf(b.fileRef).writeAsBytes(bytes);
      await expectLater(encRepo.readOriginal(b), throwsA(isA<DocumentDecryptionException>()));
      await fileOf(b.fileRef).delete();
      await expectLater(encRepo.readOriginal(b), throwsA(isA<FileSystemException>()));
    });

    test('a crash between the file write and the commit leaves a file the sweep quarantines', () async {
      final kept = await encRepo.importDocument(sourcePath: (await sourceFile('a.pdf')).path, metadata: meta('Kept', DateTime(2026)));
      // Simulated crash: the file was written, the row never committed.
      final orphan = await files.importCopy((await sourceFile('b.pdf')).path, extension: 'pdf');
      final now = DateTime(2026, 10, 5);
      await fileOf(orphan).setLastModified(now.subtract(const Duration(days: 2)));
      await fileOf(kept.fileRef).setLastModified(now.subtract(const Duration(days: 2)));
      final report = await recoverDocumentStorage(database: db, files: files, now: () => now);
      expect(report.quarantined, 1);
      expect(fileOf(orphan).existsSync(), isFalse);
      expect(await encRepo.readOriginal(kept), _fakePdf, reason: 'referenced file untouched');
    });
  });
}

class _FailingFindRepository extends DriftDocumentRepository {
  _FailingFindRepository(super.db, super.files);

  @override
  Future<MedicalDocument?> findById(int id) async => throw StateError('synthetic read failure');
}

class _ThrowingStore implements DocumentFileStore {
  @override
  Future<String> importCopy(String sourcePath, {required String extension, DateTime? at}) async =>
      throw StateError('synthetic encryption failure');

  @override
  Future<Uint8List> read(String ref) => throw UnimplementedError();

  @override
  Future<void> delete(String ref) async {}
}
