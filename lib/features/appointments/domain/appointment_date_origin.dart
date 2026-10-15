import '../../../l10n/l10n.dart';
import '../../documents/domain/follow_up.dart';
import '../../medicines/domain/medication_plan.dart' show dateOnly;

/// Where an appointment's DATE came from. Kept apart from the linked
/// record: an appointment can be linked to a prescription while its date
/// was picked by the user (the prescription gave no date). Persisted by
/// [dbValue] (v14).
enum AppointmentDateOrigin {
  /// The next-visit date written on the linked record.
  documentExact('document_exact'),

  /// Worked out from the record's interval ("review after 4 weeks",
  /// counted from the record's date) and saved unchanged.
  documentSuggested('document_suggested'),

  /// Chosen by the user.
  user('user');

  const AppointmentDateOrigin(this.dbValue);

  final String dbValue;

  static AppointmentDateOrigin? fromDb(String? value) => values.where((o) => o.dbValue == value).firstOrNull;
}

/// Where [date] came from, given the linked record's follow-up
/// information:
/// - the record's written next-visit date (same day) -> documentExact;
/// - the date suggested from its interval (same day) -> documentSuggested;
/// - anything else -> user.
/// Used when upgrading to v14 for appointments saved before the origin
/// was stored (new appointments store it when saved).
AppointmentDateOrigin deriveAppointmentDateOrigin({
  required DateTime date,
  DateTime? followUpDate,
  FollowUpInfo info = const FollowUpInfo(),
  DateTime? documentDate,
}) {
  final day = dateOnly(date);
  if (followUpDate != null && dateOnly(followUpDate) == day) return AppointmentDateOrigin.documentExact;
  if (info.kind == FollowUpKind.interval || info.kind == FollowUpKind.uncertain) {
    final s = suggestedFollowUpDate(info, documentDate);
    if (s != null && dateOnly(s) == day) return AppointmentDateOrigin.documentSuggested;
  }
  return AppointmentDateOrigin.user;
}

/// "Linked record: Prescription — 15 Sep 2026". Never just "From: …":
/// a linked record does not mean the date came from it.
String linkedRecordLine(String label, {AppLocalizations? l10n}) => (l10n ?? currentL10n).apptLinkedRecord(label);

/// "Date from the document" / "Suggested from “Review after 4 weeks”" /
/// "Date chosen by you". [basis] is the interval sentence of the linked
/// record when known ("Review after 4 weeks"); without it the suggested
/// wording is general. Null when the origin is not known (nothing is
/// guessed).
String? dateOriginLine(AppointmentDateOrigin? origin, {String? basis, AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  return switch (origin) {
    AppointmentDateOrigin.documentExact => l.apptDateOriginExact,
    AppointmentDateOrigin.documentSuggested =>
      basis == null || basis.trim().isEmpty ? l.apptDateOriginSuggestedGeneral : l.apptDateOriginSuggested(basis.trim()),
    AppointmentDateOrigin.user => l.apptDateOriginUser,
    null => null,
  };
}
