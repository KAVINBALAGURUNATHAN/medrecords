import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/emergency/domain/emergency_card.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf.dart';
import 'package:medrecords/features/trends/domain/lab_trends.dart';

/// Two patients with the same hospital and date, plus an unassigned
/// record: what one patient sees never includes the other's. Synthetic only.
void main() {
  final day = DateTime(2026, 9, 10);
  final asha = Person(id: 1, name: 'Synthetic Asha', createdAt: DateTime(2026, 1, 1));
  final ravi = Person(id: 2, name: 'Synthetic Ravi', createdAt: DateTime(2026, 1, 1));

  MedicalDocument doc(int id, int? personId, String marker, {DateTime? date}) => MedicalDocument(
        id: id,
        type: id.isEven ? DocumentType.prescription : DocumentType.labReport,
        title: 'Record $marker',
        fileRef: 'f$id',
        fileKind: DocumentFileKind.pdf,
        createdAt: day,
        documentDate: date ?? day,
        hospital: 'Apollo Hospital',
        diagnosis: 'Diagnosis $marker',
        patientAge: 'Age $marker',
        personId: personId,
        labResults: id.isEven ? const [] : [LabResult(testName: 'HbA1c', value: '$id.1', unit: '%')],
        medicines: id.isEven ? [Medicine(name: 'Medicine $marker')] : const [],
      );

  final docs = [
    doc(1, 1, 'A1'), doc(2, 1, 'A2'), // Asha
    doc(3, 2, 'R3'), doc(4, 2, 'R4'), // Ravi
    doc(5, null, 'U5'), doc(6, null, 'U6'), // unassigned
  ];

  Set<String> titlesOf(DoctorSummary s) => {for (final d in s.documents) d.title};

  test('doctor summary (and the PDF made from it) has only the chosen person\'s records', () async {
    final s = DoctorSummary.build(documents: docs, subject: PersonFilter.person(1), person: asha, now: day);
    expect(titlesOf(s), {'Record A1', 'Record A2'});
    expect(s.diagnoses.map((d) => d.text).toSet(), {'Diagnosis A1', 'Diagnosis A2'});
    expect(s.medicines.map((m) => m.name), ['Medicine A2']);
    expect(s.labTests.single.latest.value, '1.1');
    expect(s.age?.text, 'Age A2');

    final unassigned = DoctorSummary.build(documents: docs, subject: PersonFilter.unassigned, now: day);
    expect(titlesOf(unassigned), {'Record U5', 'Record U6'});

    // The PDF is rendered from the summary object only.
    final bytes = await buildDoctorSummaryPdf(s);
    expect(bytes, isNotEmpty);
  });

  test('emergency card uses only that person\'s records and medicines', () {
    final plans = [
      MedicationPlan(id: 1, medicineName: 'Plan Asha', personId: 1, startDate: day, createdAt: day),
      MedicationPlan(id: 2, medicineName: 'Plan Ravi', personId: 2, startDate: day, createdAt: day),
      MedicationPlan(id: 3, medicineName: 'Plan nobody', startDate: day, createdAt: day),
    ];
    final card = EmergencyCard.build(person: ravi, documents: docs, plans: plans, now: day);
    expect(card.currentMedicines.map((m) => m.name), ['Plan Ravi']);
    expect(card.recentlyPrescribed.map((m) => m.name), ['Medicine R4']);
    expect(card.age?.text, 'Age R4');
  });

  test('trends for one person use only that person\'s lab values', () {
    // Each person has one HbA1c report: no trend (it needs two) — another
    // person's report is never used to make one.
    // Reports on different days, so a trend would form if people were mixed.
    final dated = [
      doc(1, 1, 'A1', date: DateTime(2026, 7, 1)), doc(2, 1, 'A2'),
      doc(3, 2, 'R3', date: DateTime(2026, 8, 1)), doc(4, 2, 'R4'),
      doc(5, null, 'U5', date: DateTime(2026, 9, 1)), doc(6, null, 'U6'),
    ];
    for (final f in [const PersonFilter.person(1), const PersonFilter.person(2), PersonFilter.unassigned]) {
      expect(buildLabTrends(dated.where(f.matches).toList()), isEmpty);
    }
    final all = buildLabTrends(dated.where(PersonFilter.all.matches).toList());
    expect(all.single.points, hasLength(3), reason: 'Everyone shows all, including unassigned');
  });

  test('unassigned records appear only under Unassigned and Everyone', () {
    for (final f in [const PersonFilter.person(1), const PersonFilter.person(2)]) {
      expect(docs.where(f.matches).any((d) => d.personId == null), isFalse);
    }
    expect(docs.where(PersonFilter.unassigned.matches).map((d) => d.id), [5, 6]);
    expect(docs.where(PersonFilter.all.matches), hasLength(6));
  });
}
