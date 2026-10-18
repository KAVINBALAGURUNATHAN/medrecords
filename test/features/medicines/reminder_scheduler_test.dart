import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/medicines/application/reminder_scheduler.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';

/// Records what would be scheduled on the phone.
class FakeGateway implements NotificationGateway {
  final scheduled = <int, PlannedNotification>{};
  final cancelled = <int>[];
  final alarms = <int>{};
  int inits = 0;
  int fullScreenRequests = 0;
  bool allow = true;

  @override
  Future<void> initialize() async => inits++;
  @override
  Future<Set<int>> pendingIds() async => scheduled.keys.toSet();
  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> schedule(PlannedNotification n, {bool alarm = false}) async {
    scheduled[n.id] = n;
    if (alarm) {
      alarms.add(n.id);
    } else {
      alarms.remove(n.id);
    }
  }

  final shown = <PlannedNotification>[];

  @override
  Future<void> show(PlannedNotification n) async => shown.add(n);

  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<bool> requestFullScreenPermission() async {
    fullScreenRequests++;
    return allow;
  }
}

final now = DateTime(2026, 10, 5, 10, 0);

MedicationPlan plan({
  int id = 1,
  List<DoseTime> times = const [DoseTime(8, 0), DoseTime(21, 0)],
  DateTime? start,
  DateTime? end,
  bool asNeeded = false,
  bool active = true,
  String? dosage = '1 tablet',
  int? documentId,
}) =>
    MedicationPlan(
      id: id,
      medicineName: 'Metformin 500 mg',
      dosage: dosage,
      startDate: start ?? DateTime(2026, 10, 1),
      endDate: end,
      times: times,
      asNeeded: asNeeded,
      active: active,
      documentId: documentId,
      createdAt: DateTime(2026, 10, 1),
    );

List<PlannedNotification> run(List<MedicationPlan> plans, {List<Reminder> reminders = const [], bool showNames = false}) =>
    NotificationPlanner.plan(plans: plans, reminders: reminders, now: now, showNames: showNames);

void main() {
  test('plan with an end date: one per time per remaining day, none after the end', () {
    final out = run([plan(end: DateTime(2026, 10, 7))]);
    // 5 Oct: 08:00 has passed -> 21:00 only; 6 and 7 Oct: both.
    expect(out.map((n) => n.at), [
      DateTime(2026, 10, 5, 21),
      DateTime(2026, 10, 6, 8),
      DateTime(2026, 10, 6, 21),
      DateTime(2026, 10, 7, 8),
      DateTime(2026, 10, 7, 21),
    ]);
    expect(out.every((n) => !n.daily), isTrue);
    expect(out.map((n) => n.id).toSet().length, 5, reason: 'unique ids');
  });

  test('long course is limited to the scheduling window', () {
    final out = run([plan(times: const [DoseTime(9, 0)], end: DateTime(2027, 1, 1))]);
    expect(out.length, NotificationPlanner.windowDays - 1, reason: 'today 09:00 has passed');
    expect(out.last.at, DateTime(2026, 10, 5 + NotificationPlanner.windowDays - 1, 9));
  });

  test('no end date: one daily repeat per time, first occurrence in the future', () {
    final out = run([plan(id: 7)]);
    expect(out.map((n) => (n.id, n.at, n.daily)), [
      (NotificationIds.planDaily(7, 1), DateTime(2026, 10, 5, 21), true),
      (NotificationIds.planDaily(7, 0), DateTime(2026, 10, 6, 8), true),
    ]);
  });

  test('future start date starts then', () {
    final out = run([plan(start: DateTime(2026, 10, 10), times: const [DoseTime(8, 0)])]);
    expect(out.single.at, DateTime(2026, 10, 10, 8));
  });

  test('paused, finished, as-needed or timeless plans get nothing', () {
    expect(run([plan(active: false)]), isEmpty);
    expect(run([plan(end: DateTime(2026, 10, 4))]), isEmpty);
    expect(run([plan(active: false, end: DateTime(2026, 10, 5))]), isEmpty);
    expect(run([plan(asNeeded: true)]), isEmpty);
    expect(run([plan(times: const [])]), isEmpty);
  });

  test('ids are stable for the same plan, slot and day', () {
    final a = run([plan(end: DateTime(2026, 10, 7))]).map((n) => n.id).toList();
    final b = run([plan(end: DateTime(2026, 10, 7))]).map((n) => n.id).toList();
    expect(a, b);
    expect(NotificationIds.planOnDay(1, 0, DateTime(2026, 10, 6)), isNot(NotificationIds.planOnDay(1, 0, DateTime(2026, 10, 7))));
    expect(NotificationIds.planOnDay(1, 0, DateTime(2026, 10, 6)), isNot(NotificationIds.planOnDay(2, 0, DateTime(2026, 10, 6))));
  });

  test('one-off reminders: notify on, not done, in the future', () {
    Reminder r(int id, DateTime due, {bool notify = true, bool done = false}) => Reminder(
        id: id, kind: ReminderKind.followUp, title: 'Follow-up visit', dueAt: due, notify: notify, done: done, createdAt: now);
    final out = run(const [], reminders: [
      r(1, DateTime(2026, 10, 20, 9)),
      r(2, DateTime(2026, 10, 1, 9)),
      r(3, DateTime(2026, 10, 20, 9), notify: false),
      r(4, DateTime(2026, 10, 20, 9), done: true),
    ]);
    expect(out.map((n) => n.id), [NotificationIds.reminder(1)]);
    expect(out.single.title, NotificationText.reminderTitle);
    expect(out.single.body, NotificationText.hiddenReminderBody);
  });

  group('notification text', () {
    test('hides the medicine name by default', () {
      final n = run([plan()]).first;
      expect(n.title, 'Medicine reminder · 9:00 PM', reason: 'the exact time, nothing medical');
      expect(n.body, 'Time for a medicine. Open the app to see which.');
      expect(n.body.contains('Metformin'), isFalse);
    });

    test('names the medicine and prescription only when enabled', () {
      final out = NotificationPlanner.plan(
        plans: [plan(documentId: 3)],
        reminders: const [],
        now: now,
        showNames: true,
        sources: {3: PrescriptionSource(doctor: 'Dr X', date: DateTime(2025, 5, 16))},
      );
      expect(out.first.body, 'Reminder: Metformin 500 mg, 1 tablet (as prescribed by Dr X on 16 May 2025)');
      expect(out.first.title, 'Medicine reminder · 9:00 PM');
    });
  });

  test('scheduler cancels what is no longer wanted and schedules the rest', () async {
    final gateway = FakeGateway();
    final scheduler = NotificationReminderScheduler(gateway, clock: () => now);
    await scheduler.reschedule(plans: [plan(id: 1), plan(id: 2)], reminders: const [], showNames: false);
    expect(gateway.inits, 1);
    expect(gateway.scheduled.length, 4);

    await scheduler.reschedule(plans: [plan(id: 2)], reminders: const [], showNames: false);
    expect(gateway.inits, 1, reason: 'initialised once');
    expect(gateway.scheduled.keys.toSet(), {NotificationIds.planDaily(2, 0), NotificationIds.planDaily(2, 1)});
    expect(gateway.cancelled.toSet(), {NotificationIds.planDaily(1, 0), NotificationIds.planDaily(1, 1)});
    expect(await scheduler.requestPermission(), isTrue);
  });
}
