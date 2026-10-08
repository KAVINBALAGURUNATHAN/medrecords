import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/appointments/data/drift_appointment_repository.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/domain/appointment_prefill.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/medicines/application/reminder_scheduler.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';

import '../medicines/reminder_scheduler_test.dart' show FakeGateway;

// Synthetic data only.
final _now = DateTime(2026, 10, 5, 10);

Appointment appt({
  int id = 1,
  DateTime? date,
  String? time = '10:00',
  bool reminder = true,
  ReminderOffset? offset = ReminderOffset.dayBefore,
  String? reminderTime,
  DateTime? reminderAt,
  String? doctor = 'Dr. Test Kumar',
  String? hospital = 'Test Hospital',
}) =>
    Appointment(
      id: id,
      date: date ?? DateTime(2026, 10, 12),
      time: time,
      doctor: doctor,
      hospital: hospital,
      reminderEnabled: reminder,
      reminderOffset: reminder ? offset : null,
      reminderTime: reminderTime,
      reminderAt: reminderAt,
      createdAt: _now,
      updatedAt: _now,
    );

List<PlannedNotification> plan(List<Appointment> list, {bool showNames = false}) =>
    NotificationPlanner.plan(plans: const [], reminders: const [], now: _now, showNames: showNames, appointments: list);

MedicalDocument doc({
  DateTime? documentDate,
  DateTime? followUpDate,
  String? followUpTime,
  String? instructions,
  String? doctor = 'Dr. Test Kumar',
  String? hospital = 'Test Hospital',
}) =>
    MedicalDocument(
      id: 7,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: '7.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: documentDate,
      followUpDate: followUpDate,
      followUpTime: followUpTime,
      followUpInstructions: instructions,
      doctor: doctor,
      hospital: hospital,
      personId: 3,
    );

void main() {
  group('reminder time and wording', () {
    test('1 day before: 9:00 AM the day before, "Appointment tomorrow at 10:00 AM."', () {
      final n = plan([appt()]).single;
      expect(n.at, DateTime(2026, 10, 11, 9));
      expect(n.id, NotificationIds.appointment(1));
      expect(n.title, 'Appointment reminder');
      expect(n.body, 'Appointment tomorrow at 10:00 AM.');
    });

    test('same day: 2 hours before a set time by default, editable', () {
      expect(plan([appt(offset: ReminderOffset.sameDay)]).single.at, DateTime(2026, 10, 12, 8));
      final n = plan([appt(offset: ReminderOffset.sameDay, reminderTime: '07:15')]).single;
      expect(n.at, DateTime(2026, 10, 12, 7, 15));
      expect(n.body, 'Appointment today at 10:00 AM.');
    });

    test('without a time: "Appointment tomorrow." and same day at 8:00 AM', () {
      expect(plan([appt(time: null)]).single.body, 'Appointment tomorrow.');
      expect(plan([appt(time: null, offset: ReminderOffset.sameDay)]).single.at, DateTime(2026, 10, 12, 8));
    });

    test('custom date and time', () {
      final n = plan([appt(offset: ReminderOffset.custom, reminderAt: DateTime(2026, 10, 9, 18, 30))]).single;
      expect(n.at, DateTime(2026, 10, 9, 18, 30));
      expect(n.body, 'Appointment on 12 Oct 2026 at 10:00 AM.');
    });

    test('doctor and hospital only with "show names"', () {
      expect(plan([appt()]).single.body, isNot(contains('Dr.')));
      expect(plan([appt()], showNames: true).single.body, 'Appointment tomorrow at 10:00 AM (Dr. Test Kumar, Test Hospital).');
    });

    test('reminder disabled or already past: nothing scheduled', () {
      expect(plan([appt(reminder: false)]), isEmpty);
      expect(plan([appt(date: DateTime(2026, 10, 5))]), isEmpty, reason: 'alert was yesterday');
    });
  });

  group('scheduler', () {
    test('reminder enabled: scheduled with the right time and text; deleting cancels it', () async {
      final gateway = FakeGateway();
      final scheduler = NotificationReminderScheduler(gateway, clock: () => _now);
      await scheduler.reschedule(plans: const [], reminders: const [], showNames: false, appointments: [appt(id: 5)]);
      final n = gateway.scheduled[NotificationIds.appointment(5)]!;
      expect(n.at, DateTime(2026, 10, 11, 9));
      expect(n.body, 'Appointment tomorrow at 10:00 AM.');

      // Edited to "same day": rescheduled under the same id.
      await scheduler.reschedule(
          plans: const [],
          reminders: const [],
          showNames: false,
          appointments: [appt(id: 5, offset: ReminderOffset.sameDay)]);
      expect(gateway.scheduled[NotificationIds.appointment(5)]!.at, DateTime(2026, 10, 12, 8));

      // Deleted: its notification is cancelled.
      await scheduler.reschedule(plans: const [], reminders: const [], showNames: false, appointments: const []);
      expect(gateway.cancelled, contains(NotificationIds.appointment(5)));
      expect(gateway.scheduled, isEmpty);
    });

    test('reminder disabled: nothing scheduled', () async {
      final gateway = FakeGateway();
      final scheduler = NotificationReminderScheduler(gateway, clock: () => _now);
      await scheduler.reschedule(
          plans: const [], reminders: const [], showNames: false, appointments: [appt(reminder: false)]);
      expect(gateway.scheduled, isEmpty);
    });
  });

  group('prefill from a document', () {
    test('exact date and time from this document', () {
      final p = appointmentPrefillFrom(doc(
        documentDate: DateTime(2026, 9, 15),
        followUpDate: DateTime(2026, 10, 10),
        followUpTime: '10:30',
      ));
      expect(p.date, DateTime(2026, 10, 10));
      expect(p.dateSuggested, isFalse);
      expect(p.time, '10:30');
      expect(p.doctor, 'Dr. Test Kumar');
      expect(p.hospital, 'Test Hospital');
      expect(p.personId, 3);
      expect(p.sourceDocumentId, 7);
      expect(p.sourceDocumentLabel, 'Prescription — 15 Sep 2026');
      expect(p.notes, 'Follow-up from Prescription — 15 Sep 2026');
    });

    test('interval: suggested date counted from the document date, no time', () {
      final p = appointmentPrefillFrom(doc(documentDate: DateTime(2026, 9, 15), instructions: 'Review after 4 weeks'));
      expect(p.date, DateTime(2026, 10, 13));
      expect(p.dateSuggested, isTrue);
      expect(p.time, isNull);
      expect(p.suggestionNote, contains('Based on 4 weeks after 15 September 2026'));
    });

    test('document date never becomes the appointment date', () {
      final dated = DateTime(2026, 9, 15);
      expect(appointmentPrefillFrom(doc(documentDate: dated)).date, isNull, reason: 'not specified');
      expect(appointmentPrefillFrom(doc(documentDate: dated, instructions: 'Return if symptoms worsen')).date, isNull);
      expect(appointmentPrefillFrom(doc(documentDate: dated, instructions: 'No follow-up required')).date, isNull);
      expect(appointmentPrefillFrom(doc(instructions: 'Review after 4 weeks')).date, isNull,
          reason: 'no document date: no suggestion, and never the import date');
    });

    test('unknown document date: "date not specified" in the source, not in the note', () {
      final p = appointmentPrefillFrom(doc(followUpDate: DateTime(2026, 10, 10)));
      expect(p.sourceDocumentLabel, 'Prescription — date not specified');
      expect(p.notes, 'Follow-up from Prescription');
    });

    test('missing doctor and hospital stay empty', () {
      final p = appointmentPrefillFrom(doc(doctor: null, hospital: '  ', followUpDate: DateTime(2026, 10, 10)));
      expect(p.doctor, isNull);
      expect(p.hospital, isNull);
    });
  });

  group('date checks before saving', () {
    final docDate = DateTime(2026, 9, 15);

    test('before the source document date: asks, with the document date', () {
      final w = appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 9, 10)),
          sourceDocumentDate: docDate, now: DateTime(2026, 9, 1));
      expect(w.map((w) => w.message), ['This appointment is before the document date (15 Sep 2026). Save anyway?']);
    });

    test('a date that has passed: asks to save as a past appointment', () {
      final w = appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 10, 4)), now: _now);
      expect(w.map((w) => w.message), ['This date has passed. Save as a past appointment?']);
      // Both at once.
      expect(
        appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 9, 1)), sourceDocumentDate: docDate, now: _now),
        hasLength(2),
      );
    });

    test('today, a later date, or an unchanged past date: nothing to ask', () {
      expect(appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 10, 5)), sourceDocumentDate: docDate, now: _now),
          isEmpty);
      expect(appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 12, 1)), now: _now), isEmpty);
      expect(
        appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 9, 1)),
            sourceDocumentDate: docDate, previousDate: DateTime(2026, 9, 1), now: _now),
        isEmpty,
        reason: 'editing an old appointment without changing its date',
      );
      expect(appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 10, 4)), now: _now, sourceDocumentDate: null),
          hasLength(1));
    });

    test('reminder already passed', () {
      final draft = AppointmentDraft(
        date: DateTime(2026, 10, 5),
        reminderEnabled: true,
        reminderOffset: ReminderOffset.dayBefore,
      );
      expect(reminderAlreadyPassed(draft, now: _now), isTrue, reason: 'the day before at 9:00');
      expect(reminderAlreadyPassed(draft, now: DateTime(2026, 10, 4, 8)), isFalse);
      expect(reminderAlreadyPassed(AppointmentDraft(date: DateTime(2026, 10, 5)), now: _now), isFalse,
          reason: 'reminder off');
      expect(reminderPassedMessage, 'The reminder time has already passed; no notification will be sent.');
    });
  });

  group('drift repository', () {
    late AppDatabase db;
    late DriftAppointmentRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftAppointmentRepository(db);
    });
    tearDown(() => db.close());

    test('add, list soonest first, update and delete', () async {
      final later = await repo.add(AppointmentDraft(date: DateTime(2026, 11, 2), doctor: ' Dr. B '));
      final sooner = await repo.add(AppointmentDraft(
        date: DateTime(2026, 10, 12, 15, 45),
        time: '9:30',
        reminderEnabled: true,
        reminderOffset: ReminderOffset.dayBefore,
        reminderTime: '08:00',
      ));
      final all = await repo.watchAll().first;
      expect(all.map((a) => a.id), [sooner.id, later.id]);
      expect(all.first.date, DateTime(2026, 10, 12), reason: 'date only');
      expect(all.first.time, '09:30');
      expect(all.first.reminderAlertAt, DateTime(2026, 10, 11, 8));
      expect(all.last.doctor, 'Dr. B');
      expect(all.last.reminderEnabled, isFalse, reason: 'off by default');

      await repo.update(sooner.id, sooner.toDraft().copyWithTime('11:00'));
      expect((await repo.findById(sooner.id))!.time, '11:00');

      await repo.delete(later.id);
      expect((await repo.watchAll().first).map((a) => a.id), [sooner.id]);
    });

    test('the appointment date keeps its calendar day (UTC input, late evening)', () async {
      final a = await repo.add(AppointmentDraft(date: DateTime.utc(2026, 10, 15)));
      final b = await repo.add(AppointmentDraft(date: DateTime(2026, 10, 16, 23, 59)));
      expect((await repo.findById(a.id))!.date, DateTime(2026, 10, 15));
      expect((await repo.findById(a.id))!.date.isUtc, isFalse);
      expect((await repo.findById(b.id))!.date, DateTime(2026, 10, 16));
    });

    test('deleting the source document keeps the appointment ("Source document deleted")', () async {
      final docId = await db.into(db.documents).insert(DocumentsCompanion.insert(
            documentType: 'prescription',
            title: 'Prescription',
            filePath: 'aaaa.pdf',
            fileKind: 'pdf',
          ));
      final a = await repo.add(AppointmentDraft(
        date: DateTime(2026, 10, 12),
        sourceDocumentId: docId,
        sourceDocumentLabel: 'Prescription — 15 Sep 2026',
      ));
      expect(a.sourceDocumentDeleted, isFalse);
      await (db.delete(db.documents)..where((d) => d.id.equals(docId))).go();
      final kept = (await repo.findById(a.id))!;
      expect(kept.sourceDocumentId, isNull);
      expect(kept.sourceDocumentLabel, 'Prescription — 15 Sep 2026');
      expect(kept.sourceDocumentDeleted, isTrue);
    });
  });
}

extension on AppointmentDraft {
  AppointmentDraft copyWithTime(String time) => AppointmentDraft(
        date: date,
        time: time,
        doctor: doctor,
        hospital: hospital,
        notes: notes,
        personId: personId,
        sourceDocumentId: sourceDocumentId,
        sourceDocumentLabel: this.sourceDocumentLabel,
        reminderEnabled: reminderEnabled,
        reminderOffset: reminderOffset,
        reminderTime: reminderTime,
        reminderAt: reminderAt,
      );
}
