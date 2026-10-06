import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/application/reminder_sync.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';

import '../../helpers/fake_medicines.dart';
import '../../helpers/memory_secret_store.dart';
import '../../widget/ui_flow_test.dart' show FakeRepository;

// Synthetic data only.
void main() {
  final visit = VisitSource(date: DateTime(2026, 10, 12), time: '10:30', doctor: 'Dr. Test Kumar', hospital: 'Test Hospital');

  group('visit notification wording', () {
    String body(VisitSource v, DateTime at, {bool names = false}) => NotificationText.visitBody(v, at, showNames: names);

    test('day before: "Doctor visit tomorrow at 10:30 AM", no names by default', () {
      expect(body(visit, DateTime(2026, 10, 11, 9)), 'Doctor visit tomorrow at 10:30 AM');
    });

    test('2 hours before: "Doctor visit in 2 hours"', () {
      expect(body(visit, DateTime(2026, 10, 12, 8, 30)), 'Doctor visit in 2 hours');
      expect(body(visit, DateTime(2026, 10, 12, 9, 30)), 'Doctor visit in 1 hour');
      expect(body(visit, DateTime(2026, 10, 12, 10)), 'Doctor visit in 30 minutes');
      expect(body(visit, DateTime(2026, 10, 12, 7, 45)), 'Doctor visit today at 10:30 AM');
    });

    test('no time and other days', () {
      final noTime = VisitSource(date: DateTime(2026, 10, 12));
      expect(body(noTime, DateTime(2026, 10, 11, 9)), 'Doctor visit tomorrow');
      expect(body(noTime, DateTime(2026, 10, 12, 8)), 'Doctor visit today');
      expect(body(noTime, DateTime(2026, 10, 9, 9)), 'Doctor visit on 12 Oct 2026');
      expect(body(visit, DateTime(2026, 10, 9, 9)), 'Doctor visit on 12 Oct 2026 at 10:30 AM');
    });

    test('doctor and hospital only with "show names" on', () {
      expect(
        body(visit, DateTime(2026, 10, 11, 9), names: true),
        'Doctor visit tomorrow at 10:30 AM (Dr. Test Kumar, Test Hospital)',
      );
    });

    test('planner uses the visit wording for follow-up reminders of that record only', () {
      final now = DateTime(2026, 10, 5, 8);
      Reminder r(int id, ReminderKind kind, int? doc) => Reminder(
            id: id,
            kind: kind,
            title: 'Doctor visit with Dr. Test Kumar',
            dueAt: DateTime(2026, 10, 11, 9),
            documentId: doc,
            createdAt: now,
          );
      final planned = NotificationPlanner.plan(
        plans: const [],
        reminders: [r(1, ReminderKind.followUp, 7), r(2, ReminderKind.followUp, 8), r(3, ReminderKind.repeatTest, 7)],
        now: now,
        showNames: false,
        visits: {7: visit},
      );
      final byId = {for (final n in planned) n.id: n.body};
      expect(byId[1], 'Doctor visit tomorrow at 10:30 AM');
      expect(byId[2], NotificationText.hiddenReminderBody, reason: 'no visit known for record 8');
      expect(byId[3], NotificationText.hiddenReminderBody);
      expect(planned.every((n) => !n.body.contains('Dr.')), isTrue, reason: 'names hidden by default');
    });
  });

  test('ReminderSync passes the visit date and time of follow-up reminders', () async {
    final docs = FakeRepository([
      MedicalDocument(
        id: 7,
        type: DocumentType.appointment,
        title: 'Appointment',
        fileRef: 'a.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 10, 1),
        followUpDate: DateTime(2026, 10, 12),
        followUpTime: '10:30',
        doctor: 'Dr. Test Kumar',
      ),
    ]);
    final medicines = FakeMedicinesRepository();
    final scheduler = FakeReminderScheduler();
    final sync = ReminderSync(
      medicines: medicines,
      documents: docs,
      scheduler: scheduler,
      settings: ReminderSettings(MemorySecretStore()),
      debounce: const Duration(milliseconds: 1),
    )..start();
    addTearDown(() => unawaited(sync.dispose()));
    await medicines.addReminder(ReminderDraft(
      kind: ReminderKind.followUp,
      title: 'Doctor visit',
      dueAt: DateTime(2026, 10, 11, 9),
      documentId: 7,
    ));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(scheduler.lastVisits.keys, [7]);
    expect(scheduler.lastVisits[7]!.time, '10:30');
    expect(scheduler.lastVisits[7]!.date, DateTime(2026, 10, 12));
  });
}
