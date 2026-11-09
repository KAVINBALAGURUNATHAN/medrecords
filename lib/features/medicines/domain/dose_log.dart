import '../../../l10n/l10n.dart';
import 'dose_time.dart';
import 'medication_plan.dart';

/// What the user recorded for a planned dose. Persisted by [dbValue].
/// Only two statuses: [taken] (marked by the user) and [missed]. [missed]
/// is never written by this version (see [DoseSchedule]); it is read back if
/// a row has it.
///
/// "Skipped" was removed (2026-11): it is never written again. Rows saved
/// by older versions keep 'skipped' in the database (no migration, nothing
/// deleted) and are READ as [missed]: a skipped dose was not taken. Any
/// other unknown value also reads as [missed], so old rows never crash.
enum DoseStatus {
  taken('taken'),
  missed('missed');

  const DoseStatus(this.dbValue);

  final String dbValue;

  /// "Taken" / "Missed" in the app's language.
  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        taken => l.medDoseStatusTaken,
        missed => l.medDoseStatusMissed,
      };

  /// The legacy 'skipped' (and anything unknown) reads as [missed].
  static DoseStatus fromDb(String value) =>
      values.firstWhere((s) => s.dbValue == value, orElse: () => DoseStatus.missed);
}

/// One row of the dose log.
class DoseEntry {
  const DoseEntry({
    required this.id,
    required this.planId,
    required this.scheduledAt,
    required this.status,
    this.personId,
    this.actedAt,
  });

  final int id;
  final int planId;
  final int? personId;

  /// The planned date and time of the dose.
  final DateTime scheduledAt;
  final DoseStatus status;

  /// When the user marked it.
  final DateTime? actedAt;
}

/// Where a planned dose stands at a given moment.
enum DoseState {
  /// Marked taken.
  taken,

  /// Not marked within its grace window (or an old "skipped" row).
  missed,

  /// Not marked yet; its time has not come, or it is within the grace window.
  due,
}

/// A dose the plan asks for at [scheduledAt], with what was recorded.
class PlannedDose {
  const PlannedDose({required this.plan, required this.scheduledAt, this.entry});

  final MedicationPlan plan;
  final DateTime scheduledAt;
  final DoseEntry? entry;

  DoseState stateAt(DateTime now, {Duration grace = DoseSchedule.graceWindow}) {
    switch (entry?.status) {
      case DoseStatus.taken:
        return DoseState.taken;
      case DoseStatus.missed:
        return DoseState.missed;
      case null:
        return now.isBefore(scheduledAt.add(grace)) ? DoseState.due : DoseState.missed;
    }
  }

  /// Part of the day, for grouping.
  DayPart get dayPart => DayPart.of(scheduledAt.hour);
}

/// Morning / Afternoon / Evening / Night.
enum DayPart {
  morning,
  afternoon,
  evening,
  night;

  /// "Morning" / "காலை" in the app's language.
  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        morning => l.medDayPartMorning,
        afternoon => l.medDayPartAfternoon,
        evening => l.medDayPartEvening,
        night => l.medDayPartNight,
      };

  /// Morning 4:00–11:59, afternoon 12:00–16:59, evening 17:00–20:59,
  /// night 21:00–3:59.
  static DayPart of(int hour) {
    if (hour >= 4 && hour < 12) return morning;
    if (hour >= 12 && hour < 17) return afternoon;
    if (hour >= 17 && hour < 21) return evening;
    return night;
  }
}

/// "Taken 12 of 14" style counts.
class DoseCounts {
  const DoseCounts({this.taken = 0, this.missed = 0});

  final int taken;
  final int missed;

  /// Doses whose outcome is known (taken or missed).
  int get total => taken + missed;

  bool get isEmpty => total == 0;
}

/// Works out the doses a plan asks for. Pure, so it is unit tested.
///
/// "Missed" is derived when read, not written by a background sweep: a
/// planned dose with no log row is missed once [graceWindow] has passed.
/// This is simpler and always correct: nothing has to run at the right
/// moment (the phone may be off), there is nothing to clean up when the
/// user later marks a dose taken, and a changed grace window applies to
/// every day at once.
///
/// Rules:
/// - Doses are generated for each reminder time of a plan on each day from
///   its start date to its end date (inclusive). Schedules are daily; the
///   app has no weekly or alternate-day plans.
/// - "As needed" plans and plans without times have no planned doses.
/// - Today's list ([dosesOn] with `onlyReminding`) includes only plans that
///   currently remind (not paused, not finished).
/// - History counts a plan's doses only from [MedicationPlan.countsDosesFrom]
///   (added / resumed / upgraded), and not for paused plans, so a pause or
///   the days before the dose log existed are never "missed". Doses the
///   user marked are always kept.
abstract final class DoseSchedule {
  /// A dose not marked within this time after it was due is "missed".
  static const graceWindow = Duration(hours: 2);

  /// Planned doses of [plan] on [day], with their log [entries] (any plan).
  static List<PlannedDose> forPlanOn(
    MedicationPlan plan,
    DateTime day,
    Map<(int, DateTime), DoseEntry> entries, {
    bool onlyReminding = false,
    DateTime? now,
  }) {
    final d = dateOnly(day);
    final logged = [
      for (final e in entries.values)
        if (e.planId == plan.id && dateOnly(e.scheduledAt) == d) e,
    ];
    final out = <DateTime, PlannedDose>{};
    // "Course finished" stops the plan during its last day (at an unknown
    // time), so that day's unmarked doses are not counted.
    final end = plan.endDate == null
        ? null
        : plan.active
            ? dateOnly(plan.endDate!)
            : DateTime(plan.endDate!.year, plan.endDate!.month, plan.endDate!.day - 1);
    final expected = !plan.asNeeded &&
        plan.times.isNotEmpty &&
        !d.isBefore(dateOnly(plan.startDate)) &&
        (end == null || !d.isAfter(end)) &&
        (onlyReminding ? plan.remindsOn(now ?? d) : _counts(plan, now ?? d));
    if (expected) {
      for (final DoseTime t in plan.times) {
        final at = DateTime(d.year, d.month, d.day, t.hour, t.minute);
        // Before the plan was added (or resumed): not expected.
        if (at.isBefore(plan.countsDosesFrom)) continue;
        out[at] = PlannedDose(plan: plan, scheduledAt: at, entry: entries[(plan.id, at)]);
      }
    }
    // Doses the user marked at a time that is no longer in the plan.
    for (final e in logged) {
      out.putIfAbsent(e.scheduledAt, () => PlannedDose(plan: plan, scheduledAt: e.scheduledAt, entry: e));
    }
    return out.values.toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  /// Plans whose unmarked past doses count as missed: active or finished
  /// (not paused).
  static bool _counts(MedicationPlan plan, DateTime now) => plan.statusOn(now) != PlanStatus.paused;

  /// Today's doses for [plans] that currently remind, soonest first.
  static List<PlannedDose> today(List<MedicationPlan> plans, List<DoseEntry> entries, DateTime now) {
    final byKey = index(entries);
    final out = [
      for (final p in plans)
        if (p.remindsOn(now)) ...forPlanOn(p, now, byKey, onlyReminding: true, now: now),
    ];
    out.sort((a, b) {
      final t = a.scheduledAt.compareTo(b.scheduledAt);
      return t != 0 ? t : a.plan.medicineName.toLowerCase().compareTo(b.plan.medicineName.toLowerCase());
    });
    return out;
  }

  /// Every planned dose of [plans] on the [days] days up to and including
  /// [now]'s day, oldest first. Doses still due are included (see
  /// [countsOf] for what is counted); doses later today that are not
  /// marked yet only with [includeUpcoming].
  static List<PlannedDose> history(
    List<MedicationPlan> plans,
    List<DoseEntry> entries,
    DateTime now, {
    int days = 7,
    bool includeUpcoming = false,
  }) {
    final byKey = index(entries);
    final today = dateOnly(now);
    final out = <PlannedDose>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      for (final p in plans) {
        out.addAll(forPlanOn(p, day, byKey, now: now)
            .where((d) => includeUpcoming || !d.scheduledAt.isAfter(now) || d.entry != null));
      }
    }
    out.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return out;
  }

  /// Taken / missed among [doses] at [now]. Doses still due are not
  /// counted.
  static DoseCounts countsOf(Iterable<PlannedDose> doses, DateTime now) {
    var taken = 0, missed = 0;
    for (final d in doses) {
      switch (d.stateAt(now)) {
        case DoseState.taken:
          taken++;
        case DoseState.missed:
          missed++;
        case DoseState.due:
          break;
      }
    }
    return DoseCounts(taken: taken, missed: missed);
  }

  static Map<(int, DateTime), DoseEntry> index(List<DoseEntry> entries) =>
      {for (final e in entries) (e.planId, e.scheduledAt): e};
}

/// "12 of 14 doses taken in the last 7 days". Only facts; no judgement.
String adherenceLine(DoseCounts c, {required int days, AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  if (c.isEmpty) return l.medAdherenceNoneYet(days);
  return l.medAdherenceLine(c.taken, c.total, days);
}

/// "Doses taken in the last 30 days: 52 of 56" (doctor summary).
String summaryDoseLine(DoseCounts c, {int days = 30, AppLocalizations? l10n}) =>
    (l10n ?? currentL10n).medSummaryDoseLine(c.taken, c.total, days);

/// The [DateTime] a notification action refers to.
///
/// Single-day notifications carry their date. Daily repeating ones only
/// carry the time, so the dose is the latest occurrence of that time at or
/// before [actedAt] (a dose marked from a notification shortly before its
/// time, e.g. delivered early, counts for that same day).
DateTime resolveDoseTime(DoseTime time, {DateTime? day, required DateTime actedAt}) {
  if (day != null) return DateTime(day.year, day.month, day.day, time.hour, time.minute);
  final sameDay = DateTime(actedAt.year, actedAt.month, actedAt.day, time.hour, time.minute);
  if (!sameDay.isAfter(actedAt.add(const Duration(minutes: 30)))) return sameDay;
  return DateTime(actedAt.year, actedAt.month, actedAt.day - 1, time.hour, time.minute);
}
