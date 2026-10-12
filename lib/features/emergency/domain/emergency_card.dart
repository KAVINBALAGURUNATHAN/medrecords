// What the emergency card shows for one person. Values typed by the user
// come from EmergencyDetails as entered; the only app-derived values are
// age / sex (latest as written in documents, with that date) and medicines
// (the user's active medicine plans, and recent prescriptions with their
// date). Nothing is guessed or interpreted.

import '../../documents/domain/medical_document.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../people/domain/person.dart';
import '../../summary/domain/doctor_summary.dart';
import 'emergency_details.dart';
import '../../../l10n/l10n.dart';

/// A medicine from an active medicine plan the user set up.
class CardMedicine {
  const CardMedicine({required this.name, this.dosage, this.instructions, this.asNeeded = false});

  final String name;
  final String? dosage;
  final String? instructions;
  final bool asNeeded;

  /// "1 tablet · after food · only when needed".
  String get details => [?dosage, ?instructions, if (asNeeded) currentL10n.emergOnlyWhenNeeded].join(' · ');
}

class EmergencyCard {
  const EmergencyCard({
    required this.person,
    required this.details,
    required this.age,
    required this.sex,
    required this.currentMedicines,
    required this.recentlyPrescribed,
  });

  /// Same window as the doctor summary.
  static const recentDays = DoctorSummary.medicineWindowDays;

  final Person person;

  /// What the user entered; empty when no card was saved yet.
  final EmergencyDetails details;

  /// Latest as written in a document, with that document's date.
  final WrittenValue? age;
  final WrittenValue? sex;

  /// From active medicine plans (not paused or finished).
  final List<CardMedicine> currentMedicines;

  /// From prescriptions dated in the last [recentDays] days, newest first,
  /// leaving out names already listed under [currentMedicines].
  final List<SummaryMedicine> recentlyPrescribed;

  /// "Asha (Mother)" or "Asha".
  String get displayName => person.displayName;

  /// True when there is nothing at all to show besides the name.
  bool get isEmpty =>
      details.isEmpty && age == null && sex == null && currentMedicines.isEmpty && recentlyPrescribed.isEmpty;

  static EmergencyCard build({
    required Person person,
    EmergencyDetails? details,
    required List<MedicalDocument> documents,
    required List<MedicationPlan> plans,
    required DateTime now,
  }) {
    final summary = DoctorSummary.build(
      documents: documents,
      subject: PersonFilter.person(person.id),
      person: person,
      now: now,
    );
    final current = [
      for (final p in plans)
        if (p.personId == person.id && p.statusOn(now) == PlanStatus.active)
          if (blankToNull(p.medicineName) case final name?)
            CardMedicine(
              name: name,
              dosage: blankToNull(p.dosage),
              instructions: blankToNull(p.instructions),
              asNeeded: p.asNeeded,
            ),
    ];
    final currentNames = {for (final m in current) m.name.toLowerCase()};
    final seen = <String>{};
    final recent = [
      for (final m in summary.medicines)
        if (!currentNames.contains(m.name.toLowerCase()) && seen.add('${m.name.toLowerCase()}|${m.prescribedOn}'))
          m,
    ];
    return EmergencyCard(
      person: person,
      details: (details ?? const EmergencyDetails()).normalized(),
      age: summary.age,
      sex: summary.sex,
      currentMedicines: current,
      recentlyPrescribed: recent,
    );
  }
}
