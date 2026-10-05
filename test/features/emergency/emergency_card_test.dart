import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/emergency/data/emergency_actions.dart';
import 'package:medrecords/features/emergency/domain/emergency_card.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/emergency/domain/emergency_text.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/people/domain/person.dart';

/// Synthetic names and values only.
final now = DateTime(2026, 10, 5);
final self = Person(id: 1, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 1));
final parent = Person(id: 2, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 2));

MedicalDocument doc(
  int id,
  DateTime? date, {
  int? personId = 1,
  DocumentType type = DocumentType.labReport,
  String? age,
  String? sex,
  String? doctor,
  List<Medicine> medicines = const [],
}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: 'Doc $id',
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: date,
      patientAge: age,
      patientSex: sex,
      doctor: doctor,
      personId: personId,
      medicines: medicines,
    );

MedicationPlan plan(int id, String name, {int? personId = 1, bool active = true, DateTime? end, String? dosage}) =>
    MedicationPlan(
      id: id,
      personId: personId,
      medicineName: name,
      dosage: dosage,
      startDate: DateTime(2026, 9, 1),
      endDate: end,
      times: const [DoseTime(8, 0)],
      active: active,
      createdAt: DateTime(2026, 9, 1),
    );

void main() {
  test('age and sex come from the latest document that states them, with its date', () {
    final card = EmergencyCard.build(
      person: self,
      documents: [
        doc(1, DateTime(2026, 3, 1), age: '41 years', sex: 'Female'),
        doc(2, DateTime(2026, 9, 3), age: '42 years'),
        doc(3, DateTime(2026, 9, 20), age: '99 years', personId: 2),
      ],
      plans: const [],
      now: now,
    );
    expect(card.age!.text, '42 years');
    expect(card.age!.date, DateTime(2026, 9, 3));
    expect(card.sex!.text, 'Female');
    expect(card.sex!.date, DateTime(2026, 3, 1));
  });

  test('current medicines are the person\'s active plans; recent prescriptions are dated', () {
    final card = EmergencyCard.build(
      person: self,
      documents: [
        doc(1, DateTime(2026, 9, 15), type: DocumentType.prescription, doctor: 'Dr Test', medicines: const [
          Medicine(name: 'Synthetic A 5 mg', dosage: '1 tablet', frequency: 'twice a day'),
          Medicine(name: 'Synthetic Plan Med'),
        ]),
        // Older than 180 days: not listed.
        doc(2, DateTime(2026, 1, 1), type: DocumentType.prescription, medicines: const [Medicine(name: 'Old med')]),
        // Someone else's prescription.
        doc(3, DateTime(2026, 9, 1), type: DocumentType.prescription, personId: 2,
            medicines: const [Medicine(name: 'Not mine')]),
      ],
      plans: [
        plan(1, 'Synthetic Plan Med', dosage: '1 tablet'),
        plan(2, 'Paused med', active: false),
        plan(3, 'Finished med', end: DateTime(2026, 9, 30)),
        plan(4, 'Other person med', personId: 2),
      ],
      now: now,
    );
    expect(card.currentMedicines.map((m) => m.name), ['Synthetic Plan Med']);
    expect(card.recentlyPrescribed.map((m) => m.name), ['Synthetic A 5 mg']);
    expect(recentMedicineLine(card.recentlyPrescribed.single),
        'Synthetic A 5 mg — 1 tablet · twice a day (as prescribed on 15 Sep 2026)');
    expect(currentMedicineLine(card.currentMedicines.single), 'Synthetic Plan Med — 1 tablet');
  });

  test('meFirst puts the person with relation Me first', () {
    expect(meFirst([parent, self]).map((p) => p.id), [1, 2]);
    expect(meFirst([parent]).map((p) => p.id), [2]);
  });

  test('telUri keeps digits and a leading plus only', () {
    expect(telUri('+91 98765-43210').toString(), 'tel:+919876543210');
    expect(telUri(' (011) 2345 6789 ').toString(), 'tel:01123456789');
    expect(telUri('112').toString(), 'tel:112');
    expect(telUri('call me'), isNull);
  });

  test('shared text lists entered and derived values, and leaves out empty fields', () {
    final card = EmergencyCard.build(
      person: parent,
      details: EmergencyDetails(
        bloodGroup: BloodGroup.bPos,
        allergies: 'Synthetic allergen',
        contact1: const EmergencyContact(name: 'Contact One', phone: '+00 1111', relation: 'Son'),
        doctorName: 'Dr Synthetic',
        updatedAt: DateTime(2026, 10, 1),
      ),
      documents: [doc(1, DateTime(2026, 9, 3), personId: 2, age: '70 years')],
      plans: [plan(1, 'Synthetic tablet', personId: 2)],
      now: now,
    );
    expect(emergencyCardText(card), '''
EMERGENCY INFORMATION
Test Parent (Mother)
Age: 70 years (as written on 3 Sep 2026)
Blood group: B+
ALLERGIES: Synthetic allergen
Current medicines (from medicine plans set up in MedRecords):
- Synthetic tablet
Emergency contacts:
- Contact One (Son): +00 1111
Doctor: Dr Synthetic
Last updated 1 October 2026
$emergencyFooter''');
    expect(emergencyCardText(card), isNot(contains('Conditions')));
    expect(emergencyCardText(card), isNot(contains('Notes')));
  });
}
