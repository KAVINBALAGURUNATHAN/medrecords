import 'package:drift/drift.dart';

import '../../documents/data/documents_table.dart';
import '../../documents/data/findings_tables.dart';
import '../../records/data/hospitals_table.dart';

/// A doctor appointment the user scheduled (v12). The one appointment
/// system: a follow-up written on a document is document information that
/// the user can turn into an appointment here; it is never created
/// automatically.
@DataClassName('AppointmentRow')
@TableIndex(name: 'appointments_date_idx', columns: {#date})
@TableIndex(name: 'appointments_person_id_idx', columns: {#personId})
@TableIndex(name: 'appointments_source_document_id_idx', columns: {#sourceDocumentId})
@TableIndex(name: 'appointments_hospital_id_idx', columns: {#hospitalId})
@TableIndex(name: 'appointments_hospital_visit_id_idx', columns: {#hospitalVisitId})
class Appointments extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The family member; deleting the person keeps the appointment.
  IntColumn get personId => integer()
      .nullable()
      .references(People, #id, onDelete: KeyAction.setNull)();

  /// Day of the appointment (midnight, local).
  DateTimeColumn get date => dateTime()();

  /// "HH:mm" (24-hour); null = time not set.
  TextColumn get time => text().nullable()();
  TextColumn get doctor => text().nullable()();
  TextColumn get hospital => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// The document it was scheduled from. Deleting that document keeps the
  /// appointment (the link becomes NULL).
  IntColumn get sourceDocumentId => integer()
      .nullable()
      .references(Documents, #id, onDelete: KeyAction.setNull)();

  /// How that document was named when scheduling ("Prescription — 15 Sep
  /// 2026"), so the app can say "Source document deleted" once the link
  /// is gone. Null for a manual appointment.
  TextColumn get sourceDocumentLabel => text().nullable()();

  /// Off unless the user turned it on.
  BoolColumn get reminderEnabled => boolean().withDefault(const Constant(false))();

  /// ReminderOffset.dbValue: same_day / day_before / custom.
  TextColumn get reminderOffset => text().nullable()();

  /// Alert time of day ("HH:mm") for same_day / day_before.
  TextColumn get reminderTime => text().nullable()();

  /// Alert date and time for custom.
  DateTimeColumn get reminderAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Where the DATE came from (v14), AppointmentDateOrigin.dbValue:
  /// document_exact (written on the linked record), document_suggested
  /// (worked out from its "review after 4 weeks" and kept unchanged) or
  /// user (picked by the user). Null only for appointments saved before
  /// v14 that are linked to a since-deleted document, where it cannot be
  /// told; nothing is guessed then.
  TextColumn get dateOrigin => text().nullable()();

  /// A second alert on the morning of the appointment day (8:00 AM), on
  /// top of [reminderOffset] (v14). Off unless the user turns it on.
  BoolColumn get reminderMorningOf => boolean().withDefault(const Constant(false))();

  /// v15: the hospital matched from [hospital] (kept as typed); null =
  /// unknown hospital.
  IntColumn get hospitalId =>
      integer().nullable().references(Hospitals, #id, onDelete: KeyAction.setNull)();

  /// v15: the hospital visit (same person) it belongs to; set by the user.
  IntColumn get hospitalVisitId =>
      integer().nullable().references(HospitalVisits, #id, onDelete: KeyAction.setNull)();

  /// v25: the reading finding (follow-up) the user confirmed to schedule
  /// this appointment, and the page of [sourceDocumentId] it is on.
  IntColumn get sourceFindingId => integer()
      .nullable()
      .references(DocumentFindings, #id, onDelete: KeyAction.setNull)();
  IntColumn get sourcePage => integer().nullable()();
}
