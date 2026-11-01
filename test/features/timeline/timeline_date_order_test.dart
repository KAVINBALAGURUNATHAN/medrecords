import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

import '../../helpers/identity.dart';

/// Timeline order and month headings by medical event date, end to end:
/// extracted dates, save / reopen, the Records SQL, month boundaries.
/// Synthetic data only.
ExtractedRecord _run(String text) =>
    const RuleBasedMedicalExtractor().extractRecord(text, const DocumentClassifier().classify(text));

/// Month headings ("November 2025") and titles, in timeline order.
List<String> _layout(List<MedicalDocument> docs) => [
      for (final e in timelineEntries(docs))
        switch (e) {
          final DateTime m => '# ${formatMonthYear(m, locale: 'en')}',
          UndatedSection() => '# Date not known',
          final MedicalDocument d => d.title,
          _ => '?',
        },
    ];

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;
  late DriftRecordsBrowser browser;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_tl');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    browser = DriftRecordsBrowser(db);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  var n = 0;
  Future<MedicalDocument> save(NewDocumentMetadata m) async {
    final f = File('${tmp.path}/src${n++}.pdf');
    await f.writeAsBytes(Uint8List.fromList('%PDF-1.4 synthetic $n'.codeUnits));
    return repo.importDocument(sourcePath: f.path, metadata: m);
  }

  NewDocumentMetadata lab(String title, DateTime? collected, {DateTime? reported}) => NewDocumentMetadata(
        type: DocumentType.labReport,
        title: title,
        documentDate: collected,
        documentDateKind: collected == null ? null : DocumentDateKind.collection,
        reportDate: reported,
        identity: chosenBy(null),
      );

  NewDocumentMetadata discharge(String title, {DateTime? doa, DateTime? dod, DateTime? printed}) => NewDocumentMetadata(
        type: DocumentType.dischargeSummary,
        title: title,
        documentDate: printed,
        identity: chosenBy(null),
        discharge: DischargeSummaryDetails(
          admissionDate: doa,
          dischargeDate: dod,
          items: [DischargeItem(kind: DischargeItemKind.procedure, text: 'CAG', date: DateTime(2024, 6, 19))],
        ),
      );

  group('extracted dates', () {
    test('lab: collection date is the document date, report date apart', () {
      final r = _run('SYNTHETIC TEST DATA\nTestville Diagnostics\nLABORATORY REPORT\nPatient Name: Synthetic\n'
          'Sample collected on: 27.11.2025\nReported on: 28.11.2025\nHaemoglobin 13.2 g/dL 12.0 - 15.0\n');
      expect(r.date.value, DateTime(2025, 11, 27));
      expect(r.dateKind, DocumentDateKind.collection);
      expect(r.reportDate.value, DateTime(2025, 11, 28));
    });

    test('discharge: DOA / CAG / DOD on different days are never confused', () {
      final r = _run('SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\nNAME: Synthetic Person\n'
          'DOA:18.06.2024 CAG:19.06.2024 DOD:20.06.2024\nDiagnosis: Synthetic condition\n');
      expect(r.type.value, DocumentType.dischargeSummary);
      expect(r.discharge.admissionDate.value, DateTime(2024, 6, 18));
      expect(r.discharge.dischargeDate.value, DateTime(2024, 6, 20));
      expect(r.date.value, DateTime(2024, 6, 20));
      expect(r.dateKind, DocumentDateKind.discharge);
    });

    test('formats: DD.MM.YYYY, DD/MM/YYYY, DD-MM-YYYY, month names, two-digit years', () {
      DateTime? p(String s) => RuleBasedMedicalExtractor.parseFirstDate(s)?.$1;
      for (final s in ['20.06.2024', '20/06/2024', '20-06-2024', '20 Jun 2024', '20-June-2024', 'June 20, 2024', '20-Jun-24', '20/06/24']) {
        expect(p(s), DateTime(2024, 6, 20), reason: s);
      }
      expect(p('27.11.2025'), DateTime(2025, 11, 27));
      // Day <= 12 both ways: read day first, flagged as ambiguous.
      expect(RuleBasedMedicalExtractor.parseFirstDate('03/04/2026'), (DateTime(2026, 4, 3), true));
      expect(RuleBasedMedicalExtractor.parseFirstDate('05/05/2026'), (DateTime(2026, 5, 5), false));
    });

    test('impossible dates are never read as real dates', () {
      for (final s in ['31/02/2024', '00.13.2024', '32.01.2024', '00/00/2024', '15.06.2205', '30 Feb 2024']) {
        expect(RuleBasedMedicalExtractor.parseFirstDate(s), isNull, reason: s);
      }
    });

    test('an implausibly early year (1905) or a future date is UNCERTAIN, not a certain date', () {
      final old = _run('SYNTHETIC TEST DATA\nTestville Diagnostics\nLABORATORY REPORT\nCollected on: 20.06.1905\nHaemoglobin 13.2 g/dL\n');
      expect(old.date.isUncertain, isTrue);
      final future = _run('SYNTHETIC TEST DATA\nTestville Diagnostics\nLABORATORY REPORT\nCollected on: 20.06.2099\nHaemoglobin 13.2 g/dL\n');
      expect(future.date.isUncertain, isTrue);
      final impossible = _run('SYNTHETIC TEST DATA\nTestville Diagnostics\nLABORATORY REPORT\nCollected on: 31/02/2024\nHaemoglobin 13.2 g/dL\n');
      expect(impossible.date.value, isNot(DateTime(2024, 3, 2)), reason: 'no rollover to 2 March');
    });
  });

  group('timeline order and headings', () {
    test('lab of 27 Nov 2025 uploaded 15 Oct 2026, then discharge of 20 Jun 2024 (DOD), then undated', () {
      final docs = [
        MedicalDocument(
          id: 1, type: DocumentType.dischargeSummary, title: 'Discharge', fileRef: 'a', fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 20),
          documentDate: DateTime(2024, 6, 18), // a printed "Date:" (admission day)
          discharge: DischargeSummaryDetails(admissionDate: DateTime(2024, 6, 18), dischargeDate: DateTime(2024, 6, 20)),
        ),
        MedicalDocument(
          id: 2, type: DocumentType.labReport, title: 'Lab', fileRef: 'b', fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 15), documentDate: DateTime(2025, 11, 27),
          documentDateKind: DocumentDateKind.collection, reportDate: DateTime(2025, 11, 28),
        ),
        MedicalDocument(
          id: 3, type: DocumentType.labReport, title: 'Undated', fileRef: 'c', fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 25),
        ),
      ];
      expect(_layout(docs), ['# November 2025', 'Lab', '# June 2024', 'Discharge', '# Date not known', 'Undated']);
      expect(relevantDateOfDocument(docs[0]), RelevantDate(DateTime(2024, 6, 20), DateKind.dischargeDate));
      expect(relevantDateOfDocument(docs[1]), RelevantDate(DateTime(2025, 11, 27), DateKind.collectionDate));
    });

    test('lab without a collection date is filed by its report date', () {
      expect(
        relevantDateFor(RecordCategory.labReports, type: DocumentType.labReport, reportDate: DateTime(2025, 11, 28)),
        RelevantDate(DateTime(2025, 11, 28), DateKind.reportDate),
      );
    });

    test('discharge without DOD or printed date is filed by its admission date, never left undated', () {
      expect(
        relevantDateFor(RecordCategory.otherDocuments, type: DocumentType.dischargeSummary, admissionDate: DateTime(2024, 6, 18)),
        RelevantDate(DateTime(2024, 6, 18), DateKind.admissionDate),
      );
      // DOD wins over both; a printed date over the admission date.
      expect(
        relevantDateFor(RecordCategory.otherDocuments,
            type: DocumentType.dischargeSummary,
            documentDate: DateTime(2024, 6, 19),
            admissionDate: DateTime(2024, 6, 18)).date,
        DateTime(2024, 6, 19),
      );
    });

    test('month boundaries: 1st of a month and the last day of the previous month', () {
      MedicalDocument d(int id, DateTime date) => MedicalDocument(
            id: id, type: DocumentType.labReport, title: 'D$id', fileRef: '$id', fileKind: DocumentFileKind.pdf,
            createdAt: DateTime(2026, 10, 1), documentDate: date);
      final docs = [
        d(1, DateTime(2024, 5, 31)),
        d(2, DateTime(2024, 6, 1)),
        // A UTC value is filed by its calendar fields, not shifted to local.
        d(3, DateTime.utc(2024, 7, 1)),
        d(4, DateTime(2023, 12, 31)),
        d(5, DateTime(2024, 1, 1)),
      ];
      expect(_layout(docs), [
        '# July 2024', 'D3', '# June 2024', 'D2', '# May 2024', 'D1', '# January 2024', 'D5', '# December 2023', 'D4',
      ]);
    });
  });

  group('saved and reopened', () {
    test('dates round-trip as the same local calendar day, also from a UTC value', () async {
      final a = await save(lab('Local', DateTime(2024, 6, 1)));
      final b = await save(lab('Utc', DateTime.utc(2024, 6, 1)));
      final c = await save(lab('Late', DateTime(2025, 11, 27, 23, 59)));
      for (final (doc, day) in [(a, DateTime(2024, 6, 1)), (b, DateTime(2024, 6, 1)), (c, DateTime(2025, 11, 27))]) {
        final back = (await repo.findById(doc.id))!;
        expect(back.documentDate, day);
        expect(back.documentDate!.isUtc, isFalse);
      }
    });

    test('order after save / reopen equals the Records SQL order', () async {
      await save(discharge('Discharge', doa: DateTime(2024, 6, 18), dod: DateTime(2024, 6, 20), printed: DateTime(2024, 6, 18)));
      await save(lab('Lab Nov 2025', DateTime(2025, 11, 27), reported: DateTime(2025, 11, 28)));
      await save(lab('Lab Jun 1', DateTime(2024, 6, 1)));
      await save(lab('Lab May 31', DateTime(2024, 5, 31)));
      await save(discharge('Admission only', doa: DateTime(2023, 3, 2)));
      await save(lab('No date', null));
      final docs = await repo.watchSummaries().first;
      expect(_layout(docs), [
        '# November 2025', 'Lab Nov 2025',
        '# June 2024', 'Discharge', 'Lab Jun 1',
        '# May 2024', 'Lab May 31',
        '# March 2023', 'Admission only',
        '# Date not known', 'No date',
      ]);
      final entries = await browser.entries(PersonFilter.unassigned);
      expect([for (final e in entries) e.title],
          ['Lab Nov 2025', 'Discharge', 'Lab Jun 1', 'Lab May 31', 'Admission only', 'No date']);
      expect([for (final e in entries) e.relevantDate.date],
          [DateTime(2025, 11, 27), DateTime(2024, 6, 20), DateTime(2024, 6, 1), DateTime(2024, 5, 31), DateTime(2023, 3, 2), null]);
      // A month filter on the event date keeps the 1st and drops the 31st.
      final june = await browser.entries(PersonFilter.unassigned, from: DateTime(2024, 6), toExclusive: DateTime(2024, 7));
      expect([for (final e in june) e.title], ['Discharge', 'Lab Jun 1']);
      final undated = await browser.entries(PersonFilter.unassigned, undatedOnly: true);
      expect([for (final e in undated) e.title], ['No date']);
    });
      test('same-day records: newest saved first; upload dates never change the order', () async {
      // Saved (uploaded) oldest-event-last: the upload order is the reverse
      // of the event order, so a sort by upload date would show C, B, A.
      await save(lab('A Jun 20', DateTime(2024, 6, 20)));
      await save(lab('B Jun 20 later', DateTime(2024, 6, 20)));
      await save(lab('C Mar 2023', DateTime(2023, 3, 1)));
      expect(_layout(await repo.watchSummaries().first),
          ['# June 2024', 'B Jun 20 later', 'A Jun 20', '# March 2023', 'C Mar 2023']);
    });

    test('the order updates at once after a record is added, edited or deleted', () async {
      final updates = <List<String>>[];
      final sub = repo.watchSummaries().listen((docs) => updates.add(_layout(docs)));
      addTearDown(sub.cancel);
      Future<void> settle() => pumpEventQueue();

      final old = await save(lab('Old', DateTime(2024, 1, 5)));
      await save(lab('New', DateTime(2025, 2, 1)));
      await settle();
      expect(updates.last, ['# February 2025', 'New', '# January 2024', 'Old']);

      // Editing the date moves the record; the other record's date is untouched.
      await repo.updateDocument(old, lab('Old', DateTime(2025, 3, 9)));
      await settle();
      expect(updates.last, ['# March 2025', 'Old', '# February 2025', 'New']);

      // Removing the date sends it to the undated section at the end.
      await repo.updateDocument((await repo.findById(old.id))!, lab('Old', null));
      await settle();
      expect(updates.last, ['# February 2025', 'New', '# Date not known', 'Old']);

      await repo.delete((await repo.findById(old.id))!);
      await settle();
      expect(updates.last, ['# February 2025', 'New']);
    });
});
}
