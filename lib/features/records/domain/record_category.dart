import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_document.dart';

/// How records are grouped for browsing: Patient -> Category ->
/// Hospital/Clinic -> Date -> Records. Always worked out from the record's
/// document type (and, for doctor visits, whether it lists medicines);
/// never stored, so every existing record gets a category automatically
/// and values can be renamed freely. A record with an unknown or
/// low-confidence type is saved as [DocumentType.other] and so lands in
/// [otherDocuments]. Scheduled visits (the appointments table) are not
/// records: they live in Visit Schedule / Today, never in Records browse
/// or the Timeline.
enum RecordCategory {
  /// Lab reports.
  labReports,

  /// Scans and imaging reports (X-ray, ultrasound, CT, MRI ...).
  imaging,

  /// Prescriptions, and doctor visits that list medicines.
  prescriptions,

  /// Doctor visits / consultation notes without medicines.
  consultations,

  /// Discharge summaries.
  dischargeSummaries,

  /// Vaccination records.
  vaccinations,

  /// Bills, invoices and receipts.
  billsReceipts,

  /// Everything else: appointment slips, referrals, other and unknown.
  otherDocuments;

  /// The category of a document of [type].
  ///
  /// Decision for doctor visits: a doctor-visit record that lists at least
  /// one medicine is a prescription in practice (the doctor wrote
  /// medicines) and goes to [prescriptions]; one without medicines (notes,
  /// a visit summary) is a consultation note.
  static RecordCategory forType(DocumentType type, {required bool hasMedicines}) => switch (type) {
        DocumentType.labReport => labReports,
        DocumentType.scan => imaging,
        DocumentType.prescription => prescriptions,
        DocumentType.doctorVisit => hasMedicines ? prescriptions : consultations,
        DocumentType.dischargeSummary => dischargeSummaries,
        DocumentType.vaccination => vaccinations,
        DocumentType.invoice => billsReceipts,
        DocumentType.referral || DocumentType.appointment || DocumentType.other => otherDocuments,
      };

  static RecordCategory of(MedicalDocument doc) => forType(doc.type, hasMedicines: doc.medicines.isNotEmpty);
}

/// Which date a record is filed under, so the UI can label it.
enum DateKind {
  /// The date printed on the document.
  printedOnDocument,

  /// The sample collection date of a lab report.
  collectionDate,

  /// The report ("Reported") date printed on a lab report.
  reportDate,

  /// The bill / transaction date.
  billDate,

  /// The day of an appointment.
  appointmentDate,

  /// The consultation / visit date ("Visit date", "Date of consultation")
  /// of a prescription or doctor visit. Only from a printed label.
  consultationDate,

  /// The date printed as "Prescription date" / "Rx date".
  prescriptionDate,

  /// The date a scan was done ("Study date", "Exam date", "Scan date").
  /// Only from a printed label.
  studyDate,

  /// The discharge date ("Date of discharge") of a discharge summary.
  /// Only from a printed label.
  dischargeDate,

  /// The admission date ("DOA") of a discharge summary with neither a
  /// discharge date nor a printed date.
  admissionDate,
}

/// The date a record is filed under, and what kind of date it is. [date]
/// is null when the record has none: it then goes to the "date unknown"
/// group. The import (upload) date is NEVER used.
class RelevantDate {
  const RelevantDate(this.date, this.kind);

  /// Date only (midnight, local), or null = date unknown.
  final DateTime? date;

  /// The kind of date the record would carry; still set when [date] is
  /// null, so the UI can say "No report date".
  final DateKind kind;

  bool get isUnknown => date == null;

  @override
  bool operator ==(Object other) => other is RelevantDate && other.date == date && other.kind == kind;

  @override
  int get hashCode => Object.hash(date, kind);

  @override
  String toString() => 'RelevantDate($date, $kind)';
}

DateTime? _day(DateTime? d) => d == null ? null : DateTime(d.year, d.month, d.day);

/// When the medical event of a document happened, per category. The one
/// rule shared by the Timeline, Records browse, search results and Health:
/// - lab tests: the date of the test ([documentDate]: the extractors put
///   the sample collection date there, and the "Reported" date apart in
///   [reportDate]), else the report date. A lab report's date is called
///   the collection date only when a separate, different report date was
///   also stored (then it can only have come from a collection label);
///   when the two are the same day it is the report date; a lone date is
///   just the date on the document;
/// - bills: the bill date (the document date);
/// - appointment slips: the appointment date the slip states (kept as its
///   follow-up date), else the printed date;
/// - discharge summaries: the discharge date (v19, kept apart from the
///   printed date), else the printed date as below;
/// - prescriptions, doctor visits and others: the printed date, and
///   nothing else when there is none (never the report or follow-up date).
/// When the kind of the document date is known (v18,
/// [MedicalDocument.documentDateKind], from the printed label), the same
/// date is filed but labelled by that kind: collection -> "Collection
/// date", report -> "Report date", consultation -> "Consultation date",
/// prescription -> "Prescription date", bill -> "Bill date", appointment
/// -> "Appointment date", study (a scan's "Study date") -> "Study date",
/// discharge ("Date of discharge") -> "Discharge date", issue (a plain
/// "Date:") -> "Date on document".
/// A null kind (records saved before v18, unlabelled dates) keeps the
/// rules above unchanged.
/// Never [MedicalDocument.createdAt] (the upload date): a record without a
/// stored date is "date unknown".
RelevantDate relevantDateOfDocument(MedicalDocument doc) => relevantDateFor(
      RecordCategory.of(doc),
      type: doc.type,
      documentDate: doc.documentDate,
      documentDateKind: doc.documentDateKind,
      reportDate: doc.reportDate,
      followUpDate: doc.followUpDate,
      dischargeDate: doc.discharge?.dischargeDate,
      admissionDate: doc.discharge?.admissionDate,
    );

/// Same rule from raw values (used by queries).
RelevantDate relevantDateFor(
  RecordCategory category, {
  DocumentType? type,
  DateTime? documentDate,
  DocumentDateKind? documentDateKind,
  DateTime? reportDate,
  DateTime? followUpDate,
  DateTime? dischargeDate,
  DateTime? admissionDate,
}) {
  // A discharge summary is filed under its discharge date when known; with
  // neither that nor a printed date, under its admission date (DOA).
  if (type == DocumentType.dischargeSummary) {
    if (dischargeDate != null) return RelevantDate(_day(dischargeDate), DateKind.dischargeDate);
    if (documentDate == null && admissionDate != null) {
      return RelevantDate(_day(admissionDate), DateKind.admissionDate);
    }
  }
  final printed = _day(documentDate), report = _day(reportDate);
  final known = _labelled(documentDateKind);
  // Appointment slips (filed under Other documents) keep their own rule.
  final slip = type == DocumentType.appointment;
  // A known kind labels the printed date; which date is filed is the same
  // as for an unknown kind. An appointment slip's stated appointment day
  // still wins over its printed date.
  if (printed != null && known != null && !(slip && followUpDate != null)) {
    return RelevantDate(printed, known);
  }
  if (slip) {
    return followUpDate != null
        ? RelevantDate(_day(followUpDate), DateKind.appointmentDate)
        : RelevantDate(printed, DateKind.printedOnDocument);
  }
  return switch (category) {
    RecordCategory.labReports || RecordCategory.imaging => printed == null
        ? RelevantDate(report, DateKind.reportDate)
        : printed == report
            ? RelevantDate(printed, DateKind.reportDate)
            : RelevantDate(
                printed,
                type == DocumentType.labReport && report != null
                    ? DateKind.collectionDate
                    : DateKind.printedOnDocument,
              ),
    RecordCategory.billsReceipts => RelevantDate(printed, DateKind.billDate),
    RecordCategory.prescriptions ||
    RecordCategory.consultations ||
    RecordCategory.dischargeSummaries ||
    RecordCategory.vaccinations ||
    RecordCategory.otherDocuments =>
      RelevantDate(printed, DateKind.printedOnDocument),
  };
}

DateKind? _labelled(DocumentDateKind? kind) => switch (kind) {
      null => null,
      DocumentDateKind.collection => DateKind.collectionDate,
      DocumentDateKind.report => DateKind.reportDate,
      DocumentDateKind.consultation => DateKind.consultationDate,
      DocumentDateKind.prescription => DateKind.prescriptionDate,
      DocumentDateKind.bill => DateKind.billDate,
      DocumentDateKind.appointment => DateKind.appointmentDate,
      DocumentDateKind.study => DateKind.studyDate,
      DocumentDateKind.discharge => DateKind.dischargeDate,
      DocumentDateKind.issue => DateKind.printedOnDocument,
    };

/// Newest event first; records without a date last. Ties keep a stable
/// order: newest id first. Never ordered by upload date.
int compareByEventDate(RelevantDate a, int aId, RelevantDate b, int bId) {
  final da = a.date, db = b.date;
  if (da != db) {
    if (da == null) return 1;
    if (db == null) return -1;
    return db.compareTo(da);
  }
  return bId.compareTo(aId);
}

/// Marker for the group of documents whose event date is not known.
class UndatedSection {
  const UndatedSection();
}

/// The timeline's order: documents by when the medical event happened
/// ([relevantDateOfDocument]: report / collection / bill / appointment /
/// printed date), newest first, ties newest id first. Documents only:
/// scheduled visits live in Visit Schedule / Today. Documents with
/// no stored date go to a separate "Date not known" section at the end,
/// by title. The upload date is never used to place an entry. Items are
/// month starts ([DateTime]), [UndatedSection] and [MedicalDocument]s;
/// shared by the Timeline and Search.
List<Object> timelineEntries(List<MedicalDocument> documents) {
  // Each record once, whatever lists it came from.
  final seen = <int>{};
  final withDates = [
    for (final d in documents)
      if (seen.add(d.id)) (relevantDateOfDocument(d), d),
  ]..sort((a, b) => compareByEventDate(a.$1, a.$2.id, b.$1, b.$2.id));
  final dated = [
    for (final (r, d) in withDates)
      if (r.date case final date?) (date, d),
  ];
  final undated = [
    for (final (r, d) in withDates)
      if (r.isUnknown) d,
  ];
  undated.sort((a, b) {
    final t = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return t != 0 ? t : b.id.compareTo(a.id);
  });
  final items = <Object>[];
  DateTime? month;
  for (final (d, item) in dated) {
    if (month == null || month.year != d.year || month.month != d.month) {
      month = DateTime(d.year, d.month);
      items.add(month);
    }
    items.add(item);
  }
  if (undated.isNotEmpty) {
    items.add(const UndatedSection());
    items.addAll(undated);
  }
  return items;
}
