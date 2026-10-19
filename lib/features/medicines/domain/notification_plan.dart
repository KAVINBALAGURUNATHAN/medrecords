import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/visit_duplicates.dart' show visitReminderCoveredByAppointment;
import 'dose_time.dart';
import 'dose_trends.dart';
import 'medication_plan.dart';
import 'reminder.dart';

/// One notification the phone should show. [at] is local wall-clock time.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.daily = false,
    this.payload,
  });

  /// Stable for the same plan, time slot and day (or reminder).
  final int id;
  final DateTime at;

  /// Repeats every day at [at]'s time (plans without an end date).
  final bool daily;
  final String title;
  final String body;

  /// For a medicine dose: which plan and time (see [DosePayload]); the
  /// notification then has "Taken" and "Skip" buttons. Null otherwise.
  final String? payload;

  /// A medicine dose (gets the Taken / Skip buttons and, when on, alarm mode).
  bool get isDose => payload != null && DosePayload.tryParse(payload!) != null;

  /// A one-off reminder (gets the "Snooze 1 hour" button).
  bool get isReminder => payload != null && ReminderPayload.tryParse(payload!) != null;

  @override
  String toString() => 'PlannedNotification($id, $at, daily: $daily)';
}

/// What a dose notification carries: the plan, the reminder time and, for
/// a single-day notification, the day. No names, nothing medical.
/// "dose:12:08:00" (daily) or "dose:12:08:00:2026-10-02".
class DosePayload {
  const DosePayload({required this.planId, required this.time, this.day});

  final int planId;
  final DoseTime time;

  /// Null for a daily repeating notification.
  final DateTime? day;

  String encode() {
    final d = day;
    final date = d == null
        ? ''
        : ':${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return 'dose:$planId:${time.format()}$date';
  }

  static DosePayload? tryParse(String text) {
    final m = RegExp(r'^dose:(\d+):(\d{2}:\d{2})(?::(\d{4})-(\d{2})-(\d{2}))?$').firstMatch(text);
    if (m == null) return null;
    final time = DoseTime.tryParse(m.group(2)!);
    if (time == null) return null;
    final day = m.group(3) == null
        ? null
        : DateTime(int.parse(m.group(3)!), int.parse(m.group(4)!), int.parse(m.group(5)!));
    return DosePayload(planId: int.parse(m.group(1)!), time: time, day: day);
  }
}

/// What a one-off reminder notification carries: only the reminder id
/// ("reminder:42"), for the Snooze button. No names, nothing medical.
abstract final class ReminderPayload {
  static String encode(int reminderId) => 'reminder:$reminderId';

  static int? tryParse(String text) {
    final m = RegExp(r'^reminder:(\d+)$').firstMatch(text);
    return m == null ? null : int.parse(m.group(1)!);
  }
}

/// The prescription a plan came from, for the notification wording.
class PrescriptionSource {
  const PrescriptionSource({this.doctor, this.date});
  final String? doctor;
  final DateTime? date;
}

/// The doctor visit a follow-up reminder is for (from its record), for the
/// notification wording.
class VisitSource {
  const VisitSource({required this.date, this.time, this.doctor, this.hospital});
  final DateTime date;

  /// "HH:mm", or null when no time is known.
  final String? time;
  final String? doctor;
  final String? hospital;
}

/// Notification ids. One-off reminders use their own id (1..49,999,999);
/// appointment reminders 50,000,000 + their id, and their optional "on the
/// day" alert 75,000,000 + their id; plans use 100,000,000 + planId * 10,000 + timeSlot * 100 + day, where
/// day is 0 for a daily repeat or (days since 1970 % 99) + 1 for a single
/// day, which is unique within [NotificationPlanner.windowDays].
abstract final class NotificationIds {
  static const planBase = 100000000;
  static const appointmentBase = 50000000;
  static const maxReminderId = appointmentBase - 1;
  static const appointmentMorningBase = 75000000;
  static const maxAppointmentId = appointmentMorningBase - appointmentBase - 1;

  /// The end-of-day "Missed doses today" notification (above every plan id).
  static const missedNudge = 2140000000;

  static int reminder(int reminderId) => reminderId;

  static int appointment(int appointmentId) => appointmentBase + appointmentId;

  static int appointmentMorning(int appointmentId) => appointmentMorningBase + appointmentId;

  static int planDaily(int planId, int slot) => planBase + planId * 10000 + slot * 100;

  static int planOnDay(int planId, int slot, DateTime day) {
    final epochDays = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    return planBase + planId * 10000 + slot * 100 + (epochDays % 99) + 1;
  }
}

/// Notification wording. By default nothing medical is shown, because
/// notifications can be read on the lock screen. Names of medicines (and
/// reminder titles) appear only when the user turned that on in Settings.
/// The patient's name and diagnoses are never included.
abstract final class NotificationText {
  // Getters, not constants: the texts follow the language the user picked
  // ([currentL10n]) when the reminders are (re)scheduled.
  static String get medicineTitle => currentL10n.medNotifMedicineTitle;

  /// "Medicine reminder · 8:00 AM": the exact dose time, nothing medical.
  static String medicineTitleAt(DoseTime t) => currentL10n.medNotifMedicineTitleAt(formatClockTime12(t.format()));
  static String get hiddenMedicineBody => currentL10n.medNotifHiddenMedicineBody;
  static String get reminderTitle => currentL10n.medNotifReminderTitle;
  static String get hiddenReminderBody => currentL10n.medNotifHiddenReminderBody;
  static String get appointmentTitle => currentL10n.medNotifAppointmentTitle;
  static String get missedTitle => currentL10n.medNotifMissedTitle;

  /// "2 doses today were not marked as taken. Open the app to see which."
  /// Medicine names only with [showNames]; never the person's name.
  static String missedBody(List<String> names, {required bool showNames}) {
    final n = names.length;
    if (!showNames) return currentL10n.medNotifMissedBodyHidden(n);
    final unique = <String>{for (final x in names) x}.join(', ');
    return currentL10n.medNotifMissedBodyNames(n, unique);
  }

  /// "Reminder: Metformin 500 mg, 1 tablet (as prescribed by Dr X on 16 May 2025)"
  static String medicineBody(MedicationPlan plan, PrescriptionSource? source, {required bool showNames}) {
    if (!showNames) return hiddenMedicineBody;
    final l = currentL10n;
    final dose = plan.dosage == null || plan.dosage!.trim().isEmpty ? '' : ', ${plan.dosage!.trim()}';
    final medicine = '${plan.medicineName}$dose';
    final doctor = source?.doctor?.trim();
    final date = source?.date;
    final hasDoctor = doctor != null && doctor.isNotEmpty;
    final origin = switch ((hasDoctor, date)) {
      (true, final DateTime d) => l.medNotifPrescribedByOn(doctor!, formatLongDate(d)),
      (true, null) => l.medNotifPrescribedBy(doctor!),
      (false, final DateTime d) => l.medNotifPrescribedOn(formatLongDate(d)),
      (false, null) => null,
    };
    return origin == null ? l.medNotifMedicineBody(medicine) : l.medNotifMedicineBodyWithOrigin(medicine, origin);
  }

  static String reminderBody(Reminder r, {required bool showNames}) =>
      showNames ? currentL10n.medLabelWithDetails(r.kind.label, r.title) : hiddenReminderBody;

  /// "Doctor visit tomorrow at 10:30 AM" / "Doctor visit in 2 hours",
  /// worked out from when the reminder fires ([at]) and the visit. Says
  /// nothing more by default; the doctor and hospital are added only with
  /// [showNames].
  static String visitBody(VisitSource v, DateTime at, {required bool showNames}) {
    final l = currentL10n;
    final time = normalizeClockTime(v.time);
    final visitAt = atClockTime(v.date, time);
    final days = DateTime.utc(v.date.year, v.date.month, v.date.day)
        .difference(DateTime.utc(at.year, at.month, at.day))
        .inDays;
    final clock = time == null ? null : formatClockTime12(time);
    final String when;
    if (days == 0 && time != null) {
      final minutes = visitAt.difference(at).inMinutes;
      if (minutes > 0 && minutes < 60) {
        when = l.medVisitInMinutes(minutes);
      } else if (minutes >= 60 && minutes % 60 == 0) {
        when = l.medVisitInHours(minutes ~/ 60);
      } else {
        when = l.medVisitTodayAt(clock!);
      }
    } else {
      final date = formatShortDate(v.date);
      when = switch (days) {
        0 => l.medVisitToday,
        1 => clock == null ? l.medVisitTomorrow : l.medVisitTomorrowAt(clock),
        _ => clock == null ? l.medVisitOnDate(date) : l.medVisitOnDateAt(date, clock),
      };
    }
    final names = [
      for (final n in [v.doctor, v.hospital])
        if (n != null && n.trim().isNotEmpty) n.trim(),
    ];
    final body = l.medNotifVisitBody(when);
    return showNames && names.isNotEmpty ? l.medWithBrackets(body, names.join(', ')) : body;
  }
}

/// Works out every notification to schedule. Pure, so it is unit tested.
///
/// - Plans that are paused, finished, "as needed" or have no times get none.
/// - Plans with an end date get one notification per time per day, from
///   today (or the start date) to the end date, at most [windowDays] days
///   ahead; the window moves forward each time the app opens. This way no
///   reminder can ever fire after the course has ended.
/// - Plans without an end date repeat daily (the user ends them).
/// - A dose already marked taken or skipped (in [markedDoses]) is not
///   notified again.
/// - One-off reminders with notify on, not done and whose alert time
///   ([Reminder.alertAt] with [untimedAlertTime]) is still in the future.
/// - Appointments whose reminder the user turned on, still in the future.
///   A follow-up reminder for the same visit (same record, or same person
///   and day) is then left out, so one visit gives one alert.
/// - With [missedNudge] (off by default): one notification today at
///   [missedNudgeTime] when doses of today were not marked and will count
///   as missed by then. Marking them reschedules, which drops it.
abstract final class NotificationPlanner {
  static const windowDays = 14;
  static const missedNudgeTime = DoseTime(21, 0);
  static const maxPlanId = 200000;

  static List<PlannedNotification> plan({
    required List<MedicationPlan> plans,
    required List<Reminder> reminders,
    required DateTime now,
    required bool showNames,
    Map<int, PrescriptionSource> sources = const {},
    Map<int, VisitSource> visits = const {},
    List<Appointment> appointments = const [],
    Set<(int, DateTime)> markedDoses = const {},
    bool missedNudge = false,
    DoseTime? untimedAlertTime,
  }) {
    final out = <PlannedNotification>[];
    final today = dateOnly(now);
    for (final p in plans) {
      // Ids above this would not fit a 32-bit notification id.
      if (!p.remindsOn(now) || p.id > maxPlanId) continue;
      final body = NotificationText.medicineBody(
        p,
        p.documentId == null ? null : sources[p.documentId],
        showNames: showNames,
      );
      final start = dateOnly(p.startDate).isAfter(today) ? dateOnly(p.startDate) : today;
      final times = p.times.take(99).toList();
      if (p.endDate == null) {
        for (final (slot, t) in times.indexed) {
          var at = DateTime(start.year, start.month, start.day, t.hour, t.minute);
          // Already marked taken / skipped (e.g. a little early): the daily
          // repeat starts the next day.
          while (!at.isAfter(now) || markedDoses.contains((p.id, at))) {
            at = DateTime(at.year, at.month, at.day + 1, t.hour, t.minute);
          }
          out.add(PlannedNotification(
            id: NotificationIds.planDaily(p.id, slot),
            at: at,
            daily: true,
            title: NotificationText.medicineTitleAt(t),
            body: body,
            payload: DosePayload(planId: p.id, time: t).encode(),
          ));
        }
        continue;
      }
      final end = dateOnly(p.endDate!);
      final lastDay = DateTime(today.year, today.month, today.day + windowDays - 1);
      for (var day = start; !day.isAfter(end) && !day.isAfter(lastDay); day = DateTime(day.year, day.month, day.day + 1)) {
        for (final (slot, t) in times.indexed) {
          final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
          if (!at.isAfter(now) || markedDoses.contains((p.id, at))) continue;
          out.add(PlannedNotification(
            id: NotificationIds.planOnDay(p.id, slot, day),
            at: at,
            title: NotificationText.medicineTitleAt(t),
            body: body,
            payload: DosePayload(planId: p.id, time: t, day: day).encode(),
          ));
        }
      }
    }
    for (final r in reminders) {
      // Fires at the snooze time, else at its time, else (no time given)
      // on its day at the user's setting; without that setting, never.
      final at = r.alertAt(untimedAlertTime);
      if (!r.notify || r.done || at == null || !at.isAfter(now) || r.id > NotificationIds.maxReminderId) continue;
      // A follow-up reminder for a visit that is also in the Visit
      // Schedule with its own reminder: that one alerts, not both.
      if (visitReminderCoveredByAppointment(r, appointments, visitDay: visits[r.documentId]?.date)) continue;
      out.add(PlannedNotification(
        id: NotificationIds.reminder(r.id),
        at: at,
        title: NotificationText.reminderTitle,
        body: switch ((r.kind, visits[r.documentId])) {
          (ReminderKind.followUp, final VisitSource v) => NotificationText.visitBody(v, at, showNames: showNames),
          _ => NotificationText.reminderBody(r, showNames: showNames),
        },
        payload: ReminderPayload.encode(r.id),
      ));
    }
    // Appointment reminders: only those the user turned on.
    for (final a in appointments) {
      final at = a.reminderAlertAt;
      if (at == null || !at.isAfter(now) || a.id > NotificationIds.maxAppointmentId) continue;
      out.add(PlannedNotification(
        id: NotificationIds.appointment(a.id),
        at: at,
        title: NotificationText.appointmentTitle,
        body: appointmentNotificationBody(a.toDraft(), at, showNames: showNames),
      ));
    }
    // The optional second alert on the morning of the day (opt-in).
    for (final a in appointments) {
      final at = a.morningAlertAt;
      if (at == null || !at.isAfter(now) || a.id > NotificationIds.maxAppointmentId) continue;
      out.add(PlannedNotification(
        id: NotificationIds.appointmentMorning(a.id),
        at: at,
        title: NotificationText.appointmentTitle,
        body: appointmentNotificationBody(a.toDraft(), at, showNames: showNames),
      ));
    }
    if (missedNudge) {
      final at = DateTime(today.year, today.month, today.day, missedNudgeTime.hour, missedNudgeTime.minute);
      final missed = at.isAfter(now)
          ? DoseTrends.unmarkedToday(plans.where((p) => p.id <= maxPlanId).toList(), markedDoses, now, at: at)
          : const [];
      if (missed.isNotEmpty) {
        out.add(PlannedNotification(
          id: NotificationIds.missedNudge,
          at: at,
          title: NotificationText.missedTitle,
          body: NotificationText.missedBody([for (final d in missed) d.plan.medicineName], showNames: showNames),
        ));
      }
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }
}
