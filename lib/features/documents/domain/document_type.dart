import '../../../l10n/l10n.dart';

/// Kind of medical document. Persisted by [name], so renaming a value
/// requires a database migration; adding new values does not.
enum DocumentType {
  prescription('Prescription'),
  labReport('Lab Report'),
  doctorVisit('Doctor Visit'),
  scan('Scan / Imaging'),
  dischargeSummary('Discharge Summary'),
  appointment('Appointment'),
  invoice('Bill / Invoice'),
  vaccination('Vaccination'),
  referral('Referral'),
  other('Other');

  const DocumentType(this.label);

  /// English name: stored as the default title and matched against titles.
  final String label;

  /// The name in the user's language, for display.
  String get displayLabel {
    final l = currentL10n;
    return switch (this) {
      prescription => l.docTypePrescription,
      labReport => l.docTypeLabReport,
      doctorVisit => l.docTypeDoctorVisit,
      scan => l.docTypeScan,
      dischargeSummary => l.docTypeDischargeSummary,
      appointment => l.docTypeAppointment,
      invoice => l.docTypeInvoice,
      vaccination => l.docTypeVaccination,
      referral => l.docTypeReferral,
      other => l.docTypeOther,
    };
  }

  /// [title] for display: a title that only repeats the English type name
  /// ("Lab Report", the default) is shown in the user's language.
  String displayTitle(String title) => title.trim().toLowerCase() == label.toLowerCase() ? displayLabel : title;

  static DocumentType fromName(String name) => DocumentType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => DocumentType.other,
      );
}
