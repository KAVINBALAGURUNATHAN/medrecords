import '../../../core/config/app_features.dart';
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
  /// ("Lab Report", the default) is shown in the user's language; a blank
  /// title shows the type name. Never a test group or panel name.
  String displayTitle(String title) =>
      AppFeatures.fileOnlyRecords || title.trim().isEmpty || title.trim().toLowerCase() == label.toLowerCase() ? displayLabel : title;

  static DocumentType fromName(String name) => DocumentType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => DocumentType.other,
      );

  /// Canonical identifier for APIs and the cloud reader schema
  /// ("discharge_summary", "lab_report"): [name] in snake case. The stored
  /// value stays [name] ("dischargeSummary"); nothing is rewritten.
  String get canonicalId => name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

  /// The type for a stored [name] or a [canonicalId] (both accepted);
  /// null when it is neither.
  static DocumentType? fromId(String id) =>
      DocumentType.values.where((t) => t.name == id || t.canonicalId == id).firstOrNull;
}
