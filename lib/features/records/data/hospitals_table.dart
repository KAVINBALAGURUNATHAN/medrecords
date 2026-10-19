import 'package:drift/drift.dart';

import '../../documents/data/documents_table.dart';

/// A hospital, clinic or lab (v15). Shared by the whole family: a
/// hospital is not patient data. Records keep the name exactly as printed
/// in their own `hospital` text; this row only groups them.
@DataClassName('HospitalRow')
class Hospitals extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Display name (the first name seen, or as the user renamed it).
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get location => text().nullable()();

  /// hospitalMatchKey(name): names with the same key are the same
  /// hospital.
  TextColumn get matchKey => text().unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// One visit of one patient to a hospital (v15), created by the user
/// (never automatically). Documents and appointments of the SAME person
/// can be linked to it.
@DataClassName('HospitalVisitRow')
@TableIndex(name: 'hospital_visits_person_id_idx', columns: {#personId})
@TableIndex(name: 'hospital_visits_hospital_id_idx', columns: {#hospitalId})
@TableIndex(name: 'hospital_visits_person_date_idx', columns: {#personId, #visitDate})
class HospitalVisits extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The patient. Deleting the person deletes their visits (linked
  /// records stay, unlinked).
  IntColumn get personId => integer().references(People, #id, onDelete: KeyAction.cascade)();
  IntColumn get hospitalId => integer().nullable().references(Hospitals, #id, onDelete: KeyAction.setNull)();

  /// Day of the visit (midnight, local); null = not known.
  DateTimeColumn get visitDate => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
