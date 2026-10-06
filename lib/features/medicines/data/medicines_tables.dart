import 'package:drift/drift.dart';

import '../../documents/data/documents_table.dart';

/// A medicine the user chose to be reminded about (v7). Every value was
/// entered or confirmed by the user; times are never invented by the app.
@DataClassName('MedicationPlanRow')
@TableIndex(name: 'medication_plans_person_id_idx', columns: {#personId})
@TableIndex(name: 'medication_plans_document_id_idx', columns: {#documentId})
class MedicationPlans extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Deleting the person keeps the plan (it becomes unassigned).
  IntColumn get personId => integer()
      .nullable()
      .references(People, #id, onDelete: KeyAction.setNull)();

  /// The prescription it came from; null for a medicine added by hand or
  /// when that record was deleted.
  IntColumn get documentId => integer()
      .nullable()
      .references(Documents, #id, onDelete: KeyAction.setNull)();
  TextColumn get medicineName => text().withLength(min: 1, max: 200)();
  TextColumn get dosage => text().nullable()();
  TextColumn get instructions => text().nullable()();
  DateTimeColumn get startDate => dateTime()();

  /// Last day of reminders; null = no end date (the user decides).
  DateTimeColumn get endDate => dateTime().nullable()();

  /// Reminder times as "HH:mm" separated by commas, e.g. "08:00,21:00".
  /// Empty when there are no reminders.
  TextColumn get times => text().withDefault(const Constant(''))();

  /// Taken only when needed (SOS / PRN): never reminded.
  BoolColumn get asNeeded => boolean().withDefault(const Constant(false))();

  /// False while paused or after "Course finished".
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// One-off reminders: follow-up visits, repeat tests, anything else (v7).
@DataClassName('ReminderRow')
@TableIndex(name: 'reminders_person_id_idx', columns: {#personId})
@TableIndex(name: 'reminders_document_id_idx', columns: {#documentId})
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get personId => integer()
      .nullable()
      .references(People, #id, onDelete: KeyAction.setNull)();
  IntColumn get documentId => integer()
      .nullable()
      .references(Documents, #id, onDelete: KeyAction.setNull)();

  /// ReminderKind.dbValue: 'follow_up' | 'repeat_test' | 'custom'.
  TextColumn get kind => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  DateTimeColumn get dueAt => dateTime()();

  /// Show a phone notification at [dueAt].
  BoolColumn get notify => boolean().withDefault(const Constant(true))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
