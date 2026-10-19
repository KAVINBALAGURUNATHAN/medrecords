import '../../../core/utils/clock_time.dart';
import '../../medicines/domain/reminder.dart';
import '../../records/domain/hospital_name.dart';
import 'appointment.dart';

/// How far apart two set times on the same day may be and still look like
/// the same visit.
const duplicateVisitWindow = Duration(minutes: 60);

/// Scheduled visits in [existing] that look like the same visit as
/// [candidate]. Only ever used to WARN before saving; nothing is merged or
/// deleted.
///
/// A visit is a likely duplicate when ALL of these hold:
/// - the same person ([Appointment.personId]; "unassigned" only matches
///   "unassigned"), so one family member's visits never warn about
///   another's;
/// - the same calendar day;
/// - the same place: the same hospital id when both have one, else the
///   same normalised hospital name ([hospitalMatchKey]) when both have a
///   name, else the same normalised doctor name when both have one; when
///   neither visit names a hospital or a doctor at all, nothing tells them
///   apart, so they match. A hospital that differs is never a match, even
///   with the same doctor;
/// - the times are within [duplicateVisitWindow] of each other, or either
///   time is not set.
///
/// [excludeId] leaves out the visit being edited. There is no "cancelled"
/// status (a visit is upcoming or past by its date only), so visits on a
/// past day are compared like any other: the candidate's day decides.
List<Appointment> likelyDuplicateVisits(
  AppointmentDraft candidate,
  Iterable<Appointment> existing, {
  int? excludeId,
}) {
  final day = dateOnly(candidate.date);
  return [
    for (final a in existing)
      if (a.id != excludeId &&
          a.personId == candidate.personId &&
          dateOnly(a.date) == day &&
          _samePlace(candidate, a) &&
          _closeTimes(candidate.time, a.time))
        a,
  ];
}

String _key(String? s) => s == null ? '' : hospitalMatchKey(s);

/// Doctor names compared without the title ("Dr. A Kumar" = "a kumar").
String _doctorKey(String? s) {
  final k = _key(s);
  return k.startsWith('dr ') ? k.substring(3) : k;
}

bool _samePlace(AppointmentDraft c, Appointment a) {
  if (c.hospitalId != null && a.hospitalId != null) return c.hospitalId == a.hospitalId;
  final ch = _key(c.hospital), ah = _key(a.hospital);
  if (ch.isNotEmpty && ah.isNotEmpty) return ch == ah;
  final cd = _doctorKey(c.doctor), ad = _doctorKey(a.doctor);
  if (cd.isNotEmpty && ad.isNotEmpty) return cd == ad;
  // Nothing to compare: alike only when neither names a place or doctor.
  return ch.isEmpty && ah.isEmpty && cd.isEmpty && ad.isEmpty && c.hospitalId == null && a.hospitalId == null;
}

bool _closeTimes(String? a, String? b) {
  final ta = parseClockTime(a), tb = parseClockTime(b);
  if (ta == null || tb == null) return true;
  final minutes = (ta.hour * 60 + ta.minute) - (tb.hour * 60 + tb.minute);
  return minutes.abs() <= duplicateVisitWindow.inMinutes;
}

/// Scheduled visits already made from [documentId] for [personId] (the
/// record's person). A visit moved to another person is not offered.
List<Appointment> visitsLinkedToDocument(int documentId, int? personId, Iterable<Appointment> existing) => [
      for (final a in existing)
        if (a.sourceDocumentId == documentId && a.personId == personId) a,
    ];

/// True when a general follow-up ("Appointment") reminder [r] would only
/// repeat the notification of a scheduled visit that has its own reminder:
/// one made from the same record, or for the same person on the same day
/// ([visitDay]: the record's next-visit day, else the reminder's own day).
/// Such a reminder is kept as saved but not notified, so the person gets
/// one alert, not two.
bool visitReminderCoveredByAppointment(Reminder r, Iterable<Appointment> appointments, {DateTime? visitDay}) {
  if (r.kind != ReminderKind.followUp || r.done) return false;
  final day = dateOnly(visitDay ?? r.dueAt);
  for (final a in appointments) {
    if (a.reminderAlertAt == null) continue;
    final sameRecord = r.documentId != null && a.sourceDocumentId == r.documentId;
    if (sameRecord && (r.personId == null || r.personId == a.personId)) return true;
    if (a.personId == r.personId && dateOnly(a.date) == day) return true;
  }
  return false;
}
