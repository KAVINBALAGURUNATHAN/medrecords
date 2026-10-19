import '../../../l10n/l10n.dart';
import 'dose_time.dart';

/// What a one-off reminder is for (its category). Persisted by [dbValue];
/// the stored values predate the category names and are kept as they are.
enum ReminderKind {
  /// "Appointment" (stored as follow_up).
  followUp('follow_up'),

  /// "Lab test" (stored as repeat_test).
  repeatTest('repeat_test'),

  /// "Document" (v16).
  document('document'),

  /// "Other" (stored as custom).
  custom('custom');

  const ReminderKind(this.dbValue);

  final String dbValue;

  /// The four categories in the order the form shows them.
  static const choices = [repeatTest, followUp, document, custom];

  /// "Lab test" / "Appointment" / "Document" / "Other" in the app's language.
  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        followUp => l.medReminderKindFollowUp,
        repeatTest => l.medReminderKindRepeatTest,
        document => l.medReminderKindDocument,
        custom => l.medReminderKindCustom,
      };

  static ReminderKind fromDb(String value) =>
      ReminderKind.values.firstWhere((k) => k.dbValue == value, orElse: () => ReminderKind.custom);
}

/// The longest title and description a reminder can have.
abstract final class ReminderLimits {
  static const title = 200;
  static const description = 1000;
}

/// A one-off reminder: a lab test, an appointment, a document or anything
/// else.
class Reminder {
  const Reminder({
    required this.id,
    required this.kind,
    required this.title,
    required this.dueAt,
    required this.createdAt,
    this.personId,
    this.documentId,
    this.notify = true,
    this.done = false,
    this.description,
    this.hasTime = true,
    this.hospitalId,
    this.snoozedUntil,
  });

  final int id;
  final int? personId;
  final int? documentId;
  final ReminderKind kind;
  final String title;

  /// Due date and time; without [hasTime] the start of the due day.
  final DateTime dueAt;

  /// Show a phone notification.
  final bool notify;
  final bool done;
  final DateTime createdAt;
  final String? description;

  /// False when only a date was given.
  final bool hasTime;
  final int? hospitalId;

  /// Snoozed: the notification fires then instead. The due date is kept.
  final DateTime? snoozedUntil;

  /// When the phone should notify, or null when it cannot be known: a
  /// reminder without a time notifies at [untimedAlertTime] on its day
  /// (the user's setting; never a made-up default). A snooze wins.
  DateTime? alertAt(DoseTime? untimedAlertTime) {
    if (snoozedUntil case final s?) return s;
    if (hasTime) return dueAt;
    final t = untimedAlertTime;
    if (t == null) return null;
    return DateTime(dueAt.year, dueAt.month, dueAt.day, t.hour, t.minute);
  }

  /// The due moment has passed (for a date-only reminder: the whole day).
  bool isOverdueAt(DateTime now) =>
      hasTime ? dueAt.isBefore(now) : !now.isBefore(DateTime(dueAt.year, dueAt.month, dueAt.day + 1));

  ReminderDraft toDraft() => ReminderDraft(
        kind: kind,
        title: title,
        dueAt: dueAt,
        personId: personId,
        documentId: documentId,
        notify: notify,
        description: description,
        hasTime: hasTime,
        hospitalId: hospitalId,
        done: done,
      );
}

class ReminderDraft {
  const ReminderDraft({
    required this.kind,
    required this.title,
    required this.dueAt,
    this.personId,
    this.documentId,
    this.notify = true,
    this.description,
    this.hasTime = true,
    this.hospitalId,
    this.done = false,
  });

  final int? personId;
  final int? documentId;
  final ReminderKind kind;
  final String title;

  /// Without [hasTime] only the date counts (stored as the start of the day).
  final DateTime dueAt;
  final bool notify;
  final String? description;
  final bool hasTime;
  final int? hospitalId;
  final bool done;
}

/// "Snooze → 1 hour": an hour from [now].
DateTime snoozeOneHour(DateTime now) => now.add(const Duration(hours: 1));

/// "Snooze → Tomorrow": tomorrow at the reminder's own time or, for one
/// without a time, at [untimedAlertTime]. Null when neither is known (no
/// time is made up).
DateTime? snoozeTomorrow(Reminder r, DateTime now, DoseTime? untimedAlertTime) {
  final t = r.hasTime ? DoseTime(r.dueAt.hour, r.dueAt.minute) : untimedAlertTime;
  if (t == null) return null;
  return DateTime(now.year, now.month, now.day + 1, t.hour, t.minute);
}

/// What is wrong with a reminder form, per field (null = fine).
class ReminderFormErrors {
  const ReminderFormErrors({this.title, this.description, this.due});

  final String? title;
  final String? description;
  final String? due;

  bool get isEmpty => title == null && description == null && due == null;
}

/// Checks a reminder form. [checkPast]: new reminders and active ones
/// whose due date/time was changed must not be in the past; a date-only
/// reminder may be due today.
ReminderFormErrors validateReminder({
  required String title,
  required String description,
  required DateTime? date,
  required DoseTime? time,
  required DateTime now,
  required bool checkPast,
  required AppLocalizations l,
}) {
  final t = title.trim();
  final d = description.trim();
  String? due;
  if (date == null) {
    due = l.medReminderDateMissing;
  } else if (checkPast) {
    final past = time == null
        ? DateTime(date.year, date.month, date.day).isBefore(DateTime(now.year, now.month, now.day))
        : !DateTime(date.year, date.month, date.day, time.hour, time.minute).isAfter(now);
    if (past) due = time == null ? l.medReminderPastDateError : l.medReminderPastError;
  }
  return ReminderFormErrors(
    title: t.isEmpty
        ? l.medReminderTitleMissing
        : t.length > ReminderLimits.title
            ? l.medReminderTooLong(ReminderLimits.title)
            : null,
    description: d.length > ReminderLimits.description ? l.medReminderTooLong(ReminderLimits.description) : null,
    due: due,
  );
}
