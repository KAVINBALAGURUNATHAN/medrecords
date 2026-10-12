import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../../medicines/domain/medication_plan.dart' show dateOnly;

export '../../medicines/domain/medication_plan.dart' show dateOnly;

/// When an appointment's reminder fires. Persisted by [dbValue].
enum ReminderOffset {
  /// On the day of the appointment, at a time the user picks (by default
  /// 2 hours before a set time, or 8:00 AM without one).
  sameDay('same_day'),

  /// The day before, at a time the user picks (9:00 AM by default).
  dayBefore('day_before'),

  /// Any date and time the user picks.
  custom('custom');

  const ReminderOffset(this.dbValue);

  final String dbValue;

  /// "Same day", "1 day before", "Custom" in the app's language.
  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        sameDay => l.reminderOffsetSameDay,
        dayBefore => l.reminderOffsetDayBefore,
        custom => l.reminderOffsetCustom,
      };

  static ReminderOffset? fromDb(String? value) => values.where((o) => o.dbValue == value).firstOrNull;
}

/// Default alert time of day for [offset], given the appointment [time].
String defaultReminderTime(ReminderOffset offset, String? time) {
  switch (offset) {
    case ReminderOffset.dayBefore:
      return '09:00';
    case ReminderOffset.sameDay:
    case ReminderOffset.custom:
      final t = parseClockTime(time);
      if (t == null) return '08:00';
      final h = t.hour - 2 < 0 ? 0 : t.hour - 2;
      final m = t.hour - 2 < 0 ? 0 : t.minute;
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}

/// What the user entered for an appointment (create or edit).
class AppointmentDraft {
  const AppointmentDraft({
    required this.date,
    this.time,
    this.doctor,
    this.hospital,
    this.notes,
    this.personId,
    this.sourceDocumentId,
    this.sourceDocumentLabel,
    this.reminderEnabled = false,
    this.reminderOffset,
    this.reminderTime,
    this.reminderAt,
  });

  /// Day of the appointment (the time of day is ignored).
  final DateTime date;

  /// "HH:mm" (24-hour); null = time not set.
  final String? time;
  final String? doctor;
  final String? hospital;
  final String? notes;
  final int? personId;

  /// The document it was scheduled from; null for a manual appointment.
  final int? sourceDocumentId;

  /// "Prescription — 15 Sep 2026": the source document as named when
  /// scheduling. Kept when that document is deleted.
  final String? sourceDocumentLabel;

  /// Off by default; never turned on automatically.
  final bool reminderEnabled;
  final ReminderOffset? reminderOffset;

  /// Alert time of day ("HH:mm") for same day / day before.
  final String? reminderTime;

  /// Alert date and time for a custom reminder.
  final DateTime? reminderAt;

  /// When the reminder fires; null when it is off or incomplete.
  DateTime? get reminderAlertAt => appointmentAlertAt(
        date: date,
        time: time,
        enabled: reminderEnabled,
        offset: reminderOffset,
        reminderTime: reminderTime,
        reminderAt: reminderAt,
      );
}

/// A saved appointment.
class Appointment {
  const Appointment({
    required this.id,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.time,
    this.doctor,
    this.hospital,
    this.notes,
    this.personId,
    this.sourceDocumentId,
    this.sourceDocumentLabel,
    this.reminderEnabled = false,
    this.reminderOffset,
    this.reminderTime,
    this.reminderAt,
  });

  final int id;
  final DateTime date;
  final String? time;
  final String? doctor;
  final String? hospital;
  final String? notes;
  final int? personId;

  /// Null for a manual appointment, or when the document was deleted.
  final int? sourceDocumentId;
  final String? sourceDocumentLabel;
  final bool reminderEnabled;

  /// Scheduled from a document that has since been deleted.
  bool get sourceDocumentDeleted => sourceDocumentId == null && sourceDocumentLabel != null;
  final ReminderOffset? reminderOffset;
  final String? reminderTime;
  final DateTime? reminderAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Date and time (midnight when no time is set).
  DateTime get startsAt => atClockTime(date, time);

  /// Upcoming until the end of its day.
  bool isUpcoming(DateTime now) => !dateOnly(date).isBefore(dateOnly(now));

  DateTime? get reminderAlertAt => toDraft().reminderAlertAt;

  AppointmentDraft toDraft() => AppointmentDraft(
        date: date,
        time: time,
        doctor: doctor,
        hospital: hospital,
        notes: notes,
        personId: personId,
        sourceDocumentId: sourceDocumentId,
        sourceDocumentLabel: sourceDocumentLabel,
        reminderEnabled: reminderEnabled,
        reminderOffset: reminderOffset,
        reminderTime: reminderTime,
        reminderAt: reminderAt,
      );
}

/// The alert time for an appointment's reminder; null when off.
DateTime? appointmentAlertAt({
  required DateTime date,
  required String? time,
  required bool enabled,
  required ReminderOffset? offset,
  required String? reminderTime,
  required DateTime? reminderAt,
}) {
  if (!enabled || offset == null) return null;
  final day = dateOnly(date);
  return switch (offset) {
    ReminderOffset.sameDay => atClockTime(day, reminderTime ?? defaultReminderTime(offset, time)),
    ReminderOffset.dayBefore =>
      atClockTime(DateTime(day.year, day.month, day.day - 1), reminderTime ?? defaultReminderTime(offset, time)),
    ReminderOffset.custom => reminderAt,
  };
}

/// "Reminder: 1 day before, 9:00 AM" / "Reminder off".
String reminderSummary(AppointmentDraft a, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  final at = a.reminderAlertAt;
  if (at == null) return l.apptReminderOff;
  final clock = formatClockTime12(
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
      l10n: l);
  return switch (a.reminderOffset!) {
    ReminderOffset.sameDay => l.apptReminderSummarySameDay(clock),
    ReminderOffset.dayBefore => l.apptReminderSummaryDayBefore(clock),
    ReminderOffset.custom => l.apptReminderSummaryCustom(formatShortDate(at, locale: l.localeName), clock),
  };
}

/// Notification wording. Says only that there is an appointment and when;
/// the doctor and hospital are added only with [showNames] (Settings), as
/// notifications can be read on the lock screen.
///
/// "Appointment tomorrow at 10:00 AM." / "Appointment today." /
/// "Appointment on 12 Oct 2026 at 10:00 AM."
/// In the language the user picked ([currentL10n]) unless [l10n] is given.
String appointmentNotificationBody(AppointmentDraft a, DateTime at, {required bool showNames, AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  final days = DateTime.utc(a.date.year, a.date.month, a.date.day)
      .difference(DateTime.utc(at.year, at.month, at.day))
      .inDays;
  final time = normalizeClockTime(a.time);
  final when = switch (days) {
    0 => l.apptNotifWhenToday,
    1 => l.apptNotifWhenTomorrow,
    _ => l.apptNotifWhenOn(formatShortDate(a.date, locale: l.localeName)),
  };
  final names = [
    for (final n in [a.doctor, a.hospital])
      if (n != null && n.trim().isNotEmpty) n.trim(),
  ];
  final who = showNames && names.isNotEmpty ? ' (${names.join(', ')})' : '';
  return time == null ? l.apptNotifBody(when, who) : l.apptNotifBodyAt(when, formatClockTime12(time, l10n: l), who);
}

/// A question asked before saving an appointment whose date looks wrong.
/// Never changes the date: the user decides.
typedef AppointmentDateWarning = ({String title, String message, String confirmLabel});

/// Date checks before saving [draft]:
/// - before [sourceDocumentDate] (the document it was scheduled from):
///   "This appointment is before the document date (15 Sep 2026). Save
///   anyway?";
/// - a day that has passed: "This date has passed. Save as a past
///   appointment?" (only for a new appointment or a changed date
///   [previousDate], so an old appointment can be edited without asking).
/// Empty when nothing needs confirming.
List<AppointmentDateWarning> appointmentDateWarnings(
  AppointmentDraft draft, {
  DateTime? sourceDocumentDate,
  DateTime? previousDate,
  DateTime? now,
  AppLocalizations? l10n,
}) {
  final l = l10n ?? currentL10n;
  final day = dateOnly(draft.date);
  final today = dateOnly(now ?? appNow());
  final unchanged = previousDate != null && dateOnly(previousDate) == day;
  return [
    if (sourceDocumentDate != null && day.isBefore(dateOnly(sourceDocumentDate)) && !unchanged)
      (
        title: l.apptWarnBeforeDocTitle,
        message: l.apptWarnBeforeDoc(formatShortDate(sourceDocumentDate, locale: l.localeName)),
        confirmLabel: l.apptSaveAnyway,
      ),
    if (day.isBefore(today) && !unchanged)
      (
        title: l.apptWarnPastTitle,
        message: l.apptWarnPast,
        confirmLabel: l.apptSaveAsPast,
      ),
  ];
}

/// Shown when saving an appointment whose reminder can no longer fire.
String get reminderPassedMessage => currentL10n.apptReminderPassed;

/// True when [draft] has a reminder whose alert time is not after [now].
bool reminderAlreadyPassed(AppointmentDraft draft, {DateTime? now}) {
  final at = draft.reminderAlertAt;
  return at != null && !at.isAfter(now ?? appNow());
}
