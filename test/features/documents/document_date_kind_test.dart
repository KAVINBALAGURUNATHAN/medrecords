import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/hybrid_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

// What kind of date a document's date is (schema v18). Synthetic data only.

ExtractedRecord _run(String text) =>
    const RuleBasedMedicalExtractor().extractRecord(text, const DocumentClassifier().classify(text));

/// A synthetic lab report with [dateLine] near the top.
String _lab(String dateLine) => '''
SYNTHETIC DIAGNOSTICS LABORATORY
Patient Name: Test Person
Age/Sex: 34/M
$dateLine
COMPLETE BLOOD COUNT
Test Result Unit Reference Range
Haemoglobin 13.2 g/dL 13.0 - 17.0
Total WBC Count 7200 cells/cumm 4000 - 11000
Platelet Count 2.5 lakhs/cumm 1.5 - 4.5
''';

/// A synthetic prescription with [dateLine] near the top.
String _rx(String dateLine) => '''
SYNTHETIC CLINIC
Dr. Arun Synthetic MBBS MD
Patient Name: Test Person
$dateLine
Rx
1. Tab Synthetamol 500 mg 1-0-1 x 5 days
2. Tab Placebocin 250 mg 0-0-1 x 3 days
''';

/// A synthetic scan report with [dateLine] near the top.
String _scan(String dateLine) => '''
SYNTHETIC IMAGING CENTRE
Patient Name: Test Person
$dateLine
ULTRASOUND ABDOMEN
Findings: Liver is normal in size and echotexture.
Impression: Normal study.
''';

/// A synthetic discharge summary with [dateLine] near the top.
String _discharge(String dateLine) => '''
SYNTHETIC GENERAL HOSPITAL
DISCHARGE SUMMARY
Patient Name: Test Person
Date of admission: 20/08/2026
$dateLine
Diagnosis: Synthetic viral fever
Hospital course: Uneventful.
''';

/// What the AI read, in the shape every AI reader is grounded in.
ExtractedRecord _ai(String text, {required String date, required String evidence, Object? label, bool photo = false}) {
  final json = <String, Object?>{
    'document_type': 'prescription',
    'date': {'value': date, 'evidence': evidence, 'unclear': false},
    'date_label': ?label,
  };
  return (photo ? LlmMedicalExtractor.groundUnverified(json) : LlmMedicalExtractor.ground(json, text)).record;
}

void main() {
  group('label to kind', () {
    test('printed labels map to their kind; anything else is unknown', () {
      const expected = {
        'Collected on': DocumentDateKind.collection,
        'Collection date': DocumentDateKind.collection,
        'Sample collected': DocumentDateKind.collection,
        'Sample date': DocumentDateKind.collection,
        'Specimen collected': DocumentDateKind.collection,
        'Reported on': DocumentDateKind.report,
        'Report date': DocumentDateKind.report,
        'Reported': DocumentDateKind.report,
        'Visit date': DocumentDateKind.consultation,
        'Date of visit': DocumentDateKind.consultation,
        'Date of consultation': DocumentDateKind.consultation,
        'Consultation date': DocumentDateKind.consultation,
        'OPD date': DocumentDateKind.consultation,
        'Prescription date': DocumentDateKind.prescription,
        'Rx date': DocumentDateKind.prescription,
        'Bill date': DocumentDateKind.bill,
        'Invoice date': DocumentDateKind.bill,
        'Receipt date': DocumentDateKind.bill,
        'Appointment date': DocumentDateKind.appointment,
        'Date': DocumentDateKind.issue,
        'DATE:': DocumentDateKind.issue,
      };
      for (final MapEntry(:key, :value) in expected.entries) {
        expect(DocumentDateKind.fromPrintedLabel(key), value, reason: key);
      }
      expect(DocumentDateKind.fromPrintedLabel('Study date'), DocumentDateKind.study);
      expect(DocumentDateKind.fromPrintedLabel('Date of discharge'), DocumentDateKind.discharge);
      for (final notADocumentDate in ['Date of Birth', 'DOB', 'D.O.B', 'Next visit date', 'Follow-up date', 'Review date', 'Next visit']) {
        expect(DocumentDateKind.fromPrintedLabel(notADocumentDate), isNull, reason: notADocumentDate);
      }
      expect(DocumentDateKind.fromPrintedLabel(null), isNull);
    });

    test('stored values round-trip; unknown stored text is unknown', () {
      for (final k in DocumentDateKind.values) {
        expect(DocumentDateKind.fromDb(k.dbValue), k);
      }
      expect(DocumentDateKind.values.map((k) => k.dbValue).toSet(),
          {'collection', 'report', 'consultation', 'prescription', 'bill', 'appointment', 'study', 'discharge', 'issue'});
      expect(DocumentDateKind.fromDb(null), isNull);
      expect(DocumentDateKind.fromDb('something'), isNull);
    });
  });

  group('rule extractor sets the kind from the label it read', () {
    final cases = {
      _lab('Collected on: 01/09/2026'): DocumentDateKind.collection,
      _lab('Sample collected: 01/09/2026'): DocumentDateKind.collection,
      _lab('Collection date: 01/09/2026'): DocumentDateKind.collection,
      _lab('Sample date: 01/09/2026'): DocumentDateKind.collection,
      _lab('Specimen collected: 01/09/2026'): DocumentDateKind.collection,
      _lab('Reported on: 01/09/2026'): DocumentDateKind.report,
      _lab('Report date: 01/09/2026'): DocumentDateKind.report,
      _lab('Date: 01/09/2026'): DocumentDateKind.issue,
      _rx('Visit date: 01/09/2026'): DocumentDateKind.consultation,
      _rx('Date of visit: 01/09/2026'): DocumentDateKind.consultation,
      _rx('Date of consultation: 01/09/2026'): DocumentDateKind.consultation,
      _rx('Consultation date: 01/09/2026'): DocumentDateKind.consultation,
      _rx('OPD date: 01/09/2026'): DocumentDateKind.consultation,
      _rx('Prescription date: 01/09/2026'): DocumentDateKind.prescription,
      _rx('Rx date: 01/09/2026'): DocumentDateKind.prescription,
      _rx('Date: 01/09/2026'): DocumentDateKind.issue,
    };
    for (final MapEntry(key: text, value: kind) in cases.entries) {
      test('${text.split('\n')[3]} -> ${kind.name}', () {
        final r = _run(text);
        expect(r.date.value, DateTime(2026, 9, 1));
        expect(r.dateKind, kind);
      });
    }

    test('bill and invoice labels -> bill', () {
      for (final label in ['Bill date', 'Invoice date', 'Receipt date']) {
        final r = _run('''
SYNTHETIC HOSPITAL
FINAL BILL
Bill No: SYN-1001
$label: 02/09/2026
Patient Name: Test Person
Consultation charges 500.00
Total Amount 500.00
''');
        expect(r.date.value, DateTime(2026, 9, 2), reason: label);
        expect(r.dateKind, DocumentDateKind.bill, reason: label);
      }
    });

    test('a date without a label is unknown, never guessed from the type', () {
      final r = _run(_rx('01/09/2026'));
      expect(r.date.value, DateTime(2026, 9, 1));
      expect(r.date.isUncertain, isTrue);
      expect(r.dateKind, isNull);
      final lab = _run(_lab('01/09/2026'));
      expect(lab.dateKind, isNull, reason: 'a lab report date is not a collection date unless labelled');
    });

    test('no date read: no kind', () {
      final r = _run(_rx('Patient ID: SYN-77'));
      expect(r.date.isMissing, isTrue);
      expect(r.dateKind, isNull);
    });

    test('collection and report printed apart: collection kind, report date kept separately', () {
      final r = _run(_lab('Collected on: 01/09/2026\nReported on: 03/09/2026'));
      expect(r.date.value, DateTime(2026, 9, 1));
      expect(r.dateKind, DocumentDateKind.collection);
      expect(r.reportDate.value, DateTime(2026, 9, 3));
    });

    test('the record checks keep the kind', () {
      final text = _lab('Collected on: 01/09/2026');
      final checked = RecordChecks.apply(_run(text), text);
      expect(checked.dateKind, DocumentDateKind.collection);
    });
  });

  group('hybrid merge', () {
    final text = _rx('Visit date: 01/09/2026');

    test('keeps the rules kind when the merged date is the date the rules read', () {
      final rules = _run(text);
      final llm = ExtractedRecord(
        type: const ExtractedField.found(DocumentType.prescription),
        date: ExtractedField.found(DateTime(2026, 9, 1)),
      );
      final out = HybridMedicalExtractor.merge(text, rules, llm);
      expect(out.record.date.value, DateTime(2026, 9, 1));
      expect(out.record.dateKind, DocumentDateKind.consultation);
    });

    test('a date only the AI read has no kind', () {
      final plain = _rx('Seen on 01/09/2026 and 05/09/2026');
      final rules = _run(plain);
      final llm = ExtractedRecord(
        type: const ExtractedField.found(DocumentType.prescription),
        date: ExtractedField.found(DateTime(2026, 9, 5)),
      );
      final out = HybridMedicalExtractor.merge(plain, rules, llm);
      expect(out.record.dateKind, isNull);
    });
  });

  group('relevantDateFor', () {
    final d = DateTime(2026, 9, 1), r = DateTime(2026, 9, 3);

    RelevantDate of(DocumentType type, DocumentDateKind? kind, {DateTime? date, DateTime? report, bool meds = false}) =>
        relevantDateFor(
          RecordCategory.forType(type, hasMedicines: meds),
          type: type,
          documentDate: date,
          documentDateKind: kind,
          reportDate: report,
        );

    test('a known kind labels the same date', () {
      expect(of(DocumentType.labReport, DocumentDateKind.collection, date: d), RelevantDate(d, DateKind.collectionDate));
      expect(of(DocumentType.labReport, DocumentDateKind.report, date: d), RelevantDate(d, DateKind.reportDate));
      expect(of(DocumentType.labReport, DocumentDateKind.issue, date: d, report: r), RelevantDate(d, DateKind.printedOnDocument),
          reason: 'a plain "Date:" is not called a collection date');
      expect(of(DocumentType.prescription, DocumentDateKind.consultation, date: d), RelevantDate(d, DateKind.consultationDate));
      expect(of(DocumentType.doctorVisit, DocumentDateKind.consultation, date: d), RelevantDate(d, DateKind.consultationDate));
      expect(of(DocumentType.prescription, DocumentDateKind.prescription, date: d), RelevantDate(d, DateKind.prescriptionDate));
      expect(of(DocumentType.invoice, DocumentDateKind.bill, date: d), RelevantDate(d, DateKind.billDate));
      expect(of(DocumentType.invoice, DocumentDateKind.issue, date: d), RelevantDate(d, DateKind.printedOnDocument));
      expect(of(DocumentType.prescription, DocumentDateKind.issue, date: d), RelevantDate(d, DateKind.printedOnDocument));
    });

    test('null kind: exactly the legacy rule', () {
      expect(of(DocumentType.labReport, null, date: d, report: r), RelevantDate(d, DateKind.collectionDate));
      expect(of(DocumentType.labReport, null, date: d), RelevantDate(d, DateKind.printedOnDocument));
      expect(of(DocumentType.labReport, null, report: r), RelevantDate(r, DateKind.reportDate));
      expect(of(DocumentType.invoice, null, date: d), RelevantDate(d, DateKind.billDate));
      expect(of(DocumentType.prescription, null, date: d), RelevantDate(d, DateKind.printedOnDocument));
      expect(of(DocumentType.scan, null, date: d, report: r), RelevantDate(d, DateKind.printedOnDocument));
    });

    test('a lab report without its own date still files under the report date', () {
      expect(of(DocumentType.labReport, DocumentDateKind.collection, report: r), RelevantDate(r, DateKind.reportDate));
    });

    test('prescriptions and doctor visits without a date are date unknown, never another date', () {
      for (final type in [DocumentType.prescription, DocumentType.doctorVisit]) {
        final rd = relevantDateFor(
          RecordCategory.forType(type, hasMedicines: true),
          type: type,
          reportDate: r,
          followUpDate: DateTime(2026, 10, 1),
        );
        expect(rd.date, isNull, reason: type.name);
      }
    });

    test('an appointment slip still files under its stated appointment day', () {
      final rd = relevantDateFor(
        RecordCategory.otherDocuments,
        type: DocumentType.appointment,
        documentDate: d,
        documentDateKind: DocumentDateKind.issue,
        followUpDate: DateTime(2026, 11, 2),
      );
      expect(rd, RelevantDate(DateTime(2026, 11, 2), DateKind.appointmentDate));
    });
  });

  group('saved with the record', () {
    late Directory tmp;
    late AppDatabase db;
    late DriftDocumentRepository repo;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('medrecords_date_kind');
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    var n = 0;
    Future<MedicalDocument> add(DocumentType type, DateTime? date, DocumentDateKind? kind) async {
      final f = File('${tmp.path}/doc${n++}.pdf')..writeAsBytesSync(Uint8List.fromList('%PDF-1.4 synthetic'.codeUnits));
      return repo.importDocument(
        sourcePath: f.path,
        metadata: NewDocumentMetadata(type: type, title: 'Synthetic $n', documentDate: date, documentDateKind: kind),
      );
    }

    test('save, read back, update and clear', () async {
      final doc = await add(DocumentType.prescription, DateTime(2026, 9, 1), DocumentDateKind.consultation);
      expect(doc.documentDateKind, DocumentDateKind.consultation);
      expect((await db.select(db.documents).getSingle()).documentDateKind, 'consultation');

      final updated = await repo.updateDocument(
        doc,
        NewDocumentMetadata(type: doc.type, title: doc.title, documentDate: DateTime(2026, 9, 2)),
      );
      expect(updated.documentDateKind, isNull);
    });

    test('no kind is stored without a date', () async {
      final doc = await add(DocumentType.labReport, null, DocumentDateKind.collection);
      expect(doc.documentDateKind, isNull);
      expect((await db.select(db.documents).getSingle()).documentDateKind, isNull);
    });

    test('Records browse labels each record by its kind; legacy rows keep the old label', () async {
      await add(DocumentType.prescription, DateTime(2026, 9, 1), DocumentDateKind.consultation);
      await add(DocumentType.labReport, DateTime(2026, 9, 2), DocumentDateKind.collection);
      await add(DocumentType.labReport, DateTime(2026, 9, 3), null);
      final entries = await DriftRecordsBrowser(db).entries(PersonFilter.unassigned);
      final kinds = {for (final e in entries) e.relevantDate.date!.day: e.relevantDate.kind};
      expect(kinds, {1: DateKind.consultationDate, 2: DateKind.collectionDate, 3: DateKind.printedOnDocument});
    });
  });

  group('study, discharge, capitals and labels mid-line', () {
    test('scan labels -> study', () {
      for (final label in ['Study date', 'Date of study', 'Exam date', 'Scan date', 'STUDY DATE']) {
        final r = _run(_scan('$label: 01/09/2026'));
        expect(r.type.value, DocumentType.scan, reason: label);
        expect(r.date.value, DateTime(2026, 9, 1), reason: label);
        expect(r.dateKind, DocumentDateKind.study, reason: label);
      }
    });

    test('discharge labels -> discharge; the admission date is not the document date', () {
      for (final label in ['Date of discharge', 'Discharge date', 'Discharged on']) {
        final r = _run(_discharge('$label: 01/09/2026'));
        expect(r.type.value, DocumentType.dischargeSummary, reason: label);
        expect(r.date.value, DateTime(2026, 9, 1), reason: label);
        expect(r.dateKind, DocumentDateKind.discharge, reason: label);
      }
    });

    test('any case, spacing and punctuation', () {
      final cases = {
        _rx('VISIT DATE: 01/09/2026'): DocumentDateKind.consultation,
        _rx('Visit Date : 01/09/2026'): DocumentDateKind.consultation,
        _rx('Date of Consultation- 01/09/2026'): DocumentDateKind.consultation,
        _lab('Sample Collected On: 01/09/2026'): DocumentDateKind.collection,
        _lab('SAMPLE COLLECTED ON 01/09/2026'): DocumentDateKind.collection,
      };
      for (final MapEntry(key: text, value: kind) in cases.entries) {
        final r = _run(text);
        expect(r.date.value, DateTime(2026, 9, 1), reason: text);
        expect(r.dateKind, kind, reason: text);
      }
    });

    test('a date label after other fields on the same line', () {
      for (final line in [
        'UHID: 123 Visit Date: 01/09/2026',
        'UHID: 123   VISIT DATE: 01/09/2026',
        'SYNTHETIC OPD Visit Date: 01/09/2026',
        'Patient ID: SYN-9 Date of Consultation: 01/09/2026',
      ]) {
        final r = _run(_rx(line));
        expect(r.date.value, DateTime(2026, 9, 1), reason: line);
        expect(r.dateKind, DocumentDateKind.consultation, reason: line);
      }
      final lab = _run(_lab('Sample ID: SYN-4 Sample Collected On: 01/09/2026'));
      expect(lab.date.value, DateTime(2026, 9, 1));
      expect(lab.dateKind, DocumentDateKind.collection);
    });

    test('the specific label wins over a plain "Date"', () {
      final r = _run(_rx('Date: 03/09/2026\nVisit date: 01/09/2026'));
      expect(r.date.value, DateTime(2026, 9, 1));
      expect(r.dateKind, DocumentDateKind.consultation);
    });

    test('a birth date is never the document date or its kind', () {
      for (final line in ['DOB: 12/03/1980', 'Date of Birth: 12/03/1980', 'DATE OF BIRTH: 12/03/1980', 'UHID: 1 D.O.B: 12/03/1980']) {
        final r = _run(_rx('$line\nVisit date: 01/09/2026'));
        expect(r.date.value, DateTime(2026, 9, 1), reason: line);
        expect(r.dateKind, DocumentDateKind.consultation, reason: line);
        final only = _run(_rx(line));
        expect(only.date.value, isNull, reason: '$line alone');
        expect(only.dateKind, isNull, reason: '$line alone');
      }
    });

    test('a next visit / follow-up date never becomes a consultation date', () {
      for (final line in [
        'Next visit date: 15/12/2026',
        'NEXT VISIT DATE: 15/12/2026',
        'UHID: 123 Next Visit Date: 15/12/2026',
        'Follow-up date: 15/12/2026',
        'UHID: 123 Follow-up Date: 15/12/2026',
      ]) {
        final r = _run(_rx('Date: 01/09/2026\n$line'));
        expect(r.date.value, DateTime(2026, 9, 1), reason: line);
        expect(r.dateKind, DocumentDateKind.issue, reason: line);
        expect(r.followUpDate.value, DateTime(2026, 12, 15), reason: line);
      }
    });
  });

  group('AI date_label', () {
    final text = _lab('Sample Collected On: 27/11/2025\nReported on: 28/11/2025');

    test('a label written next to the date gives its kind (same table as the rules)', () {
      final r = _ai(text, date: '2025-11-27', evidence: '27/11/2025', label: 'Sample Collected On');
      expect(r.date.value, DateTime(2025, 11, 27));
      expect(r.dateKind, DocumentDateKind.collection);
      final f = _ai(text, date: '2025-11-27', evidence: 'Sample Collected On: 27/11/2025', label: {'value': 'Collected on'});
      expect(f.dateKind, DocumentDateKind.collection, reason: 'F-shaped label, evidence with the label in it');
    });

    test('a label not written in the document, or not next to that date, is no kind', () {
      expect(_ai(text, date: '2025-11-27', evidence: '27/11/2025', label: 'Visit date').dateKind, isNull);
      expect(_ai(text, date: '2025-11-27', evidence: '27/11/2025', label: 'Reported on').dateKind, isNull,
          reason: '"Reported on" is written, but beside another date');
      expect(_ai(text, date: '2025-11-27', evidence: '27/11/2025', label: 'Patient Name').dateKind, isNull,
          reason: 'not a date label');
      expect(_ai(text, date: '2025-11-27', evidence: '27/11/2025').dateKind, isNull, reason: 'no label');
    });

    test('a label on the line above the date counts', () {
      final above = _rx('Visit date\n01/09/2026');
      expect(_ai(above, date: '2026-09-01', evidence: '01/09/2026', label: 'Visit date').dateKind,
          DocumentDateKind.consultation);
    });

    test('next visit and birth-date labels are never the document date kind', () {
      final t = _rx('Next visit date: 15/12/2026');
      expect(_ai(t, date: '2026-12-15', evidence: '15/12/2026', label: 'Visit date').dateKind, isNull);
      final dob = _rx('Date of Birth: 12/03/1980');
      expect(_ai(dob, date: '1980-03-12', evidence: '12/03/1980', label: 'Date').dateKind, isNull);
    });

    test('a photo has nothing to check the label against: no kind', () {
      expect(_ai('', date: '2025-11-27', evidence: '27/11/2025', label: 'Collected on', photo: true).dateKind, isNull);
    });

    test('hybrid: the rules kind wins on the same day', () {
      final rulesText = _rx('Visit date: 01/09/2026');
      final rules = _run(rulesText);
      final ai = _ai(rulesText, date: '2026-09-01', evidence: '01/09/2026', label: 'Rx date');
      expect(ai.dateKind, isNull, reason: '"Rx date" is not written');
      final aiVisit = _ai(rulesText, date: '2026-09-01', evidence: '01/09/2026', label: 'Visit date');
      expect(aiVisit.dateKind, DocumentDateKind.consultation);
      expect(HybridMedicalExtractor.merge(rulesText, rules, aiVisit).record.dateKind, DocumentDateKind.consultation);
    });

    test('hybrid: an ungrounded AI label gives no kind', () {
      final unlabelled = _rx('Seen on 01/09/2026 and 05/09/2026');
      final ai = _ai(unlabelled, date: '2026-09-05', evidence: '05/09/2026', label: 'Visit date');
      expect(ai.dateKind, isNull);
      expect(HybridMedicalExtractor.merge(unlabelled, _run(unlabelled), ai).record.dateKind, isNull);
    });

    test('hybrid: a grounded AI kind is used for a date only the AI read', () {
      final t = _rx('Seen 01/09/2026 / Rx date: 05/09/2026');
      final ai = _ai(t, date: '2026-09-05', evidence: '05/09/2026', label: 'Rx date');
      expect(ai.dateKind, DocumentDateKind.prescription);
      final noRulesDate = ExtractedRecord(type: const ExtractedField.found(DocumentType.prescription));
      final out = HybridMedicalExtractor.merge(t, noRulesDate, ai).record;
      expect(out.date.value, DateTime(2026, 9, 5));
      expect(out.dateKind, DocumentDateKind.prescription);
    });
  });

  group('relevantDateFor: study and discharge', () {
    final d = DateTime(2026, 9, 1);
    test('scan with a study kind -> Study date; discharge summary with a discharge kind -> Discharge date', () {
      expect(
        relevantDateFor(RecordCategory.labReports,
            type: DocumentType.scan, documentDate: d, documentDateKind: DocumentDateKind.study),
        RelevantDate(d, DateKind.studyDate),
      );
      expect(
        relevantDateFor(RecordCategory.otherDocuments,
            type: DocumentType.dischargeSummary, documentDate: d, documentDateKind: DocumentDateKind.discharge),
        RelevantDate(d, DateKind.dischargeDate),
      );
      expect(
        relevantDateFor(RecordCategory.otherDocuments, type: DocumentType.dischargeSummary, documentDate: d),
        RelevantDate(d, DateKind.printedOnDocument),
        reason: 'never inferred from the type',
      );
    });
  });
}
