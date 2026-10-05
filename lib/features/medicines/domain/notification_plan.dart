import '../../../core/utils/date_format.dart';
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
  });

  /// Stable for the same plan, time slot and day (or reminder).
  final int id;
  final DateTime at;

  /// Repeats every day at [at]'s time (plans without an end date).
  final bool daily;
  final String title;
  final String body;

  @override
  String toString() => 'PlannedNotification($id, $at, daily: $daily)';
}

/// The prescription a plan came from, for the notification wording.
class PrescriptionSource {
  const PrescriptionSource({this.doctor, this.date});
  final String? doctor;
  final DateTime? date;
}

/// Notification ids. One-off reminders use their own id (1..99,999,999);
/// plans use 100,000,000 + planId * 10,000 + timeSlot * 100 + day, where
/// day is 0 for a daily repeat or (days since 1970 % 99) + 1 for a single
/// day, which is unique within [NotificationPlanner.windowDays].
abstract final class NotificationIds {
  static const planBase = 100000000;
  static const maxReminderId = planBase - 1;

  static int reminder(int reminderId) => reminderId;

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
  static const medicineTitle = 'Medicine reminder';
  static const hiddenMedicineBody = 'Time for a medicine. Open the app to see which.';
  static const reminderTitle = 'Health reminder';
  static const hiddenReminderBody = 'You have a reminder. Open the app to see it.';

  /// "Reminder: Metformin 500 mg, 1 tablet (as prescribed by Dr X on 16 May 2025)"
  static String medicineBody(MedicationPlan plan, PrescriptionSource? source, {required bool showNames}) {
    if (!showNames) return hiddenMedicineBody;
    final dose = plan.dosage == null || plan.dosage!.trim().isEmpty ? '' : ', ${plan.dosage!.trim()}';
    final doctor = source?.doctor?.trim();
    final date = source?.date;
    final by = doctor == null || doctor.isEmpty ? '' : ' by $doctor';
    final on = date == null ? '' : ' on ${formatLongDate(date)}';
    final origin = by.isEmpty && on.isEmpty ? '' : ' (as prescribed$by$on)';
    return 'Reminder: ${plan.medicineName}$dose$origin';
  }

  static String reminderBody(Reminder r, {required bool showNames}) =>
      showNames ? '${r.kind.label}: ${r.title}' : hiddenReminderBody;
}

/// Works out every notification to schedule. Pure, so it is unit tested.
///
/// - Plans that are paused, finished, "as needed" or have no times get none.
/// - Plans with an end date get one notification per time per day, from
///   today (or the start date) to the end date, at most [windowDays] days
///   ahead; the window moves forward each time the app opens. This way no
///   reminder can ever fire after the course has ended.
/// - Plans without an end date repeat daily (the user ends them).
/// - One-off reminders with notify on, not done and still in the future.
abstract final class NotificationPlanner {
  static const windowDays = 14;
  static const maxPlanId = 200000;

  static List<PlannedNotification> plan({
    required List<MedicationPlan> plans,
    required List<Reminder> reminders,
    required DateTime now,
    required bool showNames,
    Map<int, PrescriptionSource> sources = const {},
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
          if (!at.isAfter(now)) at = DateTime(at.year, at.month, at.day + 1, t.hour, t.minute);
          out.add(PlannedNotification(
            id: NotificationIds.planDaily(p.id, slot),
            at: at,
            daily: true,
            title: NotificationText.medicineTitle,
            body: body,
          ));
        }
        continue;
      }
      final end = dateOnly(p.endDate!);
      final lastDay = DateTime(today.year, today.month, today.day + windowDays - 1);
      for (var day = start; !day.isAfter(end) && !day.isAfter(lastDay); day = DateTime(day.year, day.month, day.day + 1)) {
        for (final (slot, t) in times.indexed) {
          final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
          if (!at.isAfter(now)) continue;
          out.add(PlannedNotification(
            id: NotificationIds.planOnDay(p.id, slot, day),
            at: at,
            title: NotificationText.medicineTitle,
            body: body,
          ));
        }
      }
    }
    for (final r in reminders) {
      if (!r.notify || r.done || !r.dueAt.isAfter(now) || r.id > NotificationIds.maxReminderId) continue;
      out.add(PlannedNotification(
        id: NotificationIds.reminder(r.id),
        at: r.dueAt,
        title: NotificationText.reminderTitle,
        body: NotificationText.reminderBody(r, showNames: showNames),
      ));
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }
}
