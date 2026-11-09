import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/medicines/application/dose_actions.dart';
import 'package:medrecords/features/medicines/application/reminder_scheduler.dart';
import 'package:medrecords/features/medicines/data/drift_dose_log_repository.dart';
import 'package:medrecords/features/medicines/data/drift_medicines_repository.dart';
import 'package:medrecords/features/medicines/data/local_notifications_gateway.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';

import '../../helpers/fake_medicines.dart';
import '../../helpers/memory_secret_store.dart';
import '../../helpers/test_clock.dart';
import 'reminder_scheduler_test.dart' show FakeGateway;

/// Synthetic data only. "Today" is pinned to 2026-10-02 09:00.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('DriftDoseLogRepository', () {
    late AppDatabase db;
    late DriftMedicinesRepository medicines;
    late DriftDoseLogRepository log;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      medicines = DriftMedicinesRepository(db);
      log = DriftDoseLogRepository(db);
    });
    tearDown(() => db.close());

    test('Taken, then a second mark replaces it, Undo removes it; the person is copied from the plan', () async {
      final asha = await DriftPersonRepository(db).add(name: 'Synthetic Asha');
      final plan = await medicines.addPlan(MedicationPlanDraft(
        medicineName: 'Synthetic tablet',
        personId: asha.id,
        startDate: DateTime(2026, 10, 1),
        times: const [DoseTime(8, 0)],
      ));
      expect(plan.doseLogFrom, DateTime(2026, 10, 2, 9), reason: 'doses count from when the plan was added');
      final at = DateTime(2026, 10, 2, 8);
      final range = log.watchBetween(DateTime(2026, 10, 2), DateTime(2026, 10, 3));

      await log.record(planId: plan.id, scheduledAt: at, status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 8, 5));
      var rows = await range.first;
      expect(rows.single.status, DoseStatus.taken);
      expect(rows.single.actedAt, DateTime(2026, 10, 2, 8, 5));
      expect(rows.single.personId, asha.id);

      await log.record(planId: plan.id, scheduledAt: at, status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 9));
      rows = await log.watchBetween(DateTime(2026, 10, 2), DateTime(2026, 10, 3)).first;
      expect(rows.single.actedAt, DateTime(2026, 10, 2, 9), reason: 'one row per plan and time');

      await log.undo(planId: plan.id, scheduledAt: at);
      expect(await log.watchBetween(DateTime(2026, 10, 2), DateTime(2026, 10, 3)).first, isEmpty);
    });

    test('deleting the plan deletes its dose history; a deleted plan is ignored', () async {
      final plan = await medicines.addPlan(MedicationPlanDraft(
        medicineName: 'Synthetic tablet',
        startDate: DateTime(2026, 10, 1),
        times: const [DoseTime(8, 0)],
      ));
      await log.record(
          planId: plan.id, scheduledAt: DateTime(2026, 10, 2, 8), status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 8));
      await medicines.deletePlan(plan.id);
      expect(await log.watchBetween(DateTime(2026, 1, 1), DateTime(2027, 1, 1)).first, isEmpty);
      await log.record(
          planId: plan.id, scheduledAt: DateTime(2026, 10, 2, 8), status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 8));
      expect(await log.watchBetween(DateTime(2026, 1, 1), DateTime(2027, 1, 1)).first, isEmpty);
    });

    test('resuming a paused plan counts doses from the resume time', () async {
      final plan = await medicines.addPlan(MedicationPlanDraft(
        medicineName: 'Synthetic tablet',
        startDate: DateTime(2026, 9, 1),
        times: const [DoseTime(8, 0)],
      ));
      await medicines.setPlanActive(plan.id, false);
      setTestToday(DateTime(2026, 10, 5, 7));
      await medicines.setPlanActive(plan.id, true);
      final resumed = (await medicines.watchPlans().first).single;
      expect(resumed.doseLogFrom, DateTime(2026, 10, 5, 7));
      expect(resumed.active, isTrue);
    });
  });

  group('notification actions', () {
    test('foreground Taken is recorded at once; an old Skip tap is ignored; tapping the notification opens Today', () async {
      final log = FakeDoseLogRepository();
      final handler = DoseActionHandler(
        log: log,
        pending: PendingDoseActionStore(MemorySecretStore()),
        clock: () => DateTime(2026, 10, 2, 8, 10),
      );
      await handler.handle(actionId: DoseNotificationActions.taken, payload: 'dose:7:08:00');
      expect(log.entries.single.planId, 7);
      expect(log.entries.single.scheduledAt, DateTime(2026, 10, 2, 8));
      expect(log.entries.single.status, DoseStatus.taken);
      expect(log.entries.single.actedAt, DateTime(2026, 10, 2, 8, 10));

      // "dose_skip" from a notification shown by an older version: nothing
      // is written; the dose becomes missed on its own after the grace window.
      await handler.handle(actionId: 'dose_skip', payload: 'dose:7:21:00:2026-10-01');
      expect(log.entries, hasLength(1));

      var opened = 0;
      handler.openTodayRequests.addListener(() => opened++);
      await handler.handle(payload: 'dose:7:08:00');
      await handler.handle(actionId: null, payload: null);
      expect(opened, 2);
      expect(log.entries, hasLength(1), reason: 'a tap on the notification body records nothing');

      await handler.handle(actionId: DoseNotificationActions.taken, payload: 'not a dose');
      expect(log.entries, hasLength(1));
    });

    test('background taps are stored without names and replayed once when the app opens', () async {
      final secrets = MemorySecretStore();
      final store = PendingDoseActionStore(secrets);
      await store.add(PendingDoseAction(
        payload: 'dose:3:08:00',
        status: DoseStatus.taken,
        actedAt: DateTime(2026, 10, 2, 8, 2),
      ));
      await store.add(PendingDoseAction(
        payload: 'dose:3:21:00',
        status: DoseStatus.taken,
        actedAt: DateTime(2026, 10, 3, 0, 15), // after midnight: yesterday's 21:00
      ));
      expect(secrets.values[PendingDoseActionStore.key], isNot(contains('Synthetic')));

      final log = FakeDoseLogRepository();
      final handler = DoseActionHandler(log: log, pending: store);
      await Future.wait([handler.replayPending(), handler.replayPending()]);
      expect(log.entries.map((e) => (e.planId, e.scheduledAt, e.status)), [
        (3, DateTime(2026, 10, 2, 8), DoseStatus.taken),
        (3, DateTime(2026, 10, 2, 21), DoseStatus.taken),
      ]);
      expect(secrets.values.containsKey(PendingDoseActionStore.key), isFalse);
      await handler.replayPending();
      expect(log.entries, hasLength(2), reason: 'applied once');
    });

    test('background handler: stores with the real key and format, the app replays it', () async {
      final secrets = MemorySecretStore();
      var woken = 0;
      Future<bool> tap(String? action, String? payload) => storeBackgroundDoseAction(
            PendingDoseActionStore(secrets),
            actionId: action,
            payload: payload,
            actedAt: DateTime(2026, 10, 2, 9, 21),
            notifyApp: () => woken++,
          );

      expect(await tap(DoseNotificationActions.taken, 'dose:5:09:20:2026-10-02'), isTrue);
      expect(await tap('dose_skip', 'dose:6:08:00'), isFalse, reason: 'Skip no longer exists');
      expect(await tap(null, 'dose:5:09:20'), isFalse, reason: 'body tap opens the app instead');
      expect(await tap('other', 'dose:5:09:20'), isFalse);
      expect(await tap(DoseNotificationActions.taken, null), isFalse);
      expect(await tap(DoseNotificationActions.taken, 'reminder:3'), isFalse, reason: 'not a dose payload');
      expect(woken, 1);
      expect(secrets.values.keys, [PendingDoseActionStore.key]);

      final log = FakeDoseLogRepository();
      await DoseActionHandler(log: log, pending: PendingDoseActionStore(secrets)).replayPending();
      expect(log.entries.map((e) => (e.planId, e.scheduledAt, e.status, e.actedAt)), [
        (5, DateTime(2026, 10, 2, 9, 20), DoseStatus.taken, DateTime(2026, 10, 2, 9, 21)),
      ]);
      expect(secrets.values, isEmpty);
    });

    test('a Skip tap stored by an older version is dropped on replay, never written', () async {
      final secrets = MemorySecretStore();
      secrets.values[PendingDoseActionStore.key] = jsonEncode([
        {'p': 'dose:4:08:00', 's': 'skipped', 'a': DateTime(2026, 10, 2, 8, 1).millisecondsSinceEpoch},
        {'p': 'dose:4:20:00', 's': 'taken', 'a': DateTime(2026, 10, 2, 20, 1).millisecondsSinceEpoch},
      ]);
      final log = FakeDoseLogRepository();
      await DoseActionHandler(log: log, pending: PendingDoseActionStore(secrets)).replayPending();
      expect(log.entries.map((e) => (e.scheduledAt, e.status)), [(DateTime(2026, 10, 2, 20), DoseStatus.taken)]);
    });

    test('a running app applies a background tap as soon as it is stored', () async {
      final secrets = MemorySecretStore();
      final log = FakeDoseLogRepository();
      final handler = DoseActionHandler(log: log, pending: PendingDoseActionStore(secrets))..listenForBackgroundTaps();
      addTearDown(handler.dispose);

      // Default notifyApp: the real IsolateNameServer lookup.
      await storeBackgroundDoseAction(
        PendingDoseActionStore(secrets),
        actionId: DoseNotificationActions.taken,
        payload: 'dose:5:09:20',
        actedAt: DateTime(2026, 10, 2, 9, 21),
      );
      for (var i = 0; i < 20 && log.entries.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(log.entries.single.status, DoseStatus.taken);
      expect(log.entries.single.scheduledAt, DateTime(2026, 10, 2, 9, 20));
    });

    test('a tap stored while a replay is running is applied by that replay', () async {
      final secrets = MemorySecretStore();
      final store = PendingDoseActionStore(secrets);
      await store.add(PendingDoseAction(payload: 'dose:1:08:00', status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 8)));
      final log = _HookedDoseLog();
      final handler = DoseActionHandler(log: log, pending: store);
      log.onRecord = () async {
        log.onRecord = null;
        await store.add(PendingDoseAction(payload: 'dose:2:08:00', status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 8)));
        unawaited(handler.replayPending()); // what the wake-up message does
      };
      await handler.replayPending();
      expect(log.entries.map((e) => e.planId), [1, 2]);
    });

    test('the only dose button is Taken (no Skip); it removes the notification and does not open the app', () {
      final actions = LocalNotificationsGateway.doseActions;
      expect(actions.map((a) => a.id), [DoseNotificationActions.taken]);
      expect(actions.map((a) => a.title), ['Taken']);
      for (final a in actions) {
        expect(a.cancelNotification, isTrue);
        expect(a.showsUserInterface, isFalse);
      }
    });

    test('AndroidManifest declares the receiver the action buttons need', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver"'));
      expect(manifest, contains('android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"'));
    });

    test('a damaged pending store is ignored', () async {
      final secrets = MemorySecretStore()..values[PendingDoseActionStore.key] = '{not json';
      final log = FakeDoseLogRepository();
      await DoseActionHandler(log: log, pending: PendingDoseActionStore(secrets)).replayPending();
      expect(log.entries, isEmpty);
    });
  });

  group('alarm mode in the scheduler', () {
    test('only dose notifications ring as alarms, and only in alarm mode', () async {
      final gateway = FakeGateway();
      final scheduler = NotificationReminderScheduler(gateway, clock: () => DateTime(2026, 10, 2, 7));
      final plan = MedicationPlan(
        id: 1,
        medicineName: 'Synthetic tablet',
        startDate: DateTime(2026, 10, 1),
        times: const [DoseTime(8, 0)],
        createdAt: DateTime(2026, 10, 1),
      );
      await scheduler.reschedule(plans: [plan], reminders: const [], showNames: false);
      expect(gateway.scheduled, isNotEmpty);
      expect(gateway.alarms, isEmpty);
      await scheduler.reschedule(plans: [plan], reminders: const [], showNames: false, alarmMode: true);
      expect(gateway.alarms, gateway.scheduled.keys.toSet());
      expect(gateway.fullScreenRequests, 0, reason: 'never asked while rescheduling');
      expect(await scheduler.requestAlarmPermission(), isTrue);
      expect(gateway.fullScreenRequests, 1);
    });
  });
}

class _HookedDoseLog extends FakeDoseLogRepository {
  Future<void> Function()? onRecord;

  @override
  Future<void> record({
    required int planId,
    required DateTime scheduledAt,
    required DoseStatus status,
    required DateTime actedAt,
  }) async {
    await super.record(planId: planId, scheduledAt: scheduledAt, status: status, actedAt: actedAt);
    await onRecord?.call();
  }
}
