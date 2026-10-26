import 'package:flutter/widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/medical_details.dart';
import '../domain/hospital.dart';
import '../domain/record_browse.dart';
import '../domain/record_category.dart';

/// Names, hints and icons of the browse categories.
extension RecordCategoryLabels on RecordCategory {
  String label(AppLocalizations l) => switch (this) {
        RecordCategory.labReports => l.recCatLabTests,
        RecordCategory.imaging => l.recCatImaging,
        RecordCategory.prescriptions => l.recCatPrescriptions,
        RecordCategory.consultations => l.recCatConsultations,
        RecordCategory.dischargeSummaries => l.recCatDischarge,
        RecordCategory.vaccinations => l.recCatVaccinations,
        RecordCategory.billsReceipts => l.recCatBills,
        RecordCategory.otherDocuments => l.recCatOther,
      };

  String hint(AppLocalizations l) => switch (this) {
        RecordCategory.labReports => l.recCatLabTestsHint,
        RecordCategory.imaging => l.recCatImagingHint,
        RecordCategory.prescriptions => l.recCatPrescriptionsHint,
        RecordCategory.consultations => l.recCatConsultationsHint,
        RecordCategory.dischargeSummaries => l.recCatDischargeHint,
        RecordCategory.vaccinations => l.recCatVaccinationsHint,
        RecordCategory.billsReceipts => l.recCatBillsHint,
        RecordCategory.otherDocuments => l.recCatOtherHint,
      };

  IconData get icon => switch (this) {
        RecordCategory.labReports => AppIcons.science,
        RecordCategory.imaging => AppIcons.documentScanner,
        RecordCategory.prescriptions => AppIcons.medication,
        RecordCategory.consultations => AppIcons.medicalServices,
        RecordCategory.dischargeSummaries => AppIcons.localHospital,
        RecordCategory.vaccinations => AppIcons.vaccines,
        RecordCategory.billsReceipts => AppIcons.receiptLong,
        RecordCategory.otherDocuments => AppIcons.description,
      };
}

/// "Report date", "Bill date", ...
String dateKindLabel(DateKind kind, AppLocalizations l) => switch (kind) {
      DateKind.collectionDate => l.recKindCollection,
      DateKind.reportDate => l.recKindReport,
      DateKind.billDate => l.recKindBill,
      DateKind.appointmentDate => l.recKindAppointment,
      DateKind.printedOnDocument => l.recKindPrinted,
      DateKind.consultationDate => l.recKindConsultation,
      DateKind.prescriptionDate => l.recKindPrescription,
      DateKind.studyDate => l.recKindStudy,
      DateKind.dischargeDate => l.recKindDischarge,
      DateKind.admissionDate => l.dsAdmissionDate,
    };

/// "Collection date", "Consultation date", "Date on document" (issue).
String documentDateKindLabel(DocumentDateKind kind, AppLocalizations l) => switch (kind) {
      DocumentDateKind.collection => l.recKindCollection,
      DocumentDateKind.report => l.recKindReport,
      DocumentDateKind.consultation => l.recKindConsultation,
      DocumentDateKind.prescription => l.recKindPrescription,
      DocumentDateKind.bill => l.recKindBill,
      DocumentDateKind.appointment => l.recKindAppointment,
      DocumentDateKind.study => l.recKindStudy,
      DocumentDateKind.discharge => l.recKindDischarge,
      DocumentDateKind.issue => l.recKindPrinted,
    };

/// How a diagnosis is printed: on admission / provisional / final.
String diagnosisStageLabel(DiagnosisStage stage, AppLocalizations l) => switch (stage) {
      DiagnosisStage.admission => l.dsStageAdmission,
      DiagnosisStage.provisional => l.dsStageProvisional,
      DiagnosisStage.finalDiagnosis => l.dsStageFinal,
    };

/// How a document's details were read; null when nothing to say.
String? extractionLabel(ExtractionSource? source, ExtractionEngine? engine, AppLocalizations l) {
  if (engine == ExtractionEngine.cloudAi) return l.recSourceCloud;
  return switch (source) {
    ExtractionSource.pdfText => l.recSourcePdf,
    ExtractionSource.ocr => l.recSourceOcr,
    ExtractionSource.manual => l.recSourceManual,
    null => null,
  };
}

/// "Apollo Hospital 12 Jan 2026" for a visit chip; "Visit" when neither
/// hospital nor date is known.
String visitShortName(String? hospitalName, DateTime? date, AppLocalizations l) {
  final parts = [
    if (hospitalName != null && hospitalName.trim().isNotEmpty) hospitalName.trim(),
    if (date != null) formatShortDate(date),
  ];
  return parts.isEmpty ? l.recVisitUnnamed : parts.join(' ');
}

/// "Apollo Hospital, Chennai" (location only when known).
String hospitalDisplayName(Hospital h) =>
    h.location == null || h.location!.trim().isEmpty ? h.name : '${h.name}, ${h.location}';

/// Name of a hospital bucket ("Hospital not known" for the unknown one).
String bucketName(HospitalBucket b, AppLocalizations l) => b.isUnknown ? l.recHospitalUnknown : (b.name ?? '');
