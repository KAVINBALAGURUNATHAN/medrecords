import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';

import '../../helpers/test_clock.dart';

/// Synthetic plans only. "Today" is pinned to 2026-10-02 09:00.
MedicationPlan plan({
  int id = 1,
  List<DoseTime> times = const [DoseTime(8, 0), DoseTime(21, 0)],
  DateTime? start,
  DateTime? end,
  bool asNeeded = false,
  bool active = true,
  int? personId,
  DateTime? createdAt,
  DateTime? doseLogFrom,
}) =>
    MedicationPlan(
      id: id,
      medicineName: 'Synthetic tablet 5 mg',
      dosage: '1 tablet',
      personId: personId,
      startDate: start ?? DateTime(2026, 9, 1),
      endDate: end,
      times: times,
      asNeeded: asNeeded,
      active: active,
      createdAt: createdAt ?? DateTime(2026, 9, 1),
      doseLogFrom: doseLogFrom,
    );

DoseEntry entry(int planId, DateTime at, DoseStatus status, {DateTime? actedAt}) =>
    DoseEntry(id: at.millisecondsSinceEpoch, planId: planId, scheduledAt: at, status: status, actedAt: actedAt ?? at);

void main() {
  group('today\'s doses from plans', () {
    test('one dose per reminder time today, soonest first', () {
      final now = appNow();
      expect(now, DateTime(2026, 10, 2, 9));
      final doses = DoseSchedule.today([
        plan(id: 1),
        plan(id: 2, times: const [DoseTime(13, 30)]),
      ], const [], now);
      expect(doses.map((d) => (d.plan.id, d.scheduledAt)), [
        (1, DateTime(2026, 10, 2, 8)),
        (2, DateTime(2026, 10, 2, 13, 30)),
        (1, DateTime(2026, 10, 2, 21)),
      ]);
      expect(doses.map((d) => d.dayPart), [DayPart.morning, DayPart.afternoon, DayPart.night]);
    });

    test('paused, finished, as-needed, not started and ended plans give no doses today', () {
      final now = appNow();
      final doses = DoseSchedule.today([
        plan(id: 1, active: false), // paused
        plan(id: 2, end: DateTime(2026, 10, 2), active: false), // "Course finished" today
        plan(id: 3, end: DateTime(2026, 10, 1)), // course ended yesterday
        plan(id: 4, asNeeded: true, times: const []),
        plan(id: 5, start: DateTime(2026, 10, 3)), // starts tomorrow
        plan(id: 6, times: const []),
        plan(id: 7, end: DateTime(2026, 10, 2)), // last day of the course: still today
      ], const [], now);
      expect(doses.map((d) => d.plan.id).toSet(), {7});
    });

    test('doses before the plan was set up today are not listed', () {
      final doses = DoseSchedule.today([plan(createdAt: DateTime(2026, 10, 2, 8, 30))], const [], appNow());
      expect(doses.map((d) => d.scheduledAt), [DateTime(2026, 10, 2, 21)]);
    });

    test('a day-part boundary: 4:00 is morning, 12:00 afternoon, 17:00 evening, 21:00 and 3:00 night', () {
      expect([4, 11, 12, 16, 17, 20, 21, 3].map(DayPart.of), [
        DayPart.morning, DayPart.morning, DayPart.afternoon, DayPart.afternoon, //
        DayPart.evening, DayPart.evening, DayPart.night, DayPart.night,
      ]);
    });
  });

  group('dose state', () {
    test('taken as recorded (an old skipped row as missed); due until the 2-hour grace window has passed, then missed', () {
      setTestToday(DateTime(2026, 10, 2, 9, 59));
      final p = plan(times: const [DoseTime(8, 0)]);
      var dose = DoseSchedule.today([p], const [], appNow()).single;
      expect(dose.stateAt(appNow()), DoseState.due);
      expect(dose.stateAt(DateTime(2026, 10, 2, 10)), DoseState.missed);

      dose = DoseSchedule.today([p], [entry(1, DateTime(2026, 10, 2, 8), DoseStatus.taken)], appNow()).single;
      expect(dose.stateAt(DateTime(2026, 10, 2, 23)), DoseState.taken);
      // A row saved as 'skipped' by an older version reads as missed.
      dose = DoseSchedule.today([p], [entry(1, DateTime(2026, 10, 2, 8), DoseStatus.fromDb('skipped'))], appNow()).single;
      expect(dose.stateAt(DateTime(2026, 10, 2, 9)), DoseState.missed, reason: 'even within the grace window');
    });

    test('missed after the grace window with the pinned clock moved on', () {
      setTestToday(DateTime(2026, 10, 2, 22));
      final doses = DoseSchedule.today([plan()], const [], appNow());
      expect(doses.map((d) => d.stateAt(appNow())), [DoseState.missed, DoseState.due]);
      setTestToday(DateTime(2026, 10, 2, 23, 0));
      expect(doses.map((d) => d.stateAt(appNow())), [DoseState.missed, DoseState.missed]);
    });
  });

  group('legacy "skipped"', () {
    test('a stored "skipped" (or unknown) value reads as missed and never crashes', () {
      expect(DoseStatus.fromDb('skipped'), DoseStatus.missed);
      expect(DoseStatus.fromDb('something-else'), DoseStatus.missed);
      expect(DoseStatus.fromDb('taken'), DoseStatus.taken);
      expect(DoseStatus.values.map((s) => s.dbValue), ['taken', 'missed'], reason: 'skipped is never written');
      expect(DoseState.values, [DoseState.taken, DoseState.missed, DoseState.due]);
    });
  });

  group('adherence counts', () {
    test('last 7 days: taken and missed are counted (an old skipped row as missed); doses still due are not', () {
      final now = appNow(); // 2 Oct 09:00
      final p = plan(createdAt: DateTime(2026, 9, 26, 7)); // from 26 Sep: 7 days incl. today
      final entries = [
        for (var day = 26; day <= 30; day++) entry(1, DateTime(2026, 9, day, 8), DoseStatus.taken),
        for (var day = 26; day <= 30; day++) entry(1, DateTime(2026, 9, day, 21), DoseStatus.taken),
        entry(1, DateTime(2026, 10, 1, 8), DoseStatus.taken),
        entry(1, DateTime(2026, 10, 1, 21), DoseStatus.fromDb('skipped')),
        // 2 Oct 08:00 not marked, still within the grace window.
      ];
      final history = DoseSchedule.history([p], entries, now, days: 7);
      expect(history.length, 13, reason: '6 full days and today\'s 8:00 (21:00 is later)');
      final c = DoseSchedule.countsOf(history, now);
      expect((c.taken, c.missed, c.total), (11, 1, 12));
      expect(adherenceLine(c, days: 7), '11 of 12 doses taken in the last 7 days');

      final later = DateTime(2026, 10, 2, 10, 30);
      final c2 = DoseSchedule.countsOf(DoseSchedule.history([p], entries, later, days: 7), later);
      expect((c2.taken, c2.missed, c2.total), (11, 2, 13));
    });

    test('days before the plan or the dose log existed, and paused plans, are never missed', () {
      final now = appNow();
      // Existed long before; dose log started (upgrade) yesterday evening.
      final upgraded = plan(id: 1, doseLogFrom: DateTime(2026, 10, 1, 20));
      final paused = plan(id: 2, active: false);
      final h = DoseSchedule.history([upgraded, paused], [entry(2, DateTime(2026, 9, 30, 8), DoseStatus.taken)], now);
      final c = DoseSchedule.countsOf(h, now);
      // 1 Oct 21:00 missed (plan 1); 2 Oct 08:00 due; paused plan: only its marked dose.
      expect((c.taken, c.missed), (1, 1));
    });

    test('"Course finished" today: the rest of the last day is not counted', () {
      final now = DateTime(2026, 10, 2, 23, 30);
      final finished = plan(end: DateTime(2026, 10, 2), active: false, createdAt: DateTime(2026, 10, 1));
      final c = DoseSchedule.countsOf(DoseSchedule.history([finished], const [], now, days: 7), now);
      expect(c.missed, 2, reason: 'only 1 Oct (8:00 and 21:00)');
    });

    test('wording: no doses, one dose, doctor summary line', () {
      expect(adherenceLine(const DoseCounts(), days: 7), 'No doses to count in the last 7 days yet.');
      expect(adherenceLine(const DoseCounts(taken: 1), days: 7), '1 of 1 dose taken in the last 7 days');
      expect(summaryDoseLine(const DoseCounts(taken: 52, missed: 4)),
          'Doses taken in the last 30 days: 52 of 56');
    });
  });

  group('notification payloads', () {
    test('encode and parse; no names in the payload', () {
      const daily = DosePayload(planId: 12, time: DoseTime(8, 0));
      expect(daily.encode(), 'dose:12:08:00');
      final single = DosePayload(planId: 12, time: const DoseTime(21, 30), day: DateTime(2026, 10, 2));
      expect(single.encode(), 'dose:12:21:30:2026-10-02');
      final parsed = DosePayload.tryParse(single.encode())!;
      expect((parsed.planId, parsed.time, parsed.day), (12, const DoseTime(21, 30), DateTime(2026, 10, 2)));
      expect(DosePayload.tryParse('dose:12:08:00')!.day, isNull);
      expect(DosePayload.tryParse('something else'), isNull);
      expect(DosePayload.tryParse('dose:1:25:00'), isNull);
    });

    test('a daily notification\'s dose is the latest occurrence of its time', () {
      const t = DoseTime(21, 0);
      expect(resolveDoseTime(t, actedAt: DateTime(2026, 10, 2, 21, 5)), DateTime(2026, 10, 2, 21));
      expect(resolveDoseTime(t, actedAt: DateTime(2026, 10, 3, 0, 30)), DateTime(2026, 10, 2, 21));
      // Delivered a little early: still today's dose.
      expect(resolveDoseTime(t, actedAt: DateTime(2026, 10, 2, 20, 45)), DateTime(2026, 10, 2, 21));
      expect(resolveDoseTime(t, day: DateTime(2026, 10, 1), actedAt: DateTime(2026, 10, 2, 9)),
          DateTime(2026, 10, 1, 21));
    });

    test('dose notifications carry payloads; doses already marked are not notified again', () {
      final now = DateTime(2026, 10, 2, 7);
      final daily = plan(id: 1);
      final course = plan(id: 2, end: DateTime(2026, 10, 3), times: const [DoseTime(8, 0)]);
      final out = NotificationPlanner.plan(
        plans: [daily, course],
        reminders: const [],
        now: now,
        showNames: false,
        markedDoses: {(1, DateTime(2026, 10, 2, 8)), (2, DateTime(2026, 10, 2, 8))},
      );
      final byPlan = {for (final n in out) '${DosePayload.tryParse(n.payload!)!.planId}@${n.at}': n};
      expect(byPlan.keys, containsAll(['1@${DateTime(2026, 10, 3, 8)}', '1@${DateTime(2026, 10, 2, 21)}']));
      expect(byPlan.keys, isNot(contains('1@${DateTime(2026, 10, 2, 8)}')));
      expect(byPlan.keys, isNot(contains('2@${DateTime(2026, 10, 2, 8)}')));
      expect(byPlan.keys, contains('2@${DateTime(2026, 10, 3, 8)}'));
      expect(out.every((n) => n.isDose), isTrue);
      expect(out.every((n) => !n.payload!.contains('Synthetic')), isTrue);
    });
  });
}
