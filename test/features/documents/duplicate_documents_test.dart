import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/document_file_store.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_similarity.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';

// Synthetic names and values only. Never put real patient data in tests.

/// A synthetic lab report; [hb] and [glucose] are the values that differ
/// between two different reports.
String _report({String hb = '13.1', String glucose = '96', String noise = ''}) => '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Testville Diagnostics Laboratory Report
Patient: Sample Lalitha Age 64 Sex F
Referred by Dr Test Name
Sample collected 15 Sep 2026 reported 15 Sep 2026
Haemoglobin $hb g/dL 12.0 - 15.0
Fasting blood glucose $glucose mg/dL 70 - 100
Serum creatinine 0.9 mg/dL 0.6 - 1.1
Total cholesterol 182 mg/dL below 200
Remarks clinical correlation advised $noise
End of report
''';

/// Wraps a store; runs [beforeCopy] when a file is about to be copied
/// (between the repository's first check and its transaction).
class _HookedStore implements DocumentFileStore {
  _HookedStore(this.inner);
  final DocumentFileStore inner;
  Future<void> Function()? beforeCopy;

  @override
  Future<String> importCopy(String sourcePath, {required String extension, DateTime? at}) async {
    await beforeCopy?.call();
    return inner.importCopy(sourcePath, extension: extension, at: at);
  }

  @override
  Future<Uint8List> read(String ref) => inner.read(ref);

  @override
  Future<void> delete(String ref) => inner.delete(ref);
}

void main() {
  group('text similarity (same document, different file)', () {
    test('a re-scan with a few OCR misreads looks the same; different values do not', () {
      final saved = _report();
      final rescan = _report().replaceFirst('Laboratory', 'Laboratary').replaceFirst('advised', 'advlsed');
      expect(documentTextSimilarity(saved, rescan), greaterThanOrEqualTo(nearDuplicateThreshold));
      expect(looksLikeSameDocument(saved, rescan), isTrue);
      // Case, spacing and punctuation never matter.
      expect(looksLikeSameDocument(saved, saved.toUpperCase().replaceAll(' ', '  ').replaceAll('-', ' – ')), isTrue);

      // Another day's report: same layout, different results.
      final other = _report(hb: '11.2', glucose: '131').replaceFirst('0.9 mg', '1.4 mg').replaceFirst('182', '221');
      expect(looksLikeSameDocument(saved, other), isFalse, reason: 'digits are kept: values tell reports apart');
    });

    test('too little text is never called a duplicate', () {
      expect(documentTextSimilarity('Laboratory Report', 'Laboratory Report'), isNull);
      expect(looksLikeSameDocument('Rx', 'Rx'), isFalse);
    });
  });

  group('repository', () {
    late Directory tmp;
    late AppDatabase db;
    late _HookedStore store;
    late DriftDocumentRepository documents;
    late DriftPersonRepository people;
    final pdf = Uint8List.fromList('%PDF-1.4 synthetic duplicate test'.codeUnits);

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('medrecords_dup');
      db = AppDatabase(NativeDatabase.memory());
      store = _HookedStore(LocalDocumentFileStore(Directory('${tmp.path}/store')));
      documents = DriftDocumentRepository(db, store);
      people = DriftPersonRepository(db);
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    var n = 0;
    String source() => (File('${tmp.path}/src${n++}.pdf')..writeAsBytesSync(pdf)).path;
    int storedFiles() {
      final dir = Directory('${tmp.path}/store');
      return dir.existsSync() ? dir.listSync(recursive: true).whereType<File>().length : 0;
    }

    Future<int> rows() async => (await db.select(db.documents).get()).length;

    NewDocumentMetadata meta(
      int? personId, {
      String name = 'Lalitha',
      String hash = 'synthetic-hash-1',
      bool confirmed = false,
      String? text,
      DateTime? date,
      DocumentType type = DocumentType.labReport,
    }) =>
        NewDocumentMetadata(
          type: type,
          title: 'Synthetic panel',
          patientName: name,
          personId: personId,
          contentHash: hash,
          extractedText: text,
          documentDate: date,
          sharedFileConfirmed: confirmed,
          identity: IdentityResolution(IdentityDecision.verifiedMatch, personId: personId),
        );

    test('exact duplicate for the same person is refused before copying, even when "confirmed"', () async {
      final lalitha = await people.add(name: 'Lalitha');
      final first = await documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id));
      for (final confirmed in [false, true]) {
        await expectLater(
          documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id, confirmed: confirmed)),
          throwsA(isA<DuplicateDocumentException>()
              .having((e) => e.samePerson, 'samePerson', isTrue)
              .having((e) => e.existingId, 'existingId', first.id)),
        );
      }
      expect(await rows(), 1);
      expect(storedFiles(), 1, reason: 'nothing copied or encrypted for a refused duplicate');
    });

    test('two unassigned copies count as the same person: refused even when "confirmed"', () async {
      NewDocumentMetadata unassigned({bool confirmed = false}) => NewDocumentMetadata(
            type: DocumentType.labReport,
            title: 'Synthetic panel',
            contentHash: 'synthetic-hash-u',
            sharedFileConfirmed: confirmed,
          );
      final first = await documents.importDocument(sourcePath: source(), metadata: unassigned());
      for (final confirmed in [false, true]) {
        await expectLater(
          documents.importDocument(sourcePath: source(), metadata: unassigned(confirmed: confirmed)),
          throwsA(isA<DuplicateDocumentException>()
              .having((e) => e.samePerson, 'samePerson', isTrue)
              .having((e) => e.existingId, 'existingId', first.id)),
        );
      }
      expect(await rows(), 1);
    });

    test('the same file for another person needs the confirmation', () async {
      final lalitha = await people.add(name: 'Lalitha');
      final kani = await people.add(name: 'Kanimozhi');
      await documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id));
      await expectLater(
        documents.importDocument(sourcePath: source(), metadata: meta(kani.id, name: 'Kanimozhi')),
        throwsA(isA<DuplicateDocumentException>()
            .having((e) => e.samePerson, 'samePerson', isFalse)
            .having((e) => e.existingPersonId, 'existingPersonId', lalitha.id)),
      );
      expect(storedFiles(), 1);
      final second = await documents.importDocument(
        sourcePath: source(),
        metadata: meta(kani.id, name: 'Kanimozhi', confirmed: true),
      );
      expect(second.personId, kani.id);
      expect((await documents.findAllByContentHash('synthetic-hash-1')).map((d) => d.personId), [lalitha.id, kani.id]);
    });

    test('race: two saves of the same file for the same person leave one row and one file', () async {
      final lalitha = await people.add(name: 'Lalitha');
      final results = await Future.wait([
        documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id)).then<Object>((d) => d, onError: (Object e) => e),
        documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id)).then<Object>((d) => d, onError: (Object e) => e),
      ]);
      expect(results.whereType<MedicalDocument>(), hasLength(1));
      expect(results.whereType<DuplicateDocumentException>(), hasLength(1));
      expect(await rows(), 1);
      expect(storedFiles(), 1, reason: 'the losing copy is removed again');
    });

    test('a duplicate saved while the file was being copied is caught inside the transaction', () async {
      final lalitha = await people.add(name: 'Lalitha');
      store.beforeCopy = () async {
        store.beforeCopy = null;
        // Another import of the same file commits first.
        await documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id));
      };
      await expectLater(
        documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id)),
        throwsA(isA<DuplicateDocumentException>()),
      );
      expect(await rows(), 1);
      expect(storedFiles(), 1);
    });

    test('whose record is checked again inside the transaction (person renamed meanwhile)', () async {
      final lalitha = await people.add(name: 'Lalitha');
      store.beforeCopy = () async => people.rename(lalitha.id, name: 'Sample Other');
      await expectLater(
        documents.importDocument(sourcePath: source(), metadata: meta(lalitha.id)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      expect(await rows(), 0);
      expect(storedFiles(), 0);
    });

    test('near duplicates: only the same person, type and date; similar text only', () async {
      final lalitha = await people.add(name: 'Lalitha');
      final kani = await people.add(name: 'Kanimozhi');
      final day = DateTime(2026, 9, 15);
      final saved = await documents.importDocument(
        sourcePath: source(),
        metadata: meta(lalitha.id, text: _report(), date: day),
      );
      // Another day's report of the same person and type on the same date.
      await documents.importDocument(
        sourcePath: source(),
        metadata: meta(lalitha.id, hash: 'h-other', text: _report(hb: '9.9', glucose: '140', noise: 'repeat sample'), date: DateTime(2026, 9, 1)),
      );
      final rescan = _report().replaceFirst('Laboratory', 'Laboratary');

      const defaultText = '__default_rescan__';
      Future<List<int>> near({int? person, DocumentType type = DocumentType.labReport, DateTime? date, String? text = defaultText}) async => [
            for (final d in await documents.findNearDuplicates(
              personId: person,
              type: type,
              documentDate: date,
              text: identical(text, defaultText) ? rescan : text,
            ))
              d.id,
          ];

      expect(await near(person: lalitha.id, date: day), [saved.id]);
      expect(await near(person: lalitha.id, date: DateTime(2026, 9, 15, 18, 30)), [saved.id], reason: 'date only');
      expect(await near(person: kani.id, date: day), isEmpty, reason: 'never another person\'s documents');
      expect(await near(person: null, date: day), isEmpty);
      expect(await near(person: lalitha.id, date: DateTime(2026, 9, 16)), isEmpty);
      expect(await near(person: lalitha.id, date: day, type: DocumentType.prescription), isEmpty);
      final different = _report(hb: '10.4', glucose: '150').replaceFirst('0.9 mg', '1.6 mg').replaceFirst('182', '240');
      expect(await near(person: lalitha.id, date: day, text: different), isEmpty, reason: 'different results');
      expect(await near(person: lalitha.id, date: day, text: null), isEmpty);
    });

    test('the near-duplicate lookup reads only that person, type and date (index, no full scan)', () async {
      final plan = await db.customSelect(
        'EXPLAIN QUERY PLAN SELECT id, extracted_text FROM documents '
        'WHERE person_id = ? AND document_type = ? AND document_date = ? AND extracted_text IS NOT NULL',
        variables: [Variable.withInt(1), Variable.withString('labReport'), Variable.withInt(0)],
      ).get();
      final detail = plan.map((r) => r.data['detail']).join(' | ');
      expect(detail, contains('USING INDEX'), reason: detail);
    });

    test('reprocessing (edit) updates in place: no duplicate discharge items or lab rows; edits kept', () async {
      final lalitha = await people.add(name: 'Lalitha');
      final discharge = DischargeSummaryDetails(
        admissionDate: DateTime(2026, 9, 1),
        dischargeDate: DateTime(2026, 9, 5),
        items: const [
          DischargeItem(kind: DischargeItemKind.diagnosis, text: 'Synthetic condition A'),
          DischargeItem(kind: DischargeItemKind.procedure, text: 'Synthetic procedure', detail: 'Normal'),
          DischargeItem(kind: DischargeItemKind.ecg, text: 'Sinus rhythm'),
        ],
      );
      const labs = [
        LabResult(testName: 'Haemoglobin', value: '13.1', unit: 'g/dL'),
        LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL'),
      ];
      NewDocumentMetadata m({String hb = '13.1', String procedureDetail = 'Normal'}) => NewDocumentMetadata(
            type: DocumentType.dischargeSummary,
            title: 'Synthetic discharge',
            patientName: 'Lalitha',
            personId: lalitha.id,
            contentHash: 'synthetic-hash-d',
            identity: IdentityResolution(IdentityDecision.verifiedMatch, personId: lalitha.id),
            discharge: DischargeSummaryDetails(
              admissionDate: discharge.admissionDate,
              dischargeDate: discharge.dischargeDate,
              items: [
                for (final i in discharge.items)
                  i.kind == DischargeItemKind.procedure ? DischargeItem(kind: i.kind, text: i.text, detail: procedureDetail) : i,
              ],
            ),
            labResults: [
              for (final l in labs) l.testName == 'Haemoglobin' ? LabResult(testName: l.testName, value: hb, unit: l.unit) : l,
            ],
          );
      final doc = await documents.importDocument(sourcePath: source(), metadata: m());
      Future<Map<String, int>> counts() async => {
            'documents': await rows(),
            'discharge_details': (await db.select(db.dischargeDetails).get()).length,
            'discharge_items': (await db.select(db.dischargeItems).get()).length,
            'lab_results': (await db.select(db.labResults).get()).length,
          };
      final before = await counts();
      expect(before, {'documents': 1, 'discharge_details': 1, 'discharge_items': 3, 'lab_results': 2});

      // Re-read / edit twice: the user corrected a value and a finding.
      await documents.updateDocument(doc, m(hb: '12.8', procedureDetail: 'Minimal disease'));
      final again = await documents.updateDocument((await documents.findById(doc.id))!, m(hb: '12.8', procedureDetail: 'Minimal disease'));
      expect(await counts(), before);
      expect(again.labResults.firstWhere((l) => l.testName == 'Haemoglobin').value, '12.8');
      expect(again.discharge!.of(DischargeItemKind.procedure).single.detail, 'Minimal disease');
      expect(again.contentHash, 'synthetic-hash-d', reason: 'the file fingerprint is never changed by an edit');
      expect(storedFiles(), 1);
    });
  });
}
