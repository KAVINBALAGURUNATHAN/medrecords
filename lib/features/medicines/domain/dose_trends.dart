import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import 'dose_log.dart';
import 'medication_plan.dart';

/// How one day of doses went, for the 7-day strips. Each status has its own
/// icon and words; colour is never the only signal.
enum DayDoseStatus {
  /// Every dose due that day was marked taken.
  allTaken,

  /// None missed, but some were skipped.
  noneMissed,

  /// At least one dose missed, but not all.
  someMissed,

  /// Every dose due that day was missed.
  allMissed,

  /// No doses were planned that day.
  nothingDue,

  /// Today, with doses still to come and none missed so far.
  inProgress;

  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        allTaken => l.medDayStatusAllTaken,
        noneMissed => l.medDayStatusNoneMissed,
        someMissed => l.medDayStatusSomeMissed,
        allMissed => l.medDayStatusAllMissed,
        nothingDue => l.medDayStatusNothingDue,
        inProgress => l.medDayStatusInProgress,
      };
}

/// The doses of one day: what was taken, skipped or missed, and how many
/// are still due (only ever today).
class DayDoses {
  const DayDoses({required this.day, required this.counts, this.due = 0});

  final DateTime day;
  final DoseCounts counts;

  /// Doses not marked yet whose grace window has not passed.
  final int due;

  DayDoseStatus get status {
    final c = counts;
    if (c.missed > 0) {
      return c.taken == 0 && c.skipped == 0 && due == 0 ? DayDoseStatus.allMissed : DayDoseStatus.someMissed;
    }
    if (due > 0) return DayDoseStatus.inProgress;
    if (c.isEmpty) return DayDoseStatus.nothingDue;
    return c.skipped > 0 ? DayDoseStatus.noneMissed : DayDoseStatus.allTaken;
  }

  /// "All taken, 2 of 2" / "Some missed: 1 taken, 1 missed" / "Nothing due"
  /// (spoken by screen readers for each day).
  String get description => describe(currentL10n);

  String describe(AppLocalizations l) {
    final s = status;
    if (s == DayDoseStatus.nothingDue) return s.labelIn(l);
    final parts = [
      if (counts.taken > 0) l.medCountTaken(counts.taken),
      if (counts.skipped > 0) l.medCountSkipped(counts.skipped),
      if (counts.missed > 0) l.medCountMissed(counts.missed),
      if (due > 0) l.medCountStillDue(due),
    ];
    return l.medLabelWithDetails(s.labelIn(l), parts.join(', '));
  }
}

/// Taken / skipped / missed of one plan.
class PlanDoses {
  const PlanDoses({required this.plan, required this.counts});

  final MedicationPlan plan;
  final DoseCounts counts;
}

/// Taken / skipped / missed of one week (Monday to Sunday).
class WeekDoses {
  const WeekDoses({required this.weekStart, required this.counts});

  /// The Monday.
  final DateTime weekStart;
  final DoseCounts counts;

  /// Share of counted doses that were taken, 0..1.
  double get takenShare => counts.total == 0 ? 0 : counts.taken / counts.total;
}

/// Day, week and per-medicine views of the dose log. Pure, so it is unit
/// tested. Every dose comes from [DoseSchedule.history], so "missed" (the
/// grace window), paused / finished plans and [MedicationPlan.countsDosesFrom]
/// follow exactly the same rules as everywhere else. A deleted plan is
/// not in [plans], so its doses are not counted.
abstract final class DoseTrends {
  /// One [DayDoses] per day for the [days] days ending on [now]'s day,
  /// oldest first.
  static List<DayDoses> days(List<MedicationPlan> plans, List<DoseEntry> entries, DateTime now, {int days = 7}) {
    final today = dateOnly(now);
    final byDay = <DateTime, List<PlannedDose>>{
      for (var i = days - 1; i >= 0; i--) DateTime(today.year, today.month, today.day - i): [],
    };
    for (final d in DoseSchedule.history(plans, entries, now, days: days, includeUpcoming: true)) {
      byDay[dateOnly(d.scheduledAt)]?.add(d);
    }
    return [
      for (final MapEntry(key: day, value: list) in byDay.entries)
        DayDoses(
          day: day,
          counts: DoseSchedule.countsOf(list, now),
          due: list.where((d) => d.stateAt(now) == DoseState.due).length,
        ),
    ];
  }

  /// Totals of [days].
  static DoseCounts total(Iterable<DayDoses> days) {
    var taken = 0, skipped = 0, missed = 0;
    for (final d in days) {
      taken += d.counts.taken;
      skipped += d.counts.skipped;
      missed += d.counts.missed;
    }
    return DoseCounts(taken: taken, skipped: skipped, missed: missed);
  }

  /// Missed and skipped doses of the last [days] days, newest first.
  static List<PlannedDose> notTaken(List<MedicationPlan> plans, List<DoseEntry> entries, DateTime now, {int days = 7}) {
    final out = DoseSchedule.history(plans, entries, now, days: days).where((d) {
      final s = d.stateAt(now);
      return s == DoseState.missed || s == DoseState.skipped;
    }).toList();
    out.sort((a, b) {
      final t = b.scheduledAt.compareTo(a.scheduledAt);
      return t != 0 ? t : a.plan.medicineName.toLowerCase().compareTo(b.plan.medicineName.toLowerCase());
    });
    return out;
  }

  /// Counts per plan over the last [days] days, in the order of [plans];
  /// plans with nothing to count are left out.
  static List<PlanDoses> perPlan(List<MedicationPlan> plans, List<DoseEntry> entries, DateTime now, {int days = 7}) {
    final history = DoseSchedule.history(plans, entries, now, days: days);
    return [
      for (final p in plans)
        if (DoseSchedule.countsOf(history.where((d) => d.plan.id == p.id), now) case final c when !c.isEmpty)
          PlanDoses(plan: p, counts: c),
    ];
  }

  /// The Monday of [d]'s week.
  static DateTime weekStartOf(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

  /// Counts per week (Monday to Sunday) for the last [weeks] weeks
  /// including the current one, oldest first. Weeks with nothing to count
  /// are left out.
  static List<WeekDoses> weeks(List<MedicationPlan> plans, List<DoseEntry> entries, DateTime now, {int weeks = 8}) {
    final first = firstWeekStart(now, weeks: weeks);
    final days = DateTime.utc(now.year, now.month, now.day)
            .difference(DateTime.utc(first.year, first.month, first.day))
            .inDays +
        1;
    final byWeek = <DateTime, List<PlannedDose>>{};
    for (final d in DoseSchedule.history(plans, entries, now, days: days)) {
      byWeek.putIfAbsent(weekStartOf(d.scheduledAt), () => []).add(d);
    }
    final keys = byWeek.keys.toList()..sort();
    return [
      for (final k in keys)
        if (DoseSchedule.countsOf(byWeek[k]!, now) case final c when !c.isEmpty) WeekDoses(weekStart: k, counts: c),
    ];
  }

  /// The Monday [weeks] - 1 weeks before this week's (the start of the
  /// dose log needed by [weeks]).
  static DateTime firstWeekStart(DateTime now, {int weeks = 8}) {
    final monday = weekStartOf(now);
    return DateTime(monday.year, monday.month, monday.day - 7 * (weeks - 1));
  }

  /// Today's doses of plans that currently remind, not in [markedDoses],
  /// that count as missed by [at] (their grace window has passed by then).
  /// Used for the end-of-day "Missed doses today" notification.
  static List<PlannedDose> unmarkedToday(
    List<MedicationPlan> plans,
    Set<(int, DateTime)> markedDoses,
    DateTime now, {
    required DateTime at,
  }) =>
      [
        for (final d in DoseSchedule.today(plans, const [], now))
          if (!markedDoses.contains((d.plan.id, d.scheduledAt)) && !at.isBefore(d.scheduledAt.add(DoseSchedule.graceWindow)))
            d,
      ];
}

/// "2 doses missed this week" / "No doses missed this week".
String missedThisWeekLine(int missed, {AppLocalizations? l10n}) => (l10n ?? currentL10n).medMissedThisWeek(missed);

/// "2 missed in the last 7 days" / "None missed in the last 7 days".
String missedInLastDaysLine(int missed, {int days = 7, AppLocalizations? l10n}) =>
    (l10n ?? currentL10n).medMissedInLastDays(missed, days);

/// "Last 7 days: 12 taken, 2 missed, 1 skipped".
String doseChartSummary(DoseCounts c, {required int days, AppLocalizations? l10n}) =>
    (l10n ?? currentL10n).medDoseChartSummary(days, c.taken, c.missed, c.skipped);

/// "12 of 14 taken (2 missed)" / "14 of 14 taken".
String planCountsText(DoseCounts c, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  final extra = [
    if (c.missed > 0) l.medCountMissed(c.missed),
    if (c.skipped > 0) l.medCountSkipped(c.skipped),
  ];
  final base = l.medTakenOfTotal(c.taken, c.total);
  return extra.isEmpty ? base : l.medWithBrackets(base, extra.join(', '));
}

/// "Week of 28 Sep: 13 of 14".
String weekCountsLine(WeekDoses w, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  return l.medWeekCountsLine(formatDayMonth(w.weekStart, locale: l.localeName), w.counts.taken, w.counts.total);
}

/// "No missed doses in the last 7 days." (empty state of the missed list).
String noMissedLine(int days, {AppLocalizations? l10n}) => (l10n ?? currentL10n).medNoMissedInLastDays(days);
