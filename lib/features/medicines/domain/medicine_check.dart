/// The one rule for turning a medicine read by AI into a reminder. The check
/// screen and the repository both use it, so the screen can never allow
/// what the stored data would refuse.
///
/// - Name, dose and how often must be filled in.
/// - Strength and duration are optional: blank is stored as null, never
///   guessed (a circled number is not a duration).
/// - The user chooses the start date.
/// - The user ticks ONE box: "I checked all the above details against the
///   original prescription." It starts unticked, for every medicine, and is
///   cleared whenever a detail is changed afterwards.
/// - Whose record it is must be confirmed; a past or stopped medicine is
///   never activated; an old (or undated) prescription must be confirmed
///   as still current.
library;

/// The details the user is confirming.
class MedicineCheck {
  const MedicineCheck({
    required this.name,
    this.strength,
    required this.dose,
    required this.frequency,
    this.duration,
    required this.startDate,
    required this.verified,
  });

  final String name;
  final String? strength;
  final String dose;
  final String frequency;
  final String? duration;
  final DateTime? startDate;

  /// The single "I checked all the above details" box.
  final bool verified;
}

/// Why a medicine can't be activated yet.
enum MedicineCheckProblem {
  notAssigned,
  pastMedicine,
  missingName,
  missingDose,
  missingFrequency,
  missingStartDate,
  notVerified,
  notConfirmedCurrent,
}

/// Every reason [check] can't be activated; empty when it can.
List<MedicineCheckProblem> medicineCheckProblems(
  MedicineCheck check, {
  required bool assigned,
  required bool pastMedicine,
  required bool oldPrescription,
  required bool confirmedCurrent,
}) =>
    [
      if (!assigned) MedicineCheckProblem.notAssigned,
      if (pastMedicine) MedicineCheckProblem.pastMedicine,
      if (check.name.trim().isEmpty) MedicineCheckProblem.missingName,
      if (check.dose.trim().isEmpty) MedicineCheckProblem.missingDose,
      if (check.frequency.trim().isEmpty) MedicineCheckProblem.missingFrequency,
      if (check.startDate == null) MedicineCheckProblem.missingStartDate,
      if (!check.verified) MedicineCheckProblem.notVerified,
      if (oldPrescription && !confirmedCurrent) MedicineCheckProblem.notConfirmedCurrent,
    ];

/// The check failed: nothing was confirmed.
class MedicineCheckException implements Exception {
  const MedicineCheckException(this.problems);

  final List<MedicineCheckProblem> problems;

  @override
  String toString() => 'MedicineCheckException(${problems.map((p) => p.name).join(', ')})';
}

/// A prescription older than this (or without a date) asks "is it still
/// current?" before a reminder is set up.
const oldPrescriptionAge = Duration(days: 30);

bool isOldPrescription(DateTime? documentDate, DateTime now) =>
    documentDate == null || now.difference(documentDate) > oldPrescriptionAge;
