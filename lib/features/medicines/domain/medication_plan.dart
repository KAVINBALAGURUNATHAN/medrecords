import 'dose_time.dart';

/// Where a plan stands today.
enum PlanStatus { active, paused, finished }

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// A medicine the user chose to be reminded about. Every value was entered
/// or confirmed by the user.
class MedicationPlan {
  const MedicationPlan({
    required this.id,
    required this.medicineName,
    required this.startDate,
    required this.createdAt,
    this.personId,
    this.documentId,
    this.dosage,
    this.instructions,
    this.endDate,
    this.times = const [],
    this.asNeeded = false,
    this.active = true,
    this.doseLogFrom,
    this.sourceFindingId,
    this.sourcePage,
  });

  /// v25: the reading finding the user confirmed to start this plan, and
  /// the page of [documentId] it is on. Null for a plan added by hand.
  final int? sourceFindingId;
  final int? sourcePage;

  final int id;
  final int? personId;

  /// The prescription it was set up from; null when added by hand.
  final int? documentId;
  final String medicineName;
  final String? dosage;
  final String? instructions;
  final DateTime startDate;

  /// Last day of reminders; null = no end date.
  final DateTime? endDate;
  final List<DoseTime> times;

  /// SOS / PRN: never reminded.
  final bool asNeeded;

  /// False while paused or after "Course finished".
  final bool active;
  final DateTime createdAt;

  /// Doses planned before this are never counted as missed: when the plan
  /// was added, last resumed, or the app first kept a dose log. Null =
  /// [createdAt].
  final DateTime? doseLogFrom;

  /// See [doseLogFrom].
  DateTime get countsDosesFrom => doseLogFrom ?? createdAt;

  /// Finished when its last day has passed, or it was stopped on or after
  /// its last day ("Course finished" sets the end date to that day).
  PlanStatus statusOn(DateTime now) {
    final today = dateOnly(now);
    final end = endDate == null ? null : dateOnly(endDate!);
    if (end != null && (end.isBefore(today) || (!active && !end.isAfter(today)))) {
      return PlanStatus.finished;
    }
    return active ? PlanStatus.active : PlanStatus.paused;
  }

  /// True when this plan should currently produce reminders.
  bool remindsOn(DateTime now) =>
      statusOn(now) == PlanStatus.active && !asNeeded && times.isNotEmpty;

  MedicationPlanDraft toDraft() => MedicationPlanDraft(
        personId: personId,
        documentId: documentId,
        medicineName: medicineName,
        dosage: dosage,
        instructions: instructions,
        startDate: startDate,
        endDate: endDate,
        times: times,
        asNeeded: asNeeded,
        sourceFindingId: sourceFindingId,
        sourcePage: sourcePage,
      );
}

/// What the user confirmed in the setup sheet.
class MedicationPlanDraft {
  const MedicationPlanDraft({
    required this.medicineName,
    required this.startDate,
    this.personId,
    this.documentId,
    this.dosage,
    this.instructions,
    this.endDate,
    this.times = const [],
    this.asNeeded = false,
    this.sourceFindingId,
    this.sourcePage,
  });

  final int? personId;
  final int? documentId;

  /// v25: set only when the plan is started from a confirmed reading
  /// finding; written when the plan is added and never changed after.
  final int? sourceFindingId;
  final int? sourcePage;
  final String medicineName;
  final String? dosage;
  final String? instructions;
  final DateTime startDate;
  final DateTime? endDate;
  final List<DoseTime> times;
  final bool asNeeded;

  /// This draft for [personId], linked to record [documentId] and the
  /// confirmed finding [findingId] on [page].
  MedicationPlanDraft withSource({required int? personId, required int documentId, required int findingId, int? page}) =>
      MedicationPlanDraft(
        medicineName: medicineName,
        startDate: startDate,
        personId: personId,
        documentId: documentId,
        dosage: dosage,
        instructions: instructions,
        endDate: endDate,
        times: times,
        asNeeded: asNeeded,
        sourceFindingId: findingId,
        sourcePage: page,
      );
}
