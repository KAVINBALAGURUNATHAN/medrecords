import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/dose_trends.dart';

import 'dose_log_test.dart' show entry, plan;

/// Synthetic plans only. "Now" is Friday 2 October 2026 unless set.
void main() {
  final now = DateTime(2026, 10, 2, 9);

  group('DoseTrends.days', () {
    test('7 days ending today, oldest first, with a status per day', () {
      final p = plan(id: 1, times: const [DoseTime(8, 0), DoseTime(21, 0)]);
      final entries = [
        // 26 Sep: both taken.
        entry(1, DateTime(2026, 9, 26, 8), DoseStatus.taken),
        entry(1, DateTime(2026, 9, 26, 21), DoseStatus.taken),
        // 27 Sep: one taken, one missed (not marked).
        entry(1, DateTime(2026, 9, 27, 8), DoseStatus.taken),
        // 28 Sep: none marked -> all missed.
        // 29 Sep: one taken, one saved as 'skipped' by an older version ->
        // that one reads as missed.
        entry(1, DateTime(2026, 9, 29, 8), DoseStatus.taken),
        entry(1, DateTime(2026, 9, 29, 21), DoseStatus.fromDb('skipped')),
        // 30 Sep, 1 Oct: all taken.
        entry(1, DateTime(2026, 9, 30, 8), DoseStatus.taken),
        entry(1, DateTime(2026, 9, 30, 21), DoseStatus.taken),
        entry(1, DateTime(2026, 10, 1, 8), DoseStatus.taken),
        entry(1, DateTime(2026, 10, 1, 21), DoseStatus.taken),
        // Today 08:00 taken; 21:00 still to come.
        entry(1, DateTime(2026, 10, 2, 8), DoseStatus.taken),
      ];
      final days = DoseTrends.days([p], entries, now);
      expect(days.map((d) => d.day), [
        for (var d = 26; d <= 30; d++) DateTime(2026, 9, d),
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 2),
      ]);
      expect(days.map((d) => d.status), [
        DayDoseStatus.allTaken,
        DayDoseStatus.someMissed,
        DayDoseStatus.allMissed,
        DayDoseStatus.someMissed,
        DayDoseStatus.allTaken,
        DayDoseStatus.allTaken,
        DayDoseStatus.inProgress,
      ]);
      expect(days[1].description, 'Some missed: 1 taken, 1 missed');
      expect(days.last.description, 'In progress: 1 taken, 1 still due');
      final total = DoseTrends.total(days);
      expect((total.taken, total.missed), (9, 4));
      expect(days[3].description, 'Some missed: 1 taken, 1 missed');
    });

    test('grace window: a dose stays "in progress" for 2 hours, then counts as missed', () {
      final p = plan(id: 1, times: const [DoseTime(8, 0)]);
      final at930 = DoseTrends.days([p], const [], DateTime(2026, 10, 2, 9, 30));
      expect(at930.last.status, DayDoseStatus.inProgress);
      expect(at930.last.counts.missed, 0);
      final at1000 = DoseTrends.days([p], const [], DateTime(2026, 10, 2, 10));
      expect(at1000.last.status, DayDoseStatus.allMissed);
      expect(at1000.last.counts.missed, 1);
    });

    test('nothing due before the plan started, before dose_log_from, or for as-needed plans', () {
      final started = plan(id: 1, times: const [DoseTime(8, 0)], start: DateTime(2026, 9, 30));
      final fromLog = plan(id: 2, times: const [DoseTime(8, 0)], doseLogFrom: DateTime(2026, 10, 1, 12));
      final sos = plan(id: 3, asNeeded: true, times: const []);
      final days = DoseTrends.days([started, fromLog, sos], const [], now);
      expect(days.take(4).map((d) => d.status), everyElement(DayDoseStatus.nothingDue));
      // 30 Sep and 1 Oct: only plan 1 (missed); plan 2 counts from 1 Oct noon.
      expect(days[4].counts.missed, 1);
      expect(days[5].counts.missed, 1);
      // Today 8:00 for both: inside the grace window.
      expect(days[6].status, DayDoseStatus.inProgress);
      expect(days[6].due, 2);
    });

    test('a paused plan counts nothing; a finished plan counts up to its last day', () {
      final paused = plan(id: 1, times: const [DoseTime(8, 0)], active: false);
      expect(DoseTrends.total(DoseTrends.days([paused], const [], now)).isEmpty, isTrue);
      final finished = plan(id: 2, times: const [DoseTime(8, 0)], end: DateTime(2026, 9, 29));
      final days = DoseTrends.days([finished], const [], now);
      expect(days.where((d) => d.counts.missed > 0).map((d) => d.day), [
        DateTime(2026, 9, 26),
        DateTime(2026, 9, 27),
        DateTime(2026, 9, 28),
        DateTime(2026, 9, 29),
      ]);
      expect(days.last.status, DayDoseStatus.nothingDue);
    });

    test('a deleted plan (not in the list) is not counted, even with log rows', () {
      final kept = plan(id: 1, times: const [DoseTime(8, 0)]);
      final entries = [entry(99, DateTime(2026, 10, 1, 8), DoseStatus.taken)];
      final days = DoseTrends.days([kept], entries, now);
      expect(DoseTrends.total(days).taken, 0);
    });

    test('person filtering is done by the plans passed in', () {
      final amma = plan(id: 1, times: const [DoseTime(8, 0)], personId: 1);
      final appa = plan(id: 2, times: const [DoseTime(8, 0)], personId: 2);
      final entries = [entry(2, DateTime(2026, 10, 1, 8), DoseStatus.taken)];
      final onlyAmma = DoseTrends.days([amma, appa].where((p) => p.personId == 1).toList(), entries, now);
      expect(DoseTrends.total(onlyAmma).taken, 0);
      expect(DoseTrends.total(onlyAmma).missed, 6);
      final onlyAppa = DoseTrends.days([appa], entries, now);
      expect(DoseTrends.total(onlyAppa).taken, 1);
    });
  });

  group('missed list, per-medicine counts', () {
    test('newest first; only missed (an old skipped row counts as missed)', () {
      final p = plan(id: 1, times: const [DoseTime(8, 0)]);
      final entries = [
        entry(1, DateTime(2026, 9, 30, 8), DoseStatus.fromDb('skipped')),
        entry(1, DateTime(2026, 9, 29, 8), DoseStatus.taken),
      ];
      final list = DoseTrends.notTaken([p], entries, now, days: 4);
      expect(list.map((d) => (d.scheduledAt, d.stateAt(now))), [
        (DateTime(2026, 10, 1, 8), DoseState.missed),
        (DateTime(2026, 9, 30, 8), DoseState.missed),
      ]);
    });

    test('per plan: "12 of 14 taken (2 missed)"', () {
      final p = plan(id: 1, times: const [DoseTime(8, 0), DoseTime(21, 0)]);
      final q = plan(id: 2, times: const [DoseTime(8, 0)], start: DateTime(2026, 10, 3));
      final entries = [
        for (var d = 25; d <= 30; d++) ...[
          entry(1, DateTime(2026, 9, d, 8), DoseStatus.taken),
          entry(1, DateTime(2026, 9, d, 21), DoseStatus.taken),
        ],
      ];
      final rows = DoseTrends.perPlan([p, q], entries, now, days: 8);
      expect(rows.single.plan.id, 1);
      expect(planCountsText(rows.single.counts), '12 of 14 taken (2 missed)');
    });
  });

  group('weeks', () {
    test('Monday to Sunday, last 8 weeks, only weeks with doses due', () {
      final p = plan(id: 1, times: const [DoseTime(8, 0), DoseTime(20, 0)], start: DateTime(2026, 9, 21));
      final entries = [
        for (var d = 21; d <= 27; d++) entry(1, DateTime(2026, 9, d, 8), DoseStatus.taken),
        for (var d = 28; d <= 30; d++) ...[
          entry(1, DateTime(2026, 9, d, 8), DoseStatus.taken),
          entry(1, DateTime(2026, 9, d, 20), DoseStatus.taken),
        ],
      ];
      final weeks = DoseTrends.weeks([p], entries, now);
      expect(weeks.map((w) => w.weekStart), [DateTime(2026, 9, 21), DateTime(2026, 9, 28)]);
      expect(weeks.map(weekCountsLine), ['Week of 21 Sep: 7 of 14', 'Week of 28 Sep: 6 of 8']);
      expect(weeks.first.takenShare, 0.5);
      expect(DoseTrends.firstWeekStart(now), DateTime(2026, 8, 10));
      expect(DoseTrends.weekStartOf(DateTime(2026, 10, 4, 23)), DateTime(2026, 9, 28));
    });
  });

  group('end-of-day nudge', () {
    test('unmarked doses of today whose grace window has passed by 9 PM', () {
      final p = plan(id: 1, times: const [DoseTime(8, 0), DoseTime(14, 0), DoseTime(20, 0)]);
      final paused = plan(id: 2, times: const [DoseTime(8, 0)], active: false);
      final at = DateTime(2026, 10, 2, 21);
      final list = DoseTrends.unmarkedToday([p, paused], {(1, DateTime(2026, 10, 2, 14))}, now, at: at);
      expect(list.map((d) => d.scheduledAt), [DateTime(2026, 10, 2, 8)],
          reason: '14:00 is marked; 20:00 is still within its 2 hours at 9 PM; paused plans never count');
    });
  });

  test('sentences are facts only', () {
    expect(missedThisWeekLine(0), 'No doses missed this week');
    expect(missedThisWeekLine(1), '1 dose missed this week');
    expect(missedThisWeekLine(2), '2 doses missed this week');
    expect(missedInLastDaysLine(2), '2 missed in the last 7 days');
    expect(missedInLastDaysLine(0), 'None missed in the last 7 days');
    expect(doseChartSummary(const DoseCounts(taken: 12, missed: 2), days: 7),
        'Last 7 days: 12 taken, 2 missed');
    expect(planCountsText(const DoseCounts(taken: 14)), '14 of 14 taken');
    expect(noMissedLine(7), 'No missed doses in the last 7 days.');
  });
}
