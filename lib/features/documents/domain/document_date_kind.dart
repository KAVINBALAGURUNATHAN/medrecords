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

  /// "Study date", "Date of study", "Exam date", "Scan date" (scans).
  study('study'),

  /// "Date of discharge", "Discharge date", "Discharged on".
  discharge('discharge'),

  /// A plain "Date:" printed on the document.
  issue('issue');

  const DocumentDateKind(this.dbValue);

  /// Stored value; never rename.
  final String dbValue;

  /// The kind stored as [value]; null for null or an unknown value.
  static DocumentDateKind? fromDb(String? value) =>
      value == null ? null : values.where((k) => k.dbValue == value).firstOrNull;

  /// The kind meant by a printed date label ("Collected on", "Date"); null
  /// when the label does not say. The ONE label table, shared by the rule
  /// extractor and the AI readers (whose verbatim `date_label` is mapped
  /// here). Tolerant of case, spacing and surrounding punctuation ("VISIT
  /// DATE", "Visit Date :", "Date of Consultation-"), never of other words:
  /// "Date of birth", "Next visit date" and "Follow-up date" are no kind.
  static DocumentDateKind? fromPrintedLabel(String? label) {
    if (label == null) return null;
    return _labels[normalizeLabel(label)];
  }

  /// [label] lower-cased, with spaces collapsed, punctuation around it
  /// removed and "-"/"_" between words read as a space.
  static String normalizeLabel(String label) => label
      .toLowerCase()
      .replaceAll(RegExp(r'(?<=[a-z])[\-_]+(?=[a-z])'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s:.\-–—,;|/()\[\]]+|[\s:.\-–—,;|/()\[\]]+$'), '')
      .trim();

  /// Every label in the table (normalised), longest first.
  static final List<String> knownLabels = _labels.keys.toList()..sort((a, b) => b.length.compareTo(a.length));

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
    'collected date': collection,
    'date of collection': collection,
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
    'study date': study,
    'date of study': study,
    'exam date': study,
    'examination date': study,
    'date of exam': study,
    'scan date': study,
    'date of scan': study,
    'date of discharge': discharge,
    'discharge date': discharge,
    'discharged on': discharge,
    'discharged': discharge,
    'date': issue,
    'dt': issue,
  };
}
