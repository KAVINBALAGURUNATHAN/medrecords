import '../../appointments/domain/appointment.dart';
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

  /// The report ("Reported") date printed on a lab report.
  reportDate,

  /// The bill / transaction date.
  billDate,

  /// The day of an appointment.
  appointmentDate,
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

/// Relevant date of a document, per category:
/// - lab tests: report date, else the date printed on the document;
/// - bills: the bill date (the document date);
/// - appointment slips, prescriptions and others: the printed date.
/// Never [MedicalDocument.createdAt].
RelevantDate relevantDateOfDocument(MedicalDocument doc) =>
    relevantDateFor(RecordCategory.of(doc), documentDate: doc.documentDate, reportDate: doc.reportDate);

/// Same rule from raw values (used by queries).
RelevantDate relevantDateFor(RecordCategory category, {DateTime? documentDate, DateTime? reportDate}) =>
    switch (category) {
      RecordCategory.labTests => reportDate != null
          ? RelevantDate(_day(reportDate), DateKind.reportDate)
          : RelevantDate(_day(documentDate), DateKind.printedOnDocument),
      RecordCategory.billsReceipts => RelevantDate(_day(documentDate), DateKind.billDate),
      RecordCategory.appointments ||
      RecordCategory.prescriptionsMedicines ||
      RecordCategory.otherRecords =>
        RelevantDate(_day(documentDate), DateKind.printedOnDocument),
    };

/// An appointment is filed under its own day.
RelevantDate relevantDateOfAppointment(Appointment a) => RelevantDate(_day(a.date), DateKind.appointmentDate);
