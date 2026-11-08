import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/domain/doctor_name.dart';
import '../../documents/domain/follow_up.dart';
import '../../documents/domain/medical_document.dart';
import '../../../l10n/l10n.dart';
import 'appointment_date_origin.dart';

/// What the appointment form starts with when scheduling from a document.
/// Everything comes from THIS document only; nothing is saved here.
class AppointmentPrefill {
  const AppointmentPrefill({
    this.date,
    this.dateSuggested = false,
    this.time,
    this.doctor,
    this.hospital,
    this.personId,
    this.notes,
    this.sourceDocumentId,
    this.sourceDocumentLabel,
    this.suggestionNote,
    this.sourceFindingId,
    this.sourcePage,
  });

  /// v25: the confirmed reading finding (follow-up) and its page.
  final int? sourceFindingId;
  final int? sourcePage;

  /// The written next-visit date, or the suggested date for an interval.
  /// Null when the document gives neither (the user must choose).
  final DateTime? date;

  /// [date] was worked out from an interval, not written.
  final bool dateSuggested;

  /// Only a time extracted next to the written next-visit date.
  final String? time;
  final String? doctor;
  final String? hospital;
  final int? personId;
  final String? notes;
  final int? sourceDocumentId;
  final String? sourceDocumentLabel;

  /// "Suggested: 4 weeks after 15 September 2026. Check with your doctor."
  final String? suggestionNote;

  /// Where [date] comes from: written on the document, or suggested from
  /// its interval. Null when the document gives no date (the user picks
  /// one, which is then [AppointmentDateOrigin.user]).
  AppointmentDateOrigin? get dateOrigin => date == null
      ? null
      : dateSuggested
          ? AppointmentDateOrigin.documentSuggested
          : AppointmentDateOrigin.documentExact;
}

/// "Prescription — 15 Sep 2026", or "Prescription — date not specified"
/// when the document date is not known.
String sourceDocumentLabel(MedicalDocument doc) {
  final d = doc.documentDate;
  return '${doc.type.label} — ${d == null ? currentL10n.apptDateNotSpecified : formatShortDate(d)}';
}

/// Pre-fills an appointment from [doc]'s follow-up information.
///
/// - Exact date: that date, plus the extracted visit time if any.
/// - Interval: the interval counted from the DOCUMENT date (only when that
///   is known); never from the import date.
/// - Conditional / none / not specified / uncertain: no date.
/// The document date itself is never used as the appointment date.
AppointmentPrefill appointmentPrefillFrom(MedicalDocument doc) {
  final info = doc.followUp;
  DateTime? date;
  String? time;
  String? note;
  var suggested = false;
  if (info.kind == FollowUpKind.exactDate && doc.followUpDate != null) {
    date = doc.followUpDate;
    time = normalizeClockTime(doc.followUpTime);
  } else if (info.kind == FollowUpKind.interval || info.kind == FollowUpKind.uncertain) {
    final s = suggestedFollowUpDate(info, doc.documentDate);
    if (s != null) {
      date = s;
      suggested = true;
      note = currentL10n.apptSuggestionNote(suggestionBasis(info, doc.documentDate!));
    }
  }
  final label = sourceDocumentLabel(doc);
  return AppointmentPrefill(
    date: date,
    dateSuggested: suggested,
    time: time,
    doctor: isRealDoctor(doc.doctor) ? doc.doctor!.trim() : null,
    hospital: _text(doc.hospital),
    personId: doc.personId,
    // "Follow-up from Prescription — 15 Sep 2026" (the type only without
    // a document date).
    notes: currentL10n.apptFollowUpFrom(doc.documentDate == null ? doc.type.label : label),
    sourceDocumentId: doc.id,
    sourceDocumentLabel: label,
    suggestionNote: note,
  );
}

String? _text(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

/// The basis of a suggested date for the date-origin line: the linked
/// record's interval sentence ("Review after 4 weeks"); null when it has
/// no interval.
String? suggestionBasisOf(MedicalDocument? doc) {
  final info = doc?.followUp;
  return info == null || !info.hasInterval ? null : intervalSentence(info);
}
