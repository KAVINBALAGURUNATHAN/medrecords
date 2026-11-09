import 'package:drift/drift.dart';

import '../../documents/data/documents_table.dart';
import '../../documents/data/findings_tables.dart';
import '../../records/data/hospitals_table.dart';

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

  /// Doses planned before this time are never shown as missed (v13): the
  /// time the plan was added, last resumed after a pause, or (for plans
  /// that existed before the dose log) the upgrade to v13. Null = use
  /// [createdAt].
  DateTimeColumn get doseLogFrom => dateTime().nullable()();

  /// v25: the reading finding the user confirmed to start this plan (null
  /// for a plan added by hand) and the page of [documentId] it is on.
  IntColumn get sourceFindingId => integer()
      .nullable()
      .references(DocumentFindings, #id, onDelete: KeyAction.setNull)();
  IntColumn get sourcePage => integer().nullable()();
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

  /// ReminderKind.dbValue: 'follow_up' (appointment) | 'repeat_test'
  /// (lab test) | 'document' | 'custom' (other).
  TextColumn get kind => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();

  /// The due date and, with [hasTime], the time. Without a time it is the
  /// start of the due day.
  DateTimeColumn get dueAt => dateTime()();

  /// Show a phone notification at [dueAt].
  BoolColumn get notify => boolean().withDefault(const Constant(true))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Optional details written by the user (v16).
  TextColumn get description => text().nullable()();

  /// False when the user gave only a date (v16). Reminders saved before
  /// v16 always had a time.
  BoolColumn get hasTime => boolean().withDefault(const Constant(true))();

  /// Optional hospital or clinic (v16). Deleting it keeps the reminder.
  IntColumn get hospitalId => integer()
      .nullable()
      .references(Hospitals, #id, onDelete: KeyAction.setNull)();

  /// "Snooze": the notification fires at this time instead (v16). The due
  /// date is not changed. Cleared when the due date/time is edited or the
  /// reminder is completed.
  DateTimeColumn get snoozedUntil => dateTime().nullable()();

  /// v25: the reading finding the user confirmed (null otherwise) and the
  /// page of [documentId] it is on.
  IntColumn get sourceFindingId => integer()
      .nullable()
      .references(DocumentFindings, #id, onDelete: KeyAction.setNull)();
  IntColumn get sourcePage => integer().nullable()();
}

/// What happened to one planned dose (v13): the user marked it taken (or,
/// in older versions, skipped), in the app or from the notification. One
/// row per plan and planned time. "Missed" is not written by the app: a dose without a row
/// is shown as missed once its grace window has passed (worked out when
/// read, see DoseSchedule). The column also accepts 'missed' so a later
/// version could store it explicitly.
@DataClassName('DoseLogRow')
@TableIndex(name: 'dose_log_scheduled_at_idx', columns: {#scheduledAt})
@TableIndex(name: 'dose_log_person_id_idx', columns: {#personId})
class DoseLog extends Table {
  @override
  String get tableName => 'dose_log';

  IntColumn get id => integer().autoIncrement()();

  /// Deleting the plan deletes its dose history.
  IntColumn get planId => integer().references(MedicationPlans, #id, onDelete: KeyAction.cascade)();

  /// The plan's person when the dose was marked.
  IntColumn get personId => integer()
      .nullable()
      .references(People, #id, onDelete: KeyAction.setNull)();

  /// The planned date and time of the dose (local wall-clock time).
  DateTimeColumn get scheduledAt => dateTime()();

  /// 'taken' | 'missed'. 'skipped' is still allowed by the column check
  /// (rows saved by older versions; no migration) but is never written
  /// again and is read as missed (see DoseStatus.fromDb).
  // ignore: recursive_getters
  TextColumn get status => text().check(status.isIn(const ['taken', 'skipped', 'missed']))();

  /// When the user marked it.
  DateTimeColumn get actedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {planId, scheduledAt},
      ];
}
