import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import 'dose_time.dart';
import 'medication_plan.dart';
import 'schedule_suggestions.dart';

/// A setup-sheet draft pre-filled from a prescription, plus what was
/// suggested (so the sheet can mark it as a suggestion).
class PrescriptionPrefill {
  const PrescriptionPrefill({required this.draft, required this.schedule, required this.suggestedEndDate});

  final MedicationPlanDraft draft;
  final ScheduleSuggestion schedule;

  /// True when the end date was worked out from the written duration.
  final bool suggestedEndDate;
}

/// Name, dosage and instructions copied as written; times and end date
/// only suggested from the written frequency and duration. The start date
/// is the prescription date (today when it has none). Suggested parts of
/// the day use the user's [usual] times.
PrescriptionPrefill prefillFromPrescription(
  MedicalDocument doc,
  Medicine m, {
  required DateTime today,
  UsualTimes usual = UsualTimes.defaults,
}) {
  final schedule = suggestSchedule(m.frequency, dosage: m.dosage);
  final end = suggestEndDate(m.duration, doc.documentDate);
  return PrescriptionPrefill(
    draft: MedicationPlanDraft(
      personId: doc.personId,
      documentId: doc.id,
      medicineName: m.name,
      dosage: m.dosage,
      instructions: m.instructions,
      startDate: dateOnly(doc.documentDate ?? today),
      endDate: end,
      times: DoseTime.normalize(schedule.times.map(usual.remap)),
      asNeeded: schedule.asNeeded,
    ),
    schedule: schedule,
    suggestedEndDate: end != null,
  );
}

/// A medicine on a recent prescription that has no plan yet.
class RecentPrescribedMedicine {
  const RecentPrescribedMedicine(this.document, this.medicine);
  final MedicalDocument document;
  final Medicine medicine;
}

/// Days back from today that a prescription counts as recent (as in the
/// doctor summary).
const recentPrescriptionDays = 180;

bool sameMedicine(String a, String b) => a.trim().toLowerCase() == b.trim().toLowerCase();

/// Medicines from prescriptions dated in the last [recentPrescriptionDays]
/// days that are not yet in a plan (matched by prescription and name),
/// newest prescription first.
List<RecentPrescribedMedicine> recentlyPrescribed(
  List<MedicalDocument> documents,
  List<MedicationPlan> plans, {
  required DateTime now,
}) {
  final today = dateOnly(now);
  final from = DateTime(today.year, today.month, today.day - recentPrescriptionDays);
  final docs = documents
      .where((d) =>
          d.type == DocumentType.prescription &&
          d.medicines.isNotEmpty &&
          d.documentDate != null &&
          !dateOnly(d.documentDate!).isBefore(from) &&
          !dateOnly(d.documentDate!).isAfter(today))
      .toList()
    ..sort((a, b) => b.documentDate!.compareTo(a.documentDate!));
  return [
    for (final d in docs)
      for (final m in d.medicines)
        if (!plans.any((p) => p.documentId == d.id && sameMedicine(p.medicineName, m.name)))
          RecentPrescribedMedicine(d, m),
  ];
}
