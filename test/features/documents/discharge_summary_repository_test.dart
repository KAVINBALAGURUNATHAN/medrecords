import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

import '../../helpers/identity.dart';

/// Discharge summaries saved, read back, filed and filtered. Synthetic
/// values and bytes only.
void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;
  late DriftPersonRepository people;
  late DriftRecordsBrowser browser;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_ds');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    people = DriftPersonRepository(db);
    browser = DriftRecordsBrowser(db);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  var n = 0;
  Future<String> file([String? content]) async {
    final f = File('${tmp.path}/src${n++}.pdf');
    await f.writeAsBytes(Uint8List.fromList('%PDF-1.4 synthetic ${content ?? n}'.codeUnits));
    return f.path;
  }

  DischargeSummaryDetails details({DateTime? discharge}) => DischargeSummaryDetails(
        admissionDate: DateTime(2026, 6, 20),
        dischargeDate: discharge ?? DateTime(2026, 6, 24),
        ward: 'CCU',
        briefHistory: 'Chest pain for 15 days',
        presentingComplaints: 'Chest pain on exertion',
        pastHistory: "Parkinson's disease",
        hospitalCourse: 'Managed medically',
        examination: 'CVS: S1 S2 heard',
        vitals: 'BP 130/80 mmHg',
        dischargeCondition: 'Stable',
        items: [
          const DischargeItem(kind: DischargeItemKind.diagnosis, text: 'Coronary artery disease'),
          const DischargeItem(kind: DischargeItemKind.diagnosis, text: 'LBBB', stage: DiagnosisStage.finalDiagnosis),
          DischargeItem(kind: DischargeItemKind.procedure, text: 'CAG', detail: 'Minimal CAD', date: DateTime(2026, 6, 21)),
          const DischargeItem(kind: DischargeItemKind.ecg, text: 'ECG', detail: 'Sinus rhythm'),
          const DischargeItem(kind: DischargeItemKind.echo, text: 'ECHO', detail: 'EF 60%, no RWMA'),
          const DischargeItem(kind: DischargeItemKind.investigation, text: 'Chest X-ray', detail: 'No active lesion'),
          const DischargeItem(kind: DischargeItemKind.followUpInstruction, text: 'Low salt diet'),
          const DischargeItem(kind: DischargeItemKind.followUpInstruction, text: 'Review after 1 week'),
        ],
      );

  Future<MedicalDocument> save({
    int? personId,
    String? patientName,
    DateTime? documentDate,
    DateTime? discharge,
    String? content,
    String? extractedText,
    IdentityResolution? identity,
  }) async =>
      repo.importDocument(
        sourcePath: await file(content),
        metadata: NewDocumentMetadata(
          type: DocumentType.dischargeSummary,
          title: 'Synthetic discharge summary',
          documentDate: documentDate,
          patientName: patientName,
          personId: personId,
          identity: identity ?? chosenBy(personId),
          extractedText: extractedText,
          diagnosis: 'Coronary artery disease\nLBBB',
          medicines: const [Medicine(name: 'Tab Synthetic 75 mg', dosage: '1 tab', frequency: 'OD', route: 'PO')],
          discharge: details(discharge: discharge),
        ),
      );

  test('every discharge field round-trips, apart from the common metadata', () async {
    final doc = await save(documentDate: DateTime(2026, 6, 24));
    final back = (await repo.findById(doc.id))!;
    final d = back.discharge!;
    expect(back.type, DocumentType.dischargeSummary);
    expect((d.admissionDate, d.dischargeDate, d.ward), (DateTime(2026, 6, 20), DateTime(2026, 6, 24), 'CCU'));
    expect([d.briefHistory, d.presentingComplaints, d.pastHistory, d.hospitalCourse, d.examination, d.vitals, d.dischargeCondition],
        ['Chest pain for 15 days', 'Chest pain on exertion', "Parkinson's disease", 'Managed medically', 'CVS: S1 S2 heard', 'BP 130/80 mmHg', 'Stable']);
    expect(d.of(DischargeItemKind.diagnosis).map((i) => (i.text, i.stage)),
        [('Coronary artery disease', null), ('LBBB', DiagnosisStage.finalDiagnosis)]);
    final cag = d.of(DischargeItemKind.procedure).single;
    expect((cag.text, cag.detail, cag.date), ('CAG', 'Minimal CAD', DateTime(2026, 6, 21)));
    expect(d.of(DischargeItemKind.ecg).single.detail, 'Sinus rhythm');
    expect(d.of(DischargeItemKind.echo).single.detail, 'EF 60%, no RWMA');
    expect(d.of(DischargeItemKind.investigation).single.text, 'Chest X-ray');
    expect(d.of(DischargeItemKind.followUpInstruction).map((i) => i.text), ['Low salt diet', 'Review after 1 week']);
    expect((back.medicines.single.frequency, back.medicines.single.route), ('OD', 'PO'));
    expect(back.diagnosis, 'Coronary artery disease\nLBBB');
    // Summaries (lists) carry the details too.
    expect((await repo.watchSummaries().first).single.discharge!.ward, 'CCU');
  });

  test('editing replaces the lists; another type saves no discharge details', () async {
    final doc = await save();
    final edited = await repo.updateDocument(
      doc,
      const NewDocumentMetadata(
        type: DocumentType.dischargeSummary,
        title: 'Synthetic discharge summary',
        discharge: DischargeSummaryDetails(items: [DischargeItem(kind: DischargeItemKind.diagnosis, text: 'Anaemia')]),
      ),
    );
    expect(edited.discharge!.items.map((i) => i.text), ['Anaemia']);
    expect(edited.discharge!.ward, isNull);
    final other = await repo.updateDocument(
      edited,
      const NewDocumentMetadata(type: DocumentType.other, title: 'Synthetic'),
    );
    expect(other.discharge, isNull);
    expect(await db.select(db.dischargeItems).get(), isEmpty);
  });

  test('the timeline files a discharge summary by its discharge date, never admission or upload date', () async {
    final a = await save(documentDate: DateTime(2026, 6, 30), discharge: DateTime(2026, 6, 24));
    final b = await save(discharge: DateTime(2026, 7, 2));
    final c = await save(documentDate: DateTime(2026, 6, 26), discharge: null);
    // c: saved without a discharge date -> its document date.
    await repo.updateDocument(
      c,
      NewDocumentMetadata(
        type: DocumentType.dischargeSummary,
        title: 'No discharge date',
        documentDate: DateTime(2026, 6, 26),
        discharge: const DischargeSummaryDetails(ward: 'General'),
      ),
    );
    final docs = await repo.watchAll().first;
    final dates = {for (final d in docs) d.id: relevantDateOfDocument(d)};
    expect(dates[a.id], RelevantDate(DateTime(2026, 6, 24), DateKind.dischargeDate));
    expect(dates[b.id], RelevantDate(DateTime(2026, 7, 2), DateKind.dischargeDate));
    expect(dates[c.id]!.date, DateTime(2026, 6, 26));
    final order = [for (final e in timelineEntries(docs)) if (e is MedicalDocument) e.id];
    expect(order, [b.id, c.id, a.id]);
  });

  test('retrieval by person and date range, and the type filter (SQL)', () async {
    final asha = await people.add(name: 'Synthetic Asha');
    final ravi = await people.add(name: 'Synthetic Ravi');
    final mine = await save(personId: asha.id, discharge: DateTime(2026, 6, 24));
    await save(personId: ravi.id, discharge: DateTime(2026, 6, 25));
    await save(personId: asha.id, discharge: DateTime(2025, 1, 5));
    await repo.importDocument(
      sourcePath: await file(),
      metadata: NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Synthetic prescription',
        documentDate: DateTime(2026, 6, 24),
        personId: asha.id,
        identity: chosenBy(asha.id),
      ),
    );
    final june = await browser.entries(
      PersonFilter.person(asha.id),
      from: DateTime(2026, 6, 1),
      toExclusive: DateTime(2026, 7, 1),
      type: DocumentType.dischargeSummary,
    );
    expect(june.map((e) => e.id), [mine.id]);
    expect(june.single.relevantDate, RelevantDate(DateTime(2026, 6, 24), DateKind.dischargeDate));
    final all = await browser.entries(PersonFilter.person(asha.id), type: DocumentType.dischargeSummary);
    expect(all, hasLength(2));
    expect((await repo.watchSummaries(person: PersonFilter.person(ravi.id)).first).single.discharge!.dischargeDate,
        DateTime(2026, 6, 25));
  });

  test('the patient-name identity check still applies', () async {
    final asha = await people.add(name: 'Synthetic Asha');
    await expectLater(
      save(personId: asha.id, patientName: 'Synthetic Someone Else', identity: null),
      throwsA(isA<IdentityNotResolvedException>()),
    );
    expect(await db.select(db.documents).get(), isEmpty);
    expect(await db.select(db.dischargeDetails).get(), isEmpty);
    final ok = await save(personId: asha.id, patientName: 'Synthetic Asha', identity: null);
    expect(ok.personId, asha.id);
  });

  test('a duplicate file is found by its fingerprint', () async {
    final doc = await repo.importDocument(
      sourcePath: await file('same'),
      metadata: const NewDocumentMetadata(type: DocumentType.dischargeSummary, title: 'Synthetic', contentHash: 'abc123'),
    );
    expect((await repo.findByContentHash('abc123'))!.id, doc.id);
  });

  test('hospital identifiers are never stored, even in the read text', () async {
    final doc = await save(extractedText: 'DISCHARGE SUMMARY\nUHID: SYN-0042 IP No: IP/24/1234\nDiagnosis: LBBB');
    final back = (await repo.findById(doc.id))!;
    expect(back.extractedText, 'DISCHARGE SUMMARY\nUHID: [removed] IP No: [removed]\nDiagnosis: LBBB');
    final row = await db.select(db.documents).getSingle();
    expect((row.patientIdNumber, row.visitId), (null, null));
  });
  test('other details: saved for any type, replaced on edit, identifiers never stored or searchable', () async {
    final doc = await repo.importDocument(
      sourcePath: await file(),
      metadata: const NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Synthetic lab report',
        extractedText: 'HOSP NO: 0900123456\nHosp.No. SYN-77\nU.H.I.D: SYN-88\nLab ID: LB-5501\nBarcode: 889900112233\n'
            'MRD No.: 77703\nSpecimen: Serum',
        otherDetails: [
          OtherDetail(label: 'Specimen', value: 'Serum'),
          OtherDetail(label: 'Blood Group', value: 'B+ (MRN 445566)'),
          OtherDetail(label: 'Lab ID', value: 'LB-5501'),
        ],
      ),
    );
    final back = (await repo.findById(doc.id))!;
    expect(back.otherDetails.map((o) => (o.label, o.value)), [('Specimen', 'Serum'), ('Blood Group', 'B+')]);
    expect(back.discharge, isNull);
    final row = await db.select(db.documents).getSingle();
    for (final id in ['0900123456', 'SYN-77', 'SYN-88', 'LB-5501', '889900112233', '77703', '445566']) {
      expect(row.extractedText, isNot(contains(id)), reason: id);
      expect(DocumentQuery.searchableTextOf(back), isNot(contains(id.toLowerCase())), reason: id);
    }
    final edited = await repo.updateDocument(
      back,
      const NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Synthetic lab report',
        otherDetails: [OtherDetail(label: 'Specimen', value: 'Plasma')],
      ),
    );
    expect(edited.otherDetails.map((o) => o.value), ['Plasma'], reason: 'the edited list is the truth');
    expect((await repo.watchSummaries().first).single.otherDetails.single.label, 'Specimen');
  });
}
