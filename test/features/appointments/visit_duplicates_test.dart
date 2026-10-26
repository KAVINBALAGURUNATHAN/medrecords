import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/identity.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/appointments/data/drift_appointment_repository.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/domain/appointment_prefill.dart';
import 'package:medrecords/features/appointments/domain/visit_duplicates.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

// Duplicate warnings for the Visit Schedule. Synthetic data only.

final _day = DateTime(2030, 3, 12);

Appointment _a(
  int id, {
  int? personId = 1,
  DateTime? date,
  String? time = '10:00',
  String? doctor,
  String? hospital = 'Test Clinic',
  int? hospitalId,
  int? sourceDocumentId,
  bool reminder = false,
}) =>
    Appointment(
      id: id,
      date: date ?? _day,
      time: time,
      doctor: doctor,
      hospital: hospital,
      hospitalId: hospitalId,
      personId: personId,
      sourceDocumentId: sourceDocumentId,
      reminderEnabled: reminder,
      reminderOffset: reminder ? ReminderOffset.dayBefore : null,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

AppointmentDraft _d({
  int? personId = 1,
  DateTime? date,
  String? time = '10:30',
  String? doctor,
  String? hospital = 'Test Clinic',
  int? hospitalId,
}) =>
    AppointmentDraft(
      date: date ?? _day,
      time: time,
      doctor: doctor,
      hospital: hospital,
      hospitalId: hospitalId,
      personId: personId,
    );

List<int> _ids(List<Appointment> l) => [for (final a in l) a.id];

void main() {
  group('likelyDuplicateVisits', () {
    test('same person, day and hospital id, times 30 minutes apart: warned', () {
      expect(_ids(likelyDuplicateVisits(_d(hospitalId: 4, hospital: 'Other text'), [_a(1, hospitalId: 4)])), [1]);
    });

    test('hospital names are compared normalised when ids are missing', () {
      final existing = [_a(1, hospital: 'APOLLO HOSPITAL')];
      expect(_ids(likelyDuplicateVisits(_d(hospital: 'Apollo Hospitals Pvt. Ltd.'), existing)), [1]);
    });

    test('doctor names are compared when no hospital is known', () {
      final existing = [_a(1, hospital: null, doctor: 'Dr. Test Kumar')];
      expect(_ids(likelyDuplicateVisits(_d(hospital: null, doctor: 'test kumar'), existing)), [1]);
      expect(likelyDuplicateVisits(_d(hospital: null, doctor: 'Dr. Other Rao'), existing), isEmpty);
    });

    test('a missing time on either side still warns', () {
      expect(_ids(likelyDuplicateVisits(_d(time: null), [_a(1, time: '16:00')])), [1]);
      expect(_ids(likelyDuplicateVisits(_d(time: '16:00'), [_a(1, time: null)])), [1]);
    });

    test('exactly 60 minutes apart warns; 61 does not', () {
      expect(_ids(likelyDuplicateVisits(_d(time: '11:00'), [_a(1)])), [1]);
      expect(likelyDuplicateVisits(_d(time: '11:01'), [_a(1)]), isEmpty);
    });

    test('legitimate separate visits are not warned', () {
      final existing = [_a(1, hospitalId: 4)];
      // Same hospital, another time of day.
      expect(likelyDuplicateVisits(_d(time: '15:00', hospitalId: 4), existing), isEmpty);
      // Another day.
      expect(likelyDuplicateVisits(_d(date: DateTime(2030, 3, 13), hospitalId: 4), existing), isEmpty);
      // Another hospital (ids differ, even with the same typed name).
      expect(likelyDuplicateVisits(_d(hospitalId: 5), existing), isEmpty);
      expect(likelyDuplicateVisits(_d(hospital: 'Lakeview Hospital'), [_a(2)]), isEmpty);
      // Another person: never compared across family members.
      expect(likelyDuplicateVisits(_d(personId: 2, hospitalId: 4), existing), isEmpty);
      expect(likelyDuplicateVisits(_d(personId: null, hospitalId: 4), existing), isEmpty);
    });

    test('the visit being edited is left out', () {
      expect(likelyDuplicateVisits(_d(), [_a(1)], excludeId: 1), isEmpty);
    });

    test('visitsLinkedToDocument keeps to the record and its person', () {
      final all = [_a(1, sourceDocumentId: 7), _a(2, sourceDocumentId: 7, personId: 2), _a(3, sourceDocumentId: 8)];
      expect(_ids(visitsLinkedToDocument(7, 1, all)), [1]);
      expect(_ids(visitsLinkedToDocument(7, 2, all)), [2]);
      expect(visitsLinkedToDocument(9, 1, all), isEmpty);
    });
  });

  group('one alert per visit', () {
    final now = DateTime(2030, 3, 1, 9);
    Reminder followUp({int? documentId = 7, int? personId = 1, DateTime? due}) => Reminder(
          id: 3,
          kind: ReminderKind.followUp,
          title: 'Follow-up visit',
          dueAt: due ?? DateTime(2030, 3, 11, 9),
          createdAt: DateTime(2026, 10, 1),
          documentId: documentId,
          personId: personId,
        );

    List<int> planned(List<Reminder> reminders, List<Appointment> appointments) => [
          for (final n in NotificationPlanner.plan(
            plans: const [],
            reminders: reminders,
            now: now,
            showNames: false,
            appointments: appointments,
            visits: {7: VisitSource(date: _day)},
          ))
            n.id,
        ];

    test('a follow-up reminder for a visit with its own reminder is not notified twice', () {
      final ids = planned([followUp()], [_a(1, sourceDocumentId: 7, reminder: true)]);
      expect(ids, [NotificationIds.appointment(1)]);
    });

    test('same person and day without a record link is also covered', () {
      final ids = planned([followUp(documentId: null, due: _day)], [_a(1, reminder: true)]);
      expect(ids, [NotificationIds.appointment(1)]);
    });

    test('kept when the visit has no reminder, or is for someone else', () {
      expect(planned([followUp()], [_a(1, sourceDocumentId: 7)]), [NotificationIds.reminder(3)]);
      expect(
        planned([followUp(documentId: null, due: _day)], [_a(1, personId: 2, reminder: true)]),
        containsAll([NotificationIds.reminder(3), NotificationIds.appointment(1)]),
      );
    });

    test('other reminder kinds are never covered', () {
      final r = Reminder(
        id: 3,
        kind: ReminderKind.repeatTest,
        title: 'Repeat test',
        dueAt: _day,
        createdAt: DateTime(2026, 10, 1),
        personId: 1,
        documentId: 7,
      );
      expect(visitReminderCoveredByAppointment(r, [_a(1, sourceDocumentId: 7, reminder: true)]), isFalse);
    });
  });

  group('in-memory database', () {
    late Directory tmp;
    late AppDatabase db;
    late DriftDocumentRepository documents;
    late DriftAppointmentRepository appointments;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('medrecords_visits');
      db = AppDatabase(NativeDatabase.memory());
      documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
      appointments = DriftAppointmentRepository(db);
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    Future<MedicalDocument> letter(int? personId) {
      final f = File('${tmp.path}/letter$personId.pdf')
        ..writeAsBytesSync(Uint8List.fromList('%PDF-1.4 synthetic letter'.codeUnits));
      return documents.importDocument(
        sourcePath: f.path,
        metadata: NewDocumentMetadata(
          type: DocumentType.appointment,
          title: 'Synthetic appointment letter',
          documentDate: DateTime(2030, 2, 1),
          followUpDate: _day,
          followUpTime: '10:00',
          hospital: 'Test Clinic',
          personId: personId, identity: chosenBy(personId),
        ),
      );
    }

    int files() => Directory('${tmp.path}/store').listSync(recursive: true).whereType<File>().length;

    test('a visit scheduled from a letter links it: no copies, no extra reminder rows', () async {
      final asha = await DriftPersonRepository(db).add(name: 'Asha');
      final doc = await letter(asha.id);
      final filesBefore = files();
      final p = appointmentPrefillFrom(doc);
      final saved = await appointments.add(AppointmentDraft(
        date: p.date!,
        time: p.time,
        hospital: p.hospital,
        personId: p.personId,
        sourceDocumentId: p.sourceDocumentId,
        sourceDocumentLabel: p.sourceDocumentLabel,
        dateOrigin: p.dateOrigin,
        reminderEnabled: true,
        reminderOffset: ReminderOffset.dayBefore,
      ));
      expect(saved.sourceDocumentId, doc.id);
      expect(saved.personId, asha.id);
      expect(await db.select(db.documents).get(), hasLength(1), reason: 'the document is linked, not copied');
      expect(files(), filesBefore, reason: 'no attachment copied');
      expect(await db.select(db.reminders).get(), isEmpty, reason: 'no general follow-up reminder created');
      expect(await db.select(db.appointments).get(), hasLength(1));

      // Scheduling again from the same letter finds the existing visit.
      final all = await appointments.watchAll().first;
      expect(_ids(visitsLinkedToDocument(doc.id, doc.personId, all)), [saved.id]);
      // And the same visit typed by hand is a likely duplicate.
      final dup = likelyDuplicateVisits(
        AppointmentDraft(date: _day, time: '10:15', hospital: 'TEST CLINIC', personId: asha.id),
        all,
      );
      expect(_ids(dup), [saved.id]);

      // The letter itself stays in Records under Other records and opens;
      // the scheduled visit is not a record.
      final entries = await DriftRecordsBrowser(db).entries(PersonFilter.person(asha.id), category: RecordCategory.otherDocuments);
      expect(entries.where((e) => e.source == RecordSource.appointment), isEmpty);
      final docEntry = entries.where((e) => e.source == RecordSource.document).single;
      expect(docEntry.id, doc.id);
      expect((await documents.findById(docEntry.id))?.type, DocumentType.appointment);
    });

    test('patient isolation: another person\'s visit is not a duplicate or linked match', () async {
      final people = DriftPersonRepository(db);
      final asha = await people.add(name: 'Asha');
      final ravi = await people.add(name: 'Ravi');
      final doc = await letter(asha.id);
      await appointments.add(AppointmentDraft(
        date: _day,
        time: '10:00',
        hospital: 'Test Clinic',
        personId: ravi.id,
        sourceDocumentId: doc.id,
        sourceDocumentLabel: 'Synthetic',
      ));
      final all = await appointments.watchAll().first;
      expect(visitsLinkedToDocument(doc.id, asha.id, all), isEmpty);
      expect(
        likelyDuplicateVisits(AppointmentDraft(date: _day, time: '10:00', hospital: 'Test Clinic', personId: asha.id), all),
        isEmpty,
      );
    });
  });
}
