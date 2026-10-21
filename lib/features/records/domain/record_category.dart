import '../../appointments/domain/appointment.dart';
import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_document.dart';

/// How records are grouped for browsing: Patient -> Category ->
/// Hospital/Clinic -> Date -> Records. Worked out from the record (no
/// table); persisted nowhere, so values can be renamed freely.
enum RecordCategory {
  /// Lab reports and scans / imaging.
  labTests,

  /// Bills, invoices and receipts.
  billsReceipts,

  /// Appointments (the appointments table) and appointment-slip documents.
  appointments,

  /// Prescriptions, and doctor visits that list medicines.
  prescriptionsMedicines,

  /// Everything else: discharge summaries, vaccinations, referrals,
  /// doctor visits without medicines, other.
  otherRecords;

  /// The category of a document of [type].
  ///
  /// Decision for doctor visits: a doctor-visit record that lists at least
  /// one medicine is a prescription in practice (the doctor wrote
  /// medicines) and goes to [prescriptionsMedicines]; one without
  /// medicines (notes, a referral letter, a visit summary) goes to
  /// [otherRecords].
  static RecordCategory forType(DocumentType type, {required bool hasMedicines}) => switch (type) {
        DocumentType.labReport || DocumentType.scan => labTests,
        DocumentType.invoice => billsReceipts,
        DocumentType.appointment => appointments,
        DocumentType.prescription => prescriptionsMedicines,
        DocumentType.doctorVisit => hasMedicines ? prescriptionsMedicines : otherRecords,
        DocumentType.dischargeSummary ||
        DocumentType.vaccination ||
        DocumentType.referral ||
        DocumentType.other =>
          otherRecords,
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
    );

/// Same rule from raw values (used by queries).
RelevantDate relevantDateFor(
  RecordCategory category, {
  DocumentType? type,
  DateTime? documentDate,
  DocumentDateKind? documentDateKind,
  DateTime? reportDate,
  DateTime? followUpDate,
}) {
  final printed = _day(documentDate), report = _day(reportDate);
  final known = _labelled(documentDateKind);
  // A known kind labels the printed date; which date is filed is the same
  // as for an unknown kind. An appointment slip's stated appointment day
  // still wins over its printed date.
  if (printed != null && known != null && !(category == RecordCategory.appointments && followUpDate != null)) {
    return RelevantDate(printed, known);
  }
  return switch (category) {
    RecordCategory.labTests => printed == null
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
    RecordCategory.appointments => followUpDate != null
        ? RelevantDate(_day(followUpDate), DateKind.appointmentDate)
        : RelevantDate(printed, DateKind.printedOnDocument),
    RecordCategory.prescriptionsMedicines ||
    RecordCategory.otherRecords =>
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

/// An appointment is filed under its own day.
RelevantDate relevantDateOfAppointment(Appointment a) => RelevantDate(_day(a.date), DateKind.appointmentDate);
