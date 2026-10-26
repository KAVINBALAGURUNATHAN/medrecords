import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/records/domain/hospital_name.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

/// Synthetic names only.
void main() {
  group('hospitalMatchKey', () {
    test('company forms, plurals, case and punctuation fold to one key', () {
      for (final name in [
        'Apollo Hospitals Pvt Ltd',
        'APOLLO HOSPITAL',
        'Apollo Hospitals Pvt. Ltd.',
        'Apollo Hospital Private Limited',
        'apollo   hospital, ltd',
        'The Apollo Hospital',
        'Apollo Hosp.',
        'AP0LLO H0SPITAL', // OCR: zero for O
        'Apo||o Hospital', // OCR: bars for l
      ]) {
        expect(hospitalMatchKey(name), 'apollo hospital', reason: name);
      }
    });

    test('different hospitals and blank names', () {
      expect(hospitalMatchKey('City Clinic'), isNot(hospitalMatchKey('City Hospital')));
      expect(hospitalMatchKey('Sunrise Diagnostics Centre'), 'sunrise diagnostic center');
      expect(hospitalMatchKey('Ward 10 Clinic'), 'ward 10 clinic', reason: 'plain numbers are kept');
      expect(hospitalMatchKey('   '), '');
      expect(hospitalMatchKey('Ltd'), 'ltd', reason: 'never an empty key for a non-blank name');
    });

    test('similar names within a small edit distance', () {
      expect(keysSimilar('apollo hospital', 'apolo hospital'), isTrue);
      expect(keysSimilar('apollo hospital', 'appolo hospital'), isTrue);
      expect(keysSimilar('apollo hospital', 'appolo hospitl'), isFalse, reason: '3 edits is too far');
      expect(keysSimilar('apollo hospital', 'city hospital'), isFalse);
      expect(keysSimilar('abc', 'abd'), isFalse, reason: 'short names must match exactly');
      expect(editDistance('kitten', 'sitting'), 3);
    });
  });

  group('categories', () {
    test('every document type maps to one category', () {
      RecordCategory c(DocumentType t, {bool meds = false}) => RecordCategory.forType(t, hasMedicines: meds);
      expect(c(DocumentType.labReport), RecordCategory.labReports);
      expect(c(DocumentType.scan), RecordCategory.imaging);
      expect(c(DocumentType.prescription), RecordCategory.prescriptions);
      expect(c(DocumentType.doctorVisit, meds: true), RecordCategory.prescriptions,
          reason: 'a doctor visit that lists medicines is a prescription in practice');
      expect(c(DocumentType.doctorVisit), RecordCategory.consultations);
      expect(c(DocumentType.dischargeSummary), RecordCategory.dischargeSummaries);
      expect(c(DocumentType.vaccination), RecordCategory.vaccinations);
      expect(c(DocumentType.invoice), RecordCategory.billsReceipts);
      // Scheduled visits are not records: there is no Appointments category;
      // appointment slips, referrals and unknown types are Other documents.
      for (final t in [DocumentType.appointment, DocumentType.referral, DocumentType.other]) {
        expect(c(t), RecordCategory.otherDocuments, reason: t.name);
        expect(c(t, meds: true), RecordCategory.otherDocuments, reason: t.name);
      }
      expect(RecordCategory.values.map((c) => c.name), [
        'labReports',
        'imaging',
        'prescriptions',
        'consultations',
        'dischargeSummaries',
        'vaccinations',
        'billsReceipts',
        'otherDocuments',
      ]);
      // Every category is reachable from some document type.
      expect(
        {for (final t in DocumentType.values) for (final m in [true, false]) c(t, meds: m)},
        RecordCategory.values.toSet(),
      );
      // An unknown stored type loads as Other, so it is in Other documents.
      expect(c(DocumentType.fromName('medicalCertificate')), RecordCategory.otherDocuments);
    });

    MedicalDocument doc(DocumentType type, {DateTime? date, DateTime? report, DateTime? followUp, bool meds = false}) =>
        MedicalDocument(
          id: 1,
          type: type,
          title: 'Synthetic',
          fileRef: 'x',
          fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 1, 9, 30), // upload date: never used
          documentDate: date,
          reportDate: report,
          followUpDate: followUp,
          medicines: meds ? const [Medicine(name: 'Synthetic Tab 5mg')] : const [],
        );

    test('relevant date and its kind per category; never the upload date', () {
      // Lab: collection date (stored apart from a different report date),
      // else the report date, else the date on the document.
      expect(relevantDateOfDocument(doc(DocumentType.labReport, date: DateTime(2026, 9, 1), report: DateTime(2026, 9, 3))),
          RelevantDate(DateTime(2026, 9, 1), DateKind.collectionDate));
      expect(relevantDateOfDocument(doc(DocumentType.labReport, date: DateTime(2026, 9, 3, 10), report: DateTime(2026, 9, 3))),
          RelevantDate(DateTime(2026, 9, 3), DateKind.reportDate));
      expect(relevantDateOfDocument(doc(DocumentType.labReport, report: DateTime(2026, 9, 3))),
          RelevantDate(DateTime(2026, 9, 3), DateKind.reportDate));
      // A scan's own date is not called a collection date.
      expect(relevantDateOfDocument(doc(DocumentType.scan, date: DateTime(2026, 9, 1), report: DateTime(2026, 9, 3))),
          RelevantDate(DateTime(2026, 9, 1), DateKind.printedOnDocument));
      // Appointment slip: the appointment date it states, else the printed date.
      expect(relevantDateOfDocument(doc(DocumentType.appointment, date: DateTime(2026, 9, 1), followUp: DateTime(2026, 11, 2))),
          RelevantDate(DateTime(2026, 11, 2), DateKind.appointmentDate));
      expect(relevantDateOfDocument(doc(DocumentType.appointment, date: DateTime(2026, 9, 1))),
          RelevantDate(DateTime(2026, 9, 1), DateKind.printedOnDocument));
      // A follow-up date on a prescription is the next visit, not this one.
      expect(relevantDateOfDocument(doc(DocumentType.prescription, date: DateTime(2026, 9, 1), followUp: DateTime(2026, 10, 1))),
          RelevantDate(DateTime(2026, 9, 1), DateKind.printedOnDocument));
      expect(relevantDateOfDocument(doc(DocumentType.labReport, date: DateTime(2026, 9, 1))),
          RelevantDate(DateTime(2026, 9, 1), DateKind.printedOnDocument));
      expect(relevantDateOfDocument(doc(DocumentType.invoice, date: DateTime(2026, 9, 2))),
          RelevantDate(DateTime(2026, 9, 2), DateKind.billDate));
      expect(relevantDateOfDocument(doc(DocumentType.doctorVisit, date: DateTime(2026, 9, 4), meds: true)),
          RelevantDate(DateTime(2026, 9, 4), DateKind.printedOnDocument));
      expect(RecordCategory.of(doc(DocumentType.doctorVisit, meds: true)), RecordCategory.prescriptions);
      for (final t in DocumentType.values) {
        final r = relevantDateOfDocument(doc(t));
        expect(r.isUnknown, isTrue, reason: '${t.name}: no printed date -> date unknown, not the upload date');
      }
    });
  });
}
