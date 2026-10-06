import '../../../core/utils/clock_time.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import 'medication_plan.dart';
import 'prescription_prefill.dart';
import 'reminder.dart';
import 'schedule_suggestions.dart';

/// What a reminder found in a saved document is for.
enum FoundReminderKind {
  /// Daily medicine times from a prescription.
  medicine,

  /// The day before a written next-visit date (at 9:00).
  visitDayBefore,

  /// Two hours before a written visit time.
  visitHoursBefore,

  /// The day before a next-visit date worked out from instructions such as
  /// "review after 2 weeks". Never ticked by default.
  suggestedVisit,
}

/// One reminder the app can turn on for a just-saved document. Exactly one
/// of [plan] / [reminder] is set. Pure data: nothing is saved here.
class FoundReminder {
  const FoundReminder._({
    required this.kind,
    required this.ticked,
    this.plan,
    this.reminder,
    this.medicine,
    this.needsTimes = false,
  });

  final FoundReminderKind kind;

  /// Ticked when the sheet opens (and created by the automatic setting).
  final bool ticked;
  final MedicationPlanDraft? plan;
  final ReminderDraft? reminder;

  /// The medicine as written (for "Set times" with its written schedule).
  final Medicine? medicine;

  /// The schedule could not be read: the user has to choose times.
  final bool needsTimes;

  FoundReminder copyWith({MedicationPlanDraft? plan, ReminderDraft? reminder, bool? needsTimes}) => FoundReminder._(
        kind: kind,
        ticked: ticked,
        plan: plan ?? this.plan,
        reminder: reminder ?? this.reminder,
        medicine: medicine,
        needsTimes: needsTimes ?? this.needsTimes,
      );
}

/// Hours before a visit with a known time for the second alert.
const visitHoursBefore = 2;

/// The reminders a saved [doc] suggests, in the order shown: medicines,
/// then the next doctor visit.
///
/// - Each medicine (not already in a plan for this record, not "as
///   needed", course not already over): times and end date from the
///   written frequency and duration. Ticked when the times could be read;
///   otherwise listed unticked with [FoundReminder.needsTimes].
/// - A written next-visit date: the day before at 9:00 and, when the visit
///   time is known, [visitHoursBefore] hours before. Both ticked.
/// - Only instructions ("after 2 weeks"): one suggested reminder the day
///   before the worked-out date, UNticked.
/// Alerts already in the past, and reminders this record already has,
/// are left out.
List<FoundReminder> remindersFoundIn(
  MedicalDocument doc, {
  required List<MedicationPlan> plans,
  required List<Reminder> reminders,
  required DateTime now,
}) {
  final out = <FoundReminder>[];
  final today = dateOnly(now);

  for (final m in doc.medicines) {
    if (m.name.trim().isEmpty) continue;
    if (plans.any((p) => p.documentId == doc.id && sameMedicine(p.medicineName, m.name))) continue;
    if (out.any((f) => f.medicine != null && sameMedicine(f.medicine!.name, m.name))) continue;
    final prefill = prefillFromPrescription(doc, m, today: now);
    final draft = prefill.draft;
    if (draft.asNeeded) continue;
    if (draft.endDate case final end? when dateOnly(end).isBefore(today)) continue;
    final readable = draft.times.isNotEmpty;
    out.add(FoundReminder._(
      kind: FoundReminderKind.medicine,
      ticked: readable,
      plan: draft,
      medicine: m,
      needsTimes: !readable,
    ));
  }

  final visitReminders = reminders.where((r) => r.documentId == doc.id && r.kind == ReminderKind.followUp && !r.done);
  bool exists(DateTime at) => visitReminders.any((r) => r.dueAt.isAtSameMomentAs(at));
  final title = visitTitle(doc);

  if (doc.followUpDate case final date?) {
    final time = normalizeClockTime(doc.followUpTime);
    final dayBefore = reminderDayBefore(date);
    if (dayBefore.isAfter(now) && !exists(dayBefore)) {
      out.add(FoundReminder._(
        kind: FoundReminderKind.visitDayBefore,
        ticked: true,
        reminder: _visitDraft(doc, title, dayBefore),
      ));
    }
    if (time != null) {
      final before = atClockTime(date, time).subtract(const Duration(hours: visitHoursBefore));
      if (before.isAfter(now) && !exists(before)) {
        out.add(FoundReminder._(
          kind: FoundReminderKind.visitHoursBefore,
          ticked: true,
          reminder: _visitDraft(doc, title, before),
        ));
      }
    }
  } else if (suggestFollowUpDate(doc.followUpInstructions, doc.documentDate) case final suggested?) {
    final at = reminderDayBefore(suggested);
    if (at.isAfter(now) && visitReminders.isEmpty) {
      out.add(FoundReminder._(
        kind: FoundReminderKind.suggestedVisit,
        ticked: false,
        reminder: _visitDraft(doc, title, at),
      ));
    }
  }
  return out;
}

/// "Doctor visit with Dr X" / "Doctor visit at Y Hospital" / "Doctor visit".
String visitTitle(MedicalDocument doc) {
  final who = doc.doctor?.trim();
  if (who != null && who.isNotEmpty) return 'Doctor visit with $who';
  final where = doc.hospital?.trim();
  if (where != null && where.isNotEmpty) return 'Doctor visit at $where';
  return 'Doctor visit';
}

ReminderDraft _visitDraft(MedicalDocument doc, String title, DateTime at) => ReminderDraft(
      kind: ReminderKind.followUp,
      title: title,
      dueAt: at,
      personId: doc.personId,
      documentId: doc.id,
    );

/// True when an edit changed the next visit (date or time), so reminders
/// are worth offering again.
bool followUpChanged(MedicalDocument before, MedicalDocument after) {
  final a = before.followUpDate, b = after.followUpDate;
  final sameDate = (a == null && b == null) || (a != null && b != null && dateOnly(a) == dateOnly(b));
  return !sameDate || normalizeClockTime(before.followUpTime) != normalizeClockTime(after.followUpTime);
}

/// "12 Oct 2026, 10:30 AM" for the visit, when one is written.
String? visitWhen(MedicalDocument doc) =>
    doc.followUpDate == null ? null : formatVisitDateTime(doc.followUpDate!, doc.followUpTime);
