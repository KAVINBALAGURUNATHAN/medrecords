import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/application/reminder_sync.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';

import '../../helpers/fake_medicines.dart';
import '../../helpers/memory_secret_store.dart';
import '../../widget/ui_flow_test.dart' show FakeRepository;
import 'dose_log_test.dart' show plan;

/// Synthetic plans only. "Now" is Friday 2 October 2026, 09:00.
void main() {
  final now = DateTime(2026, 10, 2, 9);
  final p = plan(id: 1, times: const [DoseTime(8, 0), DoseTime(14, 0)]);

  PlannedNotification? nudge(List<PlannedNotification> list) =>
      list.where((n) => n.id == NotificationIds.missedNudge).firstOrNull;

  test('off by default: no end-of-day notification', () {
    final list = NotificationPlanner.plan(plans: [p], reminders: const [], now: now, showNames: false);
    expect(nudge(list), isNull);
  });

  test('on: one notification at 9 PM today with the count only', () {
    final list = NotificationPlanner.plan(
      plans: [p],
      reminders: const [],
      now: now,
      showNames: false,
      missedNudge: true,
    );
    final n = nudge(list)!;
    expect(n.at, DateTime(2026, 10, 2, 21));
    expect(n.daily, isFalse);
    expect(n.isDose, isFalse);
    expect(n.title, 'Missed doses today');
    expect(n.body, '2 doses today were not marked as taken. Open the app to see which.');
    expect(n.body, isNot(contains('Synthetic')));
  });

  test('medicine names only when "show names" is on', () {
    final n = nudge(NotificationPlanner.plan(
      plans: [p],
      reminders: const [],
      now: now,
      showNames: true,
      missedNudge: true,
      markedDoses: {(1, DateTime(2026, 10, 2, 14))},
    ))!;
    expect(n.body, '1 dose today was not marked as taken: Synthetic tablet 5 mg.');
  });

  test('nothing when every dose of the day is marked, or after 9 PM', () {
    final allMarked = NotificationPlanner.plan(
      plans: [p],
      reminders: const [],
      now: now,
      showNames: false,
      missedNudge: true,
      markedDoses: {(1, DateTime(2026, 10, 2, 8)), (1, DateTime(2026, 10, 2, 14))},
    );
    expect(nudge(allMarked), isNull);
    final late = NotificationPlanner.plan(
      plans: [p],
      reminders: const [],
      now: DateTime(2026, 10, 2, 21, 30),
      showNames: false,
      missedNudge: true,
    );
    expect(nudge(late), isNull);
  });

  test('the id is above every medicine plan id and fits a 32-bit notification id', () {
    final maxPlan = NotificationIds.planOnDay(NotificationPlanner.maxPlanId, 98, DateTime(2026, 10, 2));
    expect(NotificationIds.missedNudge, greaterThan(maxPlan));
    expect(NotificationIds.missedNudge, lessThan(2147483647));
  });

  test('the setting is off by default, saved, and passed to the scheduler when on', () async {
    final store = MemorySecretStore();
    final settings = ReminderSettings(store);
    await settings.load();
    expect(settings.missedNudge, isFalse);

    final scheduler = FakeReminderScheduler();
    final sync = ReminderSync(
      medicines: FakeMedicinesRepository(),
      documents: FakeRepository([]),
      scheduler: scheduler,
      settings: settings,
      doseLog: FakeDoseLogRepository(),
      debounce: const Duration(milliseconds: 1),
    )..start();
    addTearDown(() => unawaited(sync.dispose()));
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
    await settle();
    expect(scheduler.lastMissedNudge, isFalse);

    await settings.setMissedNudge(true);
    await settle();
    expect(scheduler.lastMissedNudge, isTrue);
    expect(await store.read('reminders.missed_nudge'), 'true');
    final reloaded = ReminderSettings(store);
    await reloaded.load();
    expect(reloaded.missedNudge, isTrue);
  });
}
