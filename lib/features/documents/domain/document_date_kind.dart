/// What kind of date a document's date is, from the label printed next to
/// it (schema v18, `documents.document_date_kind`). Null (not a value of
/// this enum) means unknown: records saved before v18, dates read without
/// a label, and dates the user typed without choosing a kind.
///
/// Set only from a label actually read on the document, or chosen by the
/// user. Never inferred from the document type.
enum DocumentDateKind {
  /// "Collected on", "Sample collected", "Collection date", "Sample date".
  collection('collection'),

  /// "Reported on", "Report date", "Reported".
  report('report'),

  /// "Visit date", "Date of consultation", "OPD date".
  consultation('consultation'),

  /// "Prescription date", "Rx date".
  prescription('prescription'),

  /// "Bill date", "Invoice date", "Receipt date".
  bill('bill'),

  /// "Appointment date".
  appointment('appointment'),

  /// A plain "Date:" printed on the document.
  issue('issue');

  const DocumentDateKind(this.dbValue);

  /// Stored value; never rename.
  final String dbValue;

  /// The kind stored as [value]; null for null or an unknown value.
  static DocumentDateKind? fromDb(String? value) =>
      value == null ? null : values.where((k) => k.dbValue == value).firstOrNull;

  /// The kind meant by a printed date label ("Collected on", "Date"),
  /// compared case-insensitively; null when the label does not say.
  static DocumentDateKind? fromPrintedLabel(String? label) {
    if (label == null) return null;
    final l = label.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'[\s:.\-–]+$'), '').trim();
    return _labels[l];
  }

  static const _labels = {
    'collected': collection,
    'collected on': collection,
    'collection date': collection,
    'sample collected': collection,
    'sample collected on': collection,
    'sample collection date': collection,
    'sample date': collection,
    'specimen collected': collection,
    'specimen collected on': collection,
    'reported': report,
    'reported on': report,
    'report date': report,
    'visit date': consultation,
    'date of visit': consultation,
    'date of consultation': consultation,
    'consultation date': consultation,
    'opd date': consultation,
    'prescription date': prescription,
    'rx date': prescription,
    'bill date': bill,
    'invoice date': bill,
    'receipt date': bill,
    'appointment date': appointment,
    'date': issue,
    'dt': issue,
  };
}
