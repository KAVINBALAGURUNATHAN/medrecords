import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/medicines/domain/document_reminders.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';

// Synthetic data only.
final _now = DateTime(2026, 10, 5, 8);

MedicalDocument doc({
  DocumentType type = DocumentType.prescription,
  List<Medicine> medicines = const [],
  DateTime? followUpDate,
  String? followUpTime,
  String? instructions,
  DateTime? documentDate,
  String? doctor = 'Dr. Test Kumar',
}) =>
    MedicalDocument(
      id: 7,
      type: type,
      title: 'Synthetic',
      fileRef: 'x.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: _now,
      documentDate: documentDate ?? DateTime(2026, 10, 4),
      doctor: doctor,
      medicines: medicines,
      followUpDate: followUpDate,
      followUpTime: followUpTime,
      followUpInstructions: instructions,
      personId: 3,
    );

List<FoundReminder> found(MedicalDocument d, {List<MedicationPlan> plans = const [], List<Reminder> reminders = const []}) =>
    remindersFoundIn(d, plans: plans, reminders: reminders, now: _now);

void main() {
  group('medicines', () {
    test('no prescription date: no "until" end date is worked out', () {
      final undated = MedicalDocument(
        id: 8,
        type: DocumentType.prescription,
        title: 'Synthetic',
        fileRef: 'y.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: _now,
        medicines: const [Medicine(name: 'Tab Paracetamol', frequency: '1-0-1', duration: 'x 5 days')],
      );
      final f = found(undated).single;
      expect(f.plan!.endDate, isNull, reason: 'never counted from the import date');
      expect(f.plan!.startDate, DateTime(2026, 10, 5), reason: 'start: today, as before');
    });

    test('1-0-1 x 5 days: ticked, suggested times, end date from the course', () {
      final f = found(doc(medicines: const [
        Medicine(name: 'Tab Paracetamol', dosage: '500 mg', frequency: '1-0-1', duration: 'x 5 days'),
      ])).single;
      expect(f.kind, FoundReminderKind.medicine);
      expect(f.ticked, isTrue);
      expect(f.needsTimes, isFalse);
      expect(f.plan!.times, const [DoseTime(8, 0), DoseTime(21, 0)]);
      expect(f.plan!.startDate, DateTime(2026, 10, 4));
      expect(f.plan!.endDate, DateTime(2026, 10, 8));
      expect(f.plan!.documentId, 7);
      expect(f.plan!.personId, 3);
    });

    test('a schedule that cannot be read: listed unticked, needs times', () {
      final f = found(doc(medicines: const [Medicine(name: 'Syp Cough', frequency: 'as directed')])).single;
      expect(f.ticked, isFalse);
      expect(f.needsTimes, isTrue);
    });

    test('as needed (SOS) and finished courses are left out', () {
      expect(found(doc(medicines: const [Medicine(name: 'Tab Pain', frequency: 'SOS')])), isEmpty);
      expect(
        found(doc(
          documentDate: DateTime(2026, 8, 1),
          medicines: const [Medicine(name: 'Tab Old', frequency: 'OD', duration: 'x 5 days')],
        )),
        isEmpty,
      );
    });

    test('a medicine that already has a plan for this record is not offered again', () {
      final plan = MedicationPlan(
        id: 1,
        documentId: 7,
        medicineName: 'tab paracetamol',
        startDate: DateTime(2026, 10, 4),
        times: const [DoseTime(8, 0)],
        createdAt: _now,
      );
      final list = found(
        doc(medicines: const [Medicine(name: 'Tab Paracetamol', frequency: 'OD'), Medicine(name: 'Tab B', frequency: 'OD')]),
        plans: [plan],
      );
      expect(list.map((f) => f.plan!.medicineName), ['Tab B']);
    });
  });

  group('follow-up: offers to schedule an appointment, never a visit reminder', () {
    List<FoundReminder> withScheduling(MedicalDocument d, {bool hasAppointment = false}) =>
        remindersFoundIn(d, plans: const [], reminders: const [], now: _now, canSchedule: true, hasAppointment: hasAppointment);

    test('a written date: one unticked follow-up row with no reminder', () {
      final f = withScheduling(doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30')).single;
      expect(f.kind, FoundReminderKind.followUp);
      expect(f.ticked, isFalse);
      expect(f.reminder, isNull);
      expect(f.plan, isNull);
    });

    test('an interval or "return if": the same row, unticked', () {
      expect(withScheduling(doc(instructions: 'after 2 weeks')).single.ticked, isFalse);
      expect(withScheduling(doc(instructions: 'Return if symptoms worsen')).single.kind, FoundReminderKind.followUp);
    });

    test('no follow-up, nothing written, already scheduled, or appointments unavailable: no row', () {
      expect(withScheduling(doc(instructions: 'No follow-up required')), isEmpty);
      expect(withScheduling(doc()), isEmpty);
      expect(withScheduling(doc(followUpDate: DateTime(2026, 10, 12)), hasAppointment: true), isEmpty);
      expect(found(doc(followUpDate: DateTime(2026, 10, 12))), isEmpty);
    });

    test('nothing reminder-worthy: empty', () {
      expect(found(doc(type: DocumentType.labReport)), isEmpty);
    });
  });

  test('followUpChanged: date, time or instructions', () {
    final a = doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30');
    expect(followUpChanged(a, doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30')), isFalse);
    expect(followUpChanged(a, doc(followUpDate: DateTime(2026, 10, 13), followUpTime: '10:30')), isTrue);
    expect(followUpChanged(a, doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '11:00')), isTrue);
    expect(followUpChanged(a, doc()), isTrue);
    expect(followUpChanged(doc(), doc()), isFalse);
    expect(followUpChanged(doc(), doc(instructions: 'after 2 weeks')), isTrue);
  });
}
