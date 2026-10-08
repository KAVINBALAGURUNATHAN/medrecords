import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/application/reminder_sync.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';

import '../../helpers/fake_medicines.dart';
import '../../helpers/memory_secret_store.dart';
import '../../widget/ui_flow_test.dart' show FakeRepository;

void main() {
  test('reschedules on start, after changes and when the setting changes', () async {
    final medicines = FakeMedicinesRepository();
    final scheduler = FakeReminderScheduler();
    final settings = ReminderSettings(MemorySecretStore());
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
    expect(scheduler.reschedules, 1, reason: 'app start');

    await medicines.addPlan(MedicationPlanDraft(medicineName: 'Test tablet', startDate: DateTime(2026, 10, 1)));
    await settle();
    expect(scheduler.reschedules, 2);

    await medicines.addReminder(ReminderDraft(kind: ReminderKind.custom, title: 'Test', dueAt: DateTime(2027, 1, 1, 9)));
    await settle();
    expect(scheduler.reschedules, 3);

    await settings.setShowNames(true);
    await settle();
    expect(scheduler.reschedules, 4);
  });

  test('marking a dose and turning on alarm mode reschedule; marked doses are passed on', () async {
    final medicines = FakeMedicinesRepository();
    final doses = FakeDoseLogRepository();
    final scheduler = FakeReminderScheduler();
    final settings = ReminderSettings(MemorySecretStore());
    final sync = ReminderSync(
      medicines: medicines,
      documents: FakeRepository([]),
      scheduler: scheduler,
      settings: settings,
      doseLog: doses,
      debounce: const Duration(milliseconds: 1),
    )..start();
    addTearDown(() => unawaited(sync.dispose()));
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

    await settle();
    expect(scheduler.reschedules, 1);
    expect(scheduler.lastAlarmMode, isFalse);

    await doses.record(
      planId: 1,
      scheduledAt: DateTime(2026, 10, 2, 21),
      status: DoseStatus.taken,
      actedAt: DateTime(2026, 10, 2, 20, 50),
    );
    await settle();
    expect(scheduler.reschedules, 2);
    expect(scheduler.lastMarkedDoses, {(1, DateTime(2026, 10, 2, 21))});

    await settings.setAlarmMode(true);
    await settle();
    expect(scheduler.reschedules, 3);
    expect(scheduler.lastAlarmMode, isTrue);
    expect(scheduler.alarmPermissionRequests, 0, reason: 'the permission is asked by the settings screen only');
  });
}
