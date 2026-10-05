import 'package:drift/drift.dart';

import '../../documents/data/documents_table.dart';

/// One emergency card per family member (v8). Every value is typed by the
/// user and stored exactly as entered; nothing here is extracted or guessed.
@DataClassName('EmergencyInfoRow')
class EmergencyInfo extends Table {
  @override
  String get tableName => 'emergency_info';

  /// Deleting the person deletes their card.
  IntColumn get personId =>
      integer().references(People, #id, onDelete: KeyAction.cascade)();

  /// BloodGroup.label: A+, A-, B+, B-, AB+, AB-, O+, O- or Unknown.
  // Drift's documented way to CHECK a column against itself.
  // ignore: recursive_getters
  TextColumn get bloodGroup => text().nullable().check(bloodGroup.isIn(
        const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown'],
      ))();
  TextColumn get allergies => text().nullable()();

  /// The user's own list, e.g. "Type 2 diabetes".
  TextColumn get conditions => text().nullable()();
  TextColumn get implantsDevices => text().nullable()();
  TextColumn get emergencyContact1Name => text().named('emergency_contact_1_name').nullable()();
  TextColumn get emergencyContact1Phone => text().named('emergency_contact_1_phone').nullable()();
  TextColumn get emergencyContact1Relation => text().named('emergency_contact_1_relation').nullable()();
  TextColumn get emergencyContact2Name => text().named('emergency_contact_2_name').nullable()();
  TextColumn get emergencyContact2Phone => text().named('emergency_contact_2_phone').nullable()();
  TextColumn get emergencyContact2Relation => text().named('emergency_contact_2_relation').nullable()();
  TextColumn get doctorName => text().nullable()();
  TextColumn get doctorPhone => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {personId};
}
