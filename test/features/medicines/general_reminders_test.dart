import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/medicines/application/dose_actions.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/application/reminder_sync.dart';
import 'package:medrecords/features/medicines/data/drift_medicines_repository.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/records/data/drift_hospital_repository.dart';
import 'package:medrecords/l10n/app_localizations_en.dart';

import '../../helpers/fake_medicines.dart';
import '../../helpers/memory_secret_store.dart';
import '../../widget/ui_flow_test.dart' show FakeRepository;

/// General (non-medicine) reminders. Synthetic data only.
void main() {
  final now = DateTime(2026, 10, 19, 10, 0);
  final l = AppLocalizationsEn();

  Reminder reminder({
    int id = 1,
    DateTime? dueAt,
    bool hasTime = true,
    bool notify = true,
    bool done = false,
    DateTime? snoozedUntil,
    ReminderKind kind = ReminderKind.custom,
    int? personId,
  }) =>
      Reminder(
        id: id,
        kind: kind,
        title: 'Synthetic reminder',
        dueAt: dueAt ?? DateTime(2026, 10, 20, 9),
        createdAt: DateTime(2026, 10, 1),
        hasTime: hasTime,
        notify: notify,
        done: done,
        snoozedUntil: snoozedUntil,
        personId: personId,
      );

  List<PlannedNotification> plan(List<Reminder> reminders, {DoseTime? untimed, List<MedicationPlan> plans = const []}) =>
      NotificationPlanner.plan(
        plans: plans,
        reminders: reminders,
        now: now,
        showNames: false,
        untimedAlertTime: untimed,
      );

  group('persistence (drift)', () {
    late AppDatabase db;
    late DriftMedicinesRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftMedicinesRepository(db);
    });
    tearDown(() => db.close());

    test('creates a reminder with every new field; untimed keeps only the date', () async {
      final person = await DriftPersonRepository(db).add(name: 'Synthetic Asha');
      final hospital = await DriftHospitalRepository(db).findOrCreate('Synthetic Clinic');
      final r = await repo.addReminder(ReminderDraft(
        kind: ReminderKind.document,
        title: '  Collect scan report  ',
        description: '  Bring the receipt  ',
        dueAt: DateTime(2026, 10, 25, 14, 30),
        hasTime: false,
        personId: person.id,
        hospitalId: hospital.id,
      ));
      expect(r.kind, ReminderKind.document);
      expect(r.title, 'Collect scan report');
      expect(r.description, 'Bring the receipt');
      expect(r.hasTime, isFalse);
      expect(r.dueAt, DateTime(2026, 10, 25));
      expect(r.personId, person.id);
      expect(r.hospitalId, hospital.id);
      expect(r.snoozedUntil, isNull);
      final listed = await repo.watchReminders().first;
      expect(listed.single.kind.dbValue, 'document');
    });

    test('a blank description is stored as empty; too long values are refused', () async {
      final r = await repo.addReminder(
        ReminderDraft(kind: ReminderKind.custom, title: 'Test', description: '   ', dueAt: DateTime(2026, 11, 1, 9)),
      );
      expect(r.description, isNull);
      expect(
        () => repo.addReminder(ReminderDraft(kind: ReminderKind.custom, title: 'x' * 201, dueAt: DateTime(2026, 11, 1))),
        throwsArgumentError,
      );
      expect(
        () => repo.addReminder(
          ReminderDraft(kind: ReminderKind.custom, title: 'Test', description: 'x' * 1001, dueAt: DateTime(2026, 11, 1)),
        ),
        throwsArgumentError,
      );
    });

    test('snooze keeps the due date; editing the due time or completing clears it', () async {
      final r = await repo.addReminder(
        ReminderDraft(kind: ReminderKind.repeatTest, title: 'Repeat test', dueAt: DateTime(2026, 11, 1, 9)),
      );
      final until = DateTime(2026, 11, 1, 10);
      await repo.snoozeReminder(r.id, until);
      var saved = (await repo.watchReminders().first).single;
      expect(saved.snoozedUntil, until);
      expect(saved.dueAt, DateTime(2026, 11, 1, 9));

      // Changing only the title keeps the snooze.
      await repo.updateReminder(r.id, ReminderDraft(kind: saved.kind, title: 'Repeat HbA1c', dueAt: saved.dueAt));
      saved = (await repo.watchReminders().first).single;
      expect(saved.title, 'Repeat HbA1c');
      expect(saved.snoozedUntil, until);

      // A new due time clears it.
      await repo.updateReminder(r.id, ReminderDraft(kind: saved.kind, title: saved.title, dueAt: DateTime(2026, 11, 2, 9)));
      saved = (await repo.watchReminders().first).single;
      expect(saved.snoozedUntil, isNull);

      await repo.snoozeReminder(r.id, until);
      await repo.setReminderDone(r.id, true);
      saved = (await repo.watchReminders().first).single;
      expect(saved.done, isTrue);
      expect(saved.snoozedUntil, isNull);

      // A completed reminder is not snoozed.
      await repo.snoozeReminder(r.id, until);
      expect((await repo.watchReminders().first).single.snoozedUntil, isNull);
    });

    test('completing from the edit form clears the snooze', () async {
      final r = await repo.addReminder(ReminderDraft(kind: ReminderKind.custom, title: 'Test', dueAt: DateTime(2026, 11, 1, 9)));
      await repo.snoozeReminder(r.id, DateTime(2026, 11, 1, 10));
      final d = r.toDraft();
      await repo.updateReminder(
        r.id,
        ReminderDraft(kind: d.kind, title: d.title, dueAt: d.dueAt, notify: d.notify, done: true),
      );
      final saved = (await repo.watchReminders().first).single;
      expect(saved.done, isTrue);
      expect(saved.snoozedUntil, isNull);
    });
  });

  group('validation', () {
    ReminderFormErrors check({
      String title = 'Test',
      String description = '',
      DateTime? date,
      DoseTime? time,
      bool checkPast = true,
    }) =>
        validateReminder(
          title: title,
          description: description,
          date: date,
          time: time,
          now: now,
          checkPast: checkPast,
          l: l,
        );

    test('title is required and at most 200 characters; description at most 1000', () {
      expect(check(title: '   ', date: DateTime(2026, 10, 20)).title, l.medReminderTitleMissing);
      expect(check(title: 'x' * 201, date: DateTime(2026, 10, 20)).title, l.medReminderTooLong(200));
      expect(check(title: ' ${'x' * 200} ', date: DateTime(2026, 10, 20)).title, isNull);
      expect(check(description: 'x' * 1001, date: DateTime(2026, 10, 20)).description, l.medReminderTooLong(1000));
      expect(check(date: DateTime(2026, 10, 20)).isEmpty, isTrue);
    });

    test('due date is required and not in the past; untimed may be today', () {
      expect(check().due, l.medReminderDateMissing);
      expect(check(date: DateTime(2026, 10, 19)).due, isNull, reason: 'today without a time');
      expect(check(date: DateTime(2026, 10, 18)).due, l.medReminderPastDateError);
      expect(check(date: DateTime(2026, 10, 19), time: const DoseTime(9, 0)).due, l.medReminderPastError);
      expect(check(date: DateTime(2026, 10, 19), time: const DoseTime(10, 30)).due, isNull);
      expect(check(date: DateTime(2026, 10, 18), time: const DoseTime(9, 0), checkPast: false).due, isNull);
    });
  });

  group('notification planning', () {
    test('timed reminders notify at their time with a snooze payload', () {
      final n = plan([reminder()]).single;
      expect(n.at, DateTime(2026, 10, 20, 9));
      expect(n.id, NotificationIds.reminder(1));
      expect(n.payload, 'reminder:1');
      expect(n.isReminder, isTrue);
      expect(n.isDose, isFalse);
    });

    test('untimed reminders notify only once the alert-time setting is chosen', () {
      final r = reminder(dueAt: DateTime(2026, 10, 20), hasTime: false);
      expect(plan([r]), isEmpty, reason: 'no default time is invented');
      expect(plan([r], untimed: const DoseTime(8, 15)).single.at, DateTime(2026, 10, 20, 8, 15));
      // Due today, alert time already passed: nothing.
      final today = reminder(dueAt: DateTime(2026, 10, 19), hasTime: false);
      expect(plan([today], untimed: const DoseTime(8, 0)), isEmpty);
      expect(plan([today], untimed: const DoseTime(18, 0)).single.at, DateTime(2026, 10, 19, 18));
    });

    test('a snooze wins over the due time, even for an untimed reminder without the setting', () {
      final overdue = reminder(dueAt: DateTime(2026, 10, 19, 9), snoozedUntil: DateTime(2026, 10, 19, 11));
      expect(plan([overdue]).single.at, DateTime(2026, 10, 19, 11));
      final untimed = reminder(dueAt: DateTime(2026, 10, 19), hasTime: false, snoozedUntil: DateTime(2026, 10, 20, 7));
      expect(plan([untimed]).single.at, DateTime(2026, 10, 20, 7));
      final expired = reminder(dueAt: DateTime(2026, 10, 19, 9), snoozedUntil: DateTime(2026, 10, 19, 9, 30));
      expect(plan([expired]), isEmpty);
    });

    test('done, notification off or past reminders are not scheduled (cancelled)', () {
      expect(plan([reminder(done: true)]), isEmpty);
      expect(plan([reminder(notify: false)]), isEmpty);
      expect(plan([reminder(dueAt: DateTime(2026, 10, 19, 9))]), isEmpty);
    });

    test('follow-up wording still uses the visit for appointment reminders', () {
      final r = reminder(kind: ReminderKind.followUp).copyWithDocument(7);
      final n = NotificationPlanner.plan(
        plans: const [],
        reminders: [r],
        now: now,
        showNames: false,
        visits: {7: VisitSource(date: DateTime(2026, 10, 21), time: '10:30')},
      ).single;
      expect(n.body, NotificationText.visitBody(VisitSource(date: DateTime(2026, 10, 21), time: '10:30'), n.at, showNames: false));
    });

    test('medicine doses and appointments are planned exactly as before', () {
      final p = MedicationPlan(
        id: 3,
        medicineName: 'Test tablet',
        startDate: DateTime(2026, 10, 1),
        times: const [DoseTime(21, 0)],
        createdAt: DateTime(2026, 10, 1),
      );
      final appt = Appointment(
        id: 4,
        date: DateTime(2026, 10, 22),
        time: '10:00',
        reminderEnabled: true,
        reminderOffset: ReminderOffset.dayBefore,
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      );
      List<PlannedNotification> run(List<Reminder> reminders, DoseTime? untimed) => NotificationPlanner.plan(
            plans: [p],
            reminders: reminders,
            appointments: [appt],
            now: now,
            showNames: false,
            untimedAlertTime: untimed,
          ).where((n) => !n.isReminder).toList();
      final before = run(const [], null);
      final after = run([reminder(dueAt: DateTime(2026, 10, 20), hasTime: false)], const DoseTime(9, 0));
      expect(after.map((n) => (n.id, n.at, n.payload, n.daily, n.body)), before.map((n) => (n.id, n.at, n.payload, n.daily, n.body)));
      expect(before.where((n) => n.isDose).single.payload, 'dose:3:21:00');
      expect(before.where((n) => n.id == NotificationIds.appointment(4)), hasLength(1));
    });
  });

  group('snooze choices', () {
    test('tomorrow keeps the reminder time; untimed uses the setting or is not offered', () {
      expect(snoozeTomorrow(reminder(dueAt: DateTime(2026, 10, 19, 9, 45)), now, null), DateTime(2026, 10, 20, 9, 45));
      final untimed = reminder(dueAt: DateTime(2026, 10, 19), hasTime: false);
      expect(snoozeTomorrow(untimed, now, null), isNull);
      expect(snoozeTomorrow(untimed, now, const DoseTime(8, 0)), DateTime(2026, 10, 20, 8));
      expect(snoozeOneHour(now), DateTime(2026, 10, 19, 11));
    });
  });

  group('notification "Snooze 1 hour" action', () {
    test('stored in the background and applied when the app replays it', () async {
      final secrets = MemorySecretStore();
      final store = PendingDoseActionStore(secrets);
      final medicines = FakeMedicinesRepository(reminders: [reminder(id: 5)]);
      var woken = 0;
      final stored = await storeBackgroundDoseAction(
        store,
        actionId: ReminderNotificationActions.snooze,
        payload: ReminderPayload.encode(5),
        actedAt: DateTime(2026, 10, 20, 9, 2),
        notifyApp: () => woken++,
      );
      expect(stored, isTrue);
      expect(woken, 1);
      // Not a reminder payload: ignored.
      expect(
        await storeBackgroundDoseAction(store, actionId: ReminderNotificationActions.snooze, payload: 'dose:1:08:00', actedAt: now, notifyApp: () {}),
        isFalse,
      );
      final log = FakeDoseLogRepository();
      await DoseActionHandler(log: log, pending: store, reminders: medicines).replayPending();
      expect(medicines.reminders.single.snoozedUntil, DateTime(2026, 10, 20, 10, 2));
      expect(medicines.reminders.single.dueAt, DateTime(2026, 10, 20, 9), reason: 'due date unchanged');
      expect(log.entries, isEmpty, reason: 'the dose log is not touched');
      expect(await store.takeAll(), isEmpty);
    });

    test('in the running app it snoozes straight away; Taken still records the dose', () async {
      final medicines = FakeMedicinesRepository(reminders: [reminder(id: 6)]);
      final log = FakeDoseLogRepository();
      final handler = DoseActionHandler(
        log: log,
        pending: PendingDoseActionStore(MemorySecretStore()),
        reminders: medicines,
        clock: () => DateTime(2026, 10, 20, 9, 0),
      );
      addTearDown(handler.dispose);
      await handler.handle(actionId: ReminderNotificationActions.snooze, payload: 'reminder:6');
      expect(medicines.reminders.single.snoozedUntil, DateTime(2026, 10, 20, 10, 0));
      await handler.handle(actionId: DoseNotificationActions.taken, payload: 'dose:3:08:00:2026-10-20');
      expect(log.entries.single.status, DoseStatus.taken);
      expect(log.entries.single.scheduledAt, DateTime(2026, 10, 20, 8));
    });

    test('a stored snooze survives JSON and Taken / Skip entries keep their status', () {
      final snooze = PendingDoseAction.fromJson(
        PendingDoseAction.snooze(payload: 'reminder:2', actedAt: now).toJson(),
      )!;
      expect(snooze.isSnooze, isTrue);
      expect(snooze.payload, 'reminder:2');
      final taken = PendingDoseAction.fromJson(
        PendingDoseAction(payload: 'dose:1:08:00', status: DoseStatus.taken, actedAt: now).toJson(),
      )!;
      expect(taken.status, DoseStatus.taken);
      expect(taken.isSnooze, isFalse);
    });
  });

  group('alert time setting', () {
    test('empty by default, saved, cleared, and passed to the scheduler', () async {
      final secrets = MemorySecretStore();
      final settings = ReminderSettings(secrets);
      await settings.load();
      expect(settings.untimedAlertTime, isNull);

      final medicines = FakeMedicinesRepository();
      final scheduler = FakeReminderScheduler();
      final sync = ReminderSync(
        medicines: medicines,
        documents: FakeRepository([]),
        scheduler: scheduler,
        settings: settings,
        debounce: const Duration(milliseconds: 1),
      )..start();
      addTearDown(() => unawaited(sync.dispose()));
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
      await settle();
      final before = scheduler.reschedules;

      await settings.setUntimedAlertTime(const DoseTime(7, 30));
      await settle();
      expect(scheduler.reschedules, before + 1, reason: 'changing the setting reschedules');
      expect(scheduler.lastUntimedAlertTime, const DoseTime(7, 30));
      final reloaded = ReminderSettings(secrets);
      await reloaded.load();
      expect(reloaded.untimedAlertTime, const DoseTime(7, 30));

      await settings.setUntimedAlertTime(null);
      await settle();
      expect(scheduler.lastUntimedAlertTime, isNull);
      final cleared = ReminderSettings(secrets);
      await cleared.load();
      expect(cleared.untimedAlertTime, isNull);
    });

    test('create, snooze, complete and delete each reschedule', () async {
      final medicines = FakeMedicinesRepository();
      final scheduler = FakeReminderScheduler();
      final sync = ReminderSync(
        medicines: medicines,
        documents: FakeRepository([]),
        scheduler: scheduler,
        settings: ReminderSettings(MemorySecretStore()),
        debounce: const Duration(milliseconds: 1),
      )..start();
      addTearDown(() => unawaited(sync.dispose()));
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
      await settle();
      final r = await medicines.addReminder(ReminderDraft(kind: ReminderKind.custom, title: 'Test', dueAt: DateTime(2027, 1, 1, 9)));
      await settle();
      expect(scheduler.lastReminders.single.id, r.id);
      await medicines.snoozeReminder(r.id, DateTime(2027, 1, 1, 10));
      await settle();
      expect(scheduler.lastReminders.single.snoozedUntil, DateTime(2027, 1, 1, 10));
      await medicines.setReminderDone(r.id, true);
      await settle();
      expect(scheduler.lastReminders.single.done, isTrue);
      await medicines.deleteReminder(r.id);
      await settle();
      expect(scheduler.lastReminders, isEmpty);
    });
  });
}

extension on Reminder {
  Reminder copyWithDocument(int documentId) => Reminder(
        id: id,
        kind: kind,
        title: title,
        dueAt: dueAt,
        createdAt: createdAt,
        documentId: documentId,
      );
}
