import '../../appointments/domain/appointment.dart';
import '../../documents/domain/medical_document.dart';

/// A hospital, clinic or lab, shared by the whole family.
class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    required this.matchKey,
    this.location,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String? location;

  /// hospitalMatchKey of [name].
  final String matchKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Hospital && other.id == id && other.name == name && other.location == location;

  @override
  int get hashCode => Object.hash(id, name, location);

  @override
  String toString() => 'Hospital($id, $name)';
}

/// A hospital close to a typed name, for "Did you mean ...?" suggestions.
class HospitalSuggestion {
  const HospitalSuggestion(this.hospital, this.distance);
  final Hospital hospital;

  /// 0 = same match key (would be reused by findOrCreate).
  final int distance;
}

/// One patient's visit to a hospital, created by the user.
class HospitalVisit {
  const HospitalVisit({
    required this.id,
    required this.personId,
    this.hospitalId,
    this.visitDate,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int personId;
  final int? hospitalId;

  /// Day of the visit (midnight, local); null = not known.
  final DateTime? visitDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Everything linked to one visit (all of the visit's person).
class HospitalVisitContents {
  const HospitalVisitContents({required this.visit, required this.documents, required this.appointments});
  final HospitalVisit visit;

  /// Without extracted text (as in lists); newest document date first.
  final List<MedicalDocument> documents;
  final List<Appointment> appointments;
}

/// Records of one person at one hospital on one relevant date that are
/// not in any visit yet: a SUGGESTION to group them; nothing is created.
class VisitSuggestion {
  const VisitSuggestion({
    required this.personId,
    required this.hospitalId,
    required this.date,
    required this.documentIds,
    required this.appointmentIds,
  });

  final int personId;
  final int hospitalId;
  final DateTime date;
  final List<int> documentIds;
  final List<int> appointmentIds;

  int get recordCount => documentIds.length + appointmentIds.length;
}

/// Renaming would give a hospital the same match key as another one; the
/// UI should offer to merge them instead.
class HospitalNameConflictException implements Exception {
  const HospitalNameConflictException(this.existingHospitalId);
  final int existingHospitalId;

  @override
  String toString() => 'HospitalNameConflictException($existingHospitalId)';
}

/// A record and a visit belong to different patients (or the record to
/// no one). Records are never linked across patients.
class CrossPatientLinkException implements Exception {
  const CrossPatientLinkException(this.message);
  final String message;

  @override
  String toString() => 'CrossPatientLinkException($message)';
}

/// Hospitals shared by the family.
abstract interface class HospitalRepository {
  /// All hospitals, by name. Emits again on every change.
  Stream<List<Hospital>> watchAll();

  Future<Hospital?> findById(int id);

  /// The hospital with the same match key as [name] (returned unchanged),
  /// or a new one named [name] (trimmed) at [location]. Throws
  /// ArgumentError for a blank name.
  Future<Hospital> findOrCreate(String name, {String? location});

  /// Hospitals whose match key equals or is close to [name]'s (small edit
  /// distance), closest first. For suggestions only.
  Future<List<HospitalSuggestion>> similar(String name);

  /// Changes the display name (and its match key) and location. Throws
  /// [HospitalNameConflictException] when another hospital has that key.
  /// Records keep their printed hospital text.
  Future<Hospital> edit(int id, {required String name, String? location});

  /// Moves every document, appointment and visit of [sourceIds] to
  /// [targetId] and removes the sources. Printed texts are unchanged.
  Future<void> merge(List<int> sourceIds, int targetId);

  /// Removes the hospital; its records and visits stay, with no hospital.
  Future<void> delete(int id);
}

/// Hospital visits. Linking enforces that a record and a visit belong to
/// the same person.
abstract interface class HospitalVisitRepository {
  /// Throws ArgumentError when [personId] does not exist.
  Future<HospitalVisit> create({required int personId, int? hospitalId, DateTime? visitDate, String? notes});

  Future<HospitalVisit?> findById(int id);

  /// Changes hospital, date and notes (never the person).
  Future<HospitalVisit> edit(int id, {int? hospitalId, DateTime? visitDate, String? notes});

  /// The visit's person's visits, newest visit date first (unknown last).
  Stream<List<HospitalVisit>> watchForPerson(int personId);

  /// Throws [CrossPatientLinkException] unless the document belongs to
  /// the visit's person.
  Future<void> linkDocument(int visitId, int documentId);
  Future<void> unlinkDocument(int documentId);

  /// Throws [CrossPatientLinkException] unless the appointment belongs to
  /// the visit's person.
  Future<void> linkAppointment(int visitId, int appointmentId);
  Future<void> unlinkAppointment(int appointmentId);

  Future<HospitalVisitContents?> contents(int visitId);

  /// Groups of 2 or more of [personId]'s records with the same hospital
  /// and the same relevant date, none in a visit yet. Newest first.
  Future<List<VisitSuggestion>> suggestVisits(int personId);

  /// Removes the visit only; its records stay, unlinked.
  Future<void> delete(int id);
}
