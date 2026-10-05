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

  group('next doctor visit', () {
    test('date and time: day before at 9:00 and 2 hours before, both ticked', () {
      final list = found(doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30'));
      expect(list.map((f) => f.kind), [FoundReminderKind.visitDayBefore, FoundReminderKind.visitHoursBefore]);
      expect(list.every((f) => f.ticked), isTrue);
      expect(list[0].reminder!.dueAt, DateTime(2026, 10, 11, 9));
      expect(list[1].reminder!.dueAt, DateTime(2026, 10, 12, 8, 30));
      expect(list[0].reminder!.kind, ReminderKind.followUp);
      expect(list[0].reminder!.documentId, 7);
      expect(list[0].reminder!.title, 'Doctor visit with Dr. Test Kumar');
    });

    test('no time: only the day-before alert', () {
      final list = found(doc(followUpDate: DateTime(2026, 10, 12)));
      expect(list.single.kind, FoundReminderKind.visitDayBefore);
    });

    test('alerts already in the past are skipped', () {
      // Visit tomorrow at 9:00: the day-before alert (today 9:00) is still
      // ahead at 8:00; a visit today at 9:30 has both alerts in the past.
      expect(found(doc(followUpDate: DateTime(2026, 10, 6), followUpTime: '09:00')).length, 2);
      expect(found(doc(followUpDate: DateTime(2026, 10, 5), followUpTime: '09:30')), isEmpty);
      final soon = found(doc(followUpDate: DateTime(2026, 10, 5), followUpTime: '11:00'));
      expect(soon.single.kind, FoundReminderKind.visitHoursBefore);
      expect(soon.single.reminder!.dueAt, DateTime(2026, 10, 5, 9));
    });

    test('an existing reminder at the same time is not duplicated', () {
      final existing = Reminder(
        id: 4,
        kind: ReminderKind.followUp,
        title: 'Doctor visit',
        dueAt: DateTime(2026, 10, 11, 9),
        documentId: 7,
        createdAt: _now,
      );
      final list = found(doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30'), reminders: [existing]);
      expect(list.single.kind, FoundReminderKind.visitHoursBefore);
    });

    test('"after 2 weeks": one suggested reminder, unticked', () {
      final f = found(doc(instructions: 'after 2 weeks')).single;
      expect(f.kind, FoundReminderKind.suggestedVisit);
      expect(f.ticked, isFalse);
      expect(f.reminder!.dueAt, DateTime(2026, 10, 17, 9));
    });

    test('nothing reminder-worthy: empty', () {
      expect(found(doc(type: DocumentType.labReport)), isEmpty);
    });
  });

  test('followUpChanged: date or time', () {
    final a = doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30');
    expect(followUpChanged(a, doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30')), isFalse);
    expect(followUpChanged(a, doc(followUpDate: DateTime(2026, 10, 13), followUpTime: '10:30')), isTrue);
    expect(followUpChanged(a, doc(followUpDate: DateTime(2026, 10, 12), followUpTime: '11:00')), isTrue);
    expect(followUpChanged(a, doc()), isTrue);
    expect(followUpChanged(doc(), doc()), isFalse);
  });
}
