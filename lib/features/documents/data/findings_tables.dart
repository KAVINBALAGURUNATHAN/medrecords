import 'package:drift/drift.dart';

import 'documents_table.dart';

/// v24: what the background full reading (Gemini, /v1/instructions) found in
/// a record's original: medicines, follow-up, other instructions and return
/// precautions. Derived, unverified data kept internally only: never shown as
/// confirmed advice and never written into Medicines, MedicationPlans,
/// Reminders, Appointments or a record's follow-up columns, so nothing
/// becomes a reminder or appointment by itself. Rows go with their record
/// (the link to its encrypted original).
@DataClassName('DocumentFindingRow')
@TableIndex(name: 'document_findings_document_id_idx', columns: {#documentId})
class DocumentFindings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId => integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// FindingKind.dbValue: medicine, follow_up, diet, activity, wound_care,
  /// other_instruction, return_precaution.
  TextColumn get kind => text()();

  /// FindingState.dbValue: found, not_mentioned, unclear.
  TextColumn get state => text()();

  /// Order within the record.
  IntColumn get position => integer()();

  // Medicine (each only when printed for it; never invented).
  TextColumn get name => text().nullable()();
  TextColumn get strength => text().nullable()();
  TextColumn get frequency => text().nullable()();
  TextColumn get duration => text().nullable()();
  TextColumn get route => text().nullable()();

  /// Only when a date is explicitly printed for the medicine.
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get endDate => dateTime().nullable()();

  /// MedicineContext.dbValue: new, continued, discontinued, historical, unknown.
  TextColumn get context => text().nullable()();

  // Follow-up.
  /// FindingState.dbValue of "is a follow-up written": found, not_mentioned
  /// (never means "not needed"), unclear.
  TextColumn get followUpRequired => text().nullable()();
  TextColumn get department => text().nullable()();
  TextColumn get doctor => text().nullable()();

  /// A date as printed, or relative timing ("after 1 week").
  TextColumn get timing => text().nullable()();

  /// The instruction or precaution (or the follow-up instructions).
  TextColumn get body => text().nullable()();

  /// 1-based page of the record (across reading batches).
  IntColumn get page => integer().nullable()();

  /// The exact printed text that supports the item.
  TextColumn get evidenceText => text().nullable()();
  BoolColumn get needsReview => boolean().withDefault(const Constant(false))();

  /// ambiguous / conflict.
  TextColumn get reviewReason => text().nullable()();
  TextColumn get model => text().nullable()();
  DateTimeColumn get readAt => dateTime()();

  // v25: the family review workflow and finer follow-up / medicine fields.

  /// FindingReviewStatus.dbValue: pending (default), confirmed (the user
  /// checked it against the original and acted on it) or dismissed. A
  /// re-read keeps confirmed and dismissed findings as they are.
  TextColumn get reviewStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get reviewedAt => dateTime().nullable()();

  /// Medicine: how much per time ("1 tablet"), apart from [strength].
  TextColumn get dose => text().nullable()();

  /// Follow-up: a calendar date, only when one is explicitly written.
  DateTimeColumn get followUpDate => dateTime().nullable()();

  /// FollowUpDateKind.dbValue: explicit, relative, none, unclear.
  TextColumn get followUpDateKind => text().nullable()();

  /// Follow-up: hospital or clinic as written.
  TextColumn get hospital => text().nullable()();

  /// Medicine name handwritten: unverified until the user confirms it.
  BoolColumn get handwritten => boolean().withDefault(const Constant(false))();
}

/// v24: the full reading's state per record: processing / done / failed,
/// so "Processing" survives a restart and failures are retried.
@DataClassName('DocumentReadingRunRow')
class DocumentReadingRuns extends Table {
  IntColumn get documentId => integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// ReadingRunState.dbValue: processing, done, failed.
  TextColumn get state => text()();

  /// Pages read (at most the reading's page cap).
  IntColumn get pages => integer().withDefault(const Constant(0))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Value-free failure code of the last failure.
  TextColumn get errorCode => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {documentId};
}
