import '../../../core/utils/clock_time.dart';
import '../../documents/domain/follow_up.dart';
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

  /// The document's follow-up. NOT a reminder: the row offers
  /// [Schedule appointment]. Never ticked and never created automatically.
  followUp,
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

/// The items a saved [doc] suggests, in the order shown: medicines, then
/// the follow-up.
///
/// - Each medicine (not already in a plan for this record, not "as
///   needed", course not already over): times and end date from the
///   written frequency and duration. Ticked when the times could be read;
///   otherwise listed unticked with [FoundReminder.needsTimes].
/// - A follow-up (a written date, an interval, "return if ...", or
///   something unclear): one [FoundReminderKind.followUp] row, unticked,
///   with [Schedule appointment]. Left out when [canSchedule] is false or
///   [hasAppointment] (one was already scheduled from this record).
/// Follow-ups never create visit reminders any more: appointments are the
/// one system for doctor visits.
List<FoundReminder> remindersFoundIn(
  MedicalDocument doc, {
  required List<MedicationPlan> plans,
  required List<Reminder> reminders,
  required DateTime now,
  bool canSchedule = false,
  bool hasAppointment = false,
  UsualTimes usual = UsualTimes.defaults,
}) {
  final out = <FoundReminder>[];
  final today = dateOnly(now);

  for (final m in doc.medicines) {
    if (m.name.trim().isEmpty) continue;
    if (plans.any((p) => p.documentId == doc.id && sameMedicine(p.medicineName, m.name))) continue;
    if (out.any((f) => f.medicine != null && sameMedicine(f.medicine!.name, m.name))) continue;
    final prefill = prefillFromPrescription(doc, m, today: now, usual: usual);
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

  final kind = doc.followUp.kind;
  if (canSchedule && !hasAppointment && kind != null && kind != FollowUpKind.none) {
    out.add(const FoundReminder._(kind: FoundReminderKind.followUp, ticked: false));
  }
  return out;
}

/// True when an edit changed the follow-up (date, time or instructions),
/// so scheduling is worth offering again.
bool followUpChanged(MedicalDocument before, MedicalDocument after) {
  final a = before.followUpDate, b = after.followUpDate;
  final sameDate = (a == null && b == null) || (a != null && b != null && dateOnly(a) == dateOnly(b));
  return !sameDate ||
      normalizeClockTime(before.followUpTime) != normalizeClockTime(after.followUpTime) ||
      (before.followUpInstructions?.trim() ?? '') != (after.followUpInstructions?.trim() ?? '');
}
