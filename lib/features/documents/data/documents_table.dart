import 'package:drift/drift.dart';

import '../../records/data/hospitals_table.dart';

/// A family member whose records are kept in the app (v6). Only what the
/// user typed: a name and an optional relation ("Me", "Mother").
///
/// [nameKey] (v26) is `personNameKey(name)` and UNIQUE, so two people can
/// never share a name, even when saved at the same moment. People who
/// already shared a name before v26 keep their rows unchanged: the oldest
/// holds the key, the later ones have NULL (SQLite allows several NULLs in
/// a unique index) and are listed for the user to resolve.
@DataClassName('PersonRow')
@TableIndex(name: 'people_name_key_idx', columns: {#nameKey}, unique: true)
class People extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get relation => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get nameKey => text().nullable()();
}

/// Schema v10 (v9 + indexes). Any change here needs a
/// schemaVersion bump and a migration step in AppDatabase — see README
/// "Changing the database schema".
///
/// The timeline index matches the list order (document date, then import
/// date). It replaced the v2-v9 index on document_date alone.
@DataClassName('DocumentRow')
@TableIndex(name: 'documents_timeline_idx', columns: {#documentDate, #createdAt})
@TableIndex(name: 'documents_content_hash_idx', columns: {#contentHash})
@TableIndex(name: 'documents_person_id_idx', columns: {#personId})
@TableIndex(name: 'documents_hospital_id_idx', columns: {#hospitalId})
@TableIndex(name: 'documents_hospital_visit_id_idx', columns: {#hospitalVisitId})
class Documents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// DocumentType.name
  TextColumn get documentType => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  /// Date written on the document. Null when the document has none: the
  /// import date ([createdAt]) is never used as a medical date. (v2)
  DateTimeColumn get documentDate => dateTime().nullable()();
  TextColumn get doctor => text().nullable()();
  TextColumn get hospital => text().nullable()();

  /// Opaque DocumentFileStore reference (not an absolute path): a flat
  /// `<32 hex>.<ext>` from older versions or
  /// `medical_records/YYYY/MM/<32 hex>.<ext>` (see DocumentRefs).
  TextColumn get filePath => text().unique()();

  /// DocumentFileKind.name
  TextColumn get fileKind => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  // ---- v2: user-verified information extracted from the document ----

  TextColumn get patientName => text().nullable()();
  TextColumn get department => text().nullable()();

  /// Only when explicitly written in the document.
  TextColumn get diagnosis => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get followUpDate => dateTime().nullable()();
  TextColumn get followUpInstructions => text().nullable()();

  /// Doctor visits: tests the doctor ordered, as written.
  TextColumn get testsOrdered => text().nullable()();

  /// Full text read from the document (PDF text or OCR). Kept for search
  /// and re-checking; never shown as verified information.
  TextColumn get extractedText => text().nullable()();

  /// ExtractionSource.name, or null for records imported before v2.
  TextColumn get extractionSource => text().nullable()();

  /// SHA-256 of the original file, for duplicate detection. Null for
  /// records imported before v2.
  TextColumn get contentHash => text().nullable()();

  // ---- v3 ----

  /// ExtractionEngine.name: what suggested the details the user verified
  /// (rules / onDeviceAi / cloudAi / hybrid). Null for manual entry and older records.
  TextColumn get extractionEngine => text().nullable()();

  // ---- v4 ----

  /// Patient age AS WRITTEN on this document ("68 Y 10 M", "34"). The age
  /// on the document's date: never recalculated or guessed.
  TextColumn get patientAge => text().nullable()();

  /// Patient sex as written ("F", "Male"). Null unless the document says.
  TextColumn get patientSex => text().nullable()();

  /// Branch/centre location or address of the facility, as written.
  TextColumn get facilityLocation => text().nullable()();

  /// Date the report was issued ("Reported"), when written separately from
  /// the document/collection date in [documentDate].
  DateTimeColumn get reportDate => dateTime().nullable()();

  /// No longer used (v19): hospital identifiers are never stored. Kept
  /// as an always-NULL column (the v19 step set every value to NULL);
  /// dropping it would mean rebuilding `documents`.
  TextColumn get patientIdNumber => text().nullable()();

  /// No longer used (v19); always NULL, like [patientIdNumber].
  TextColumn get visitId => text().nullable()();

  // ---- v5 ----

  /// The doctor's role as the document states it ("Referring doctor");
  /// null when the document gives no role. Never inferred.
  TextColumn get doctorRole => text().nullable()();

  /// Label written before the doctor's name, as in the document.
  TextColumn get doctorSourceLabel => text().nullable()();

  // ---- v6 ----

  /// The family member this record belongs to; null = unassigned (all
  /// records imported before v6). Deleting the person keeps the record.
  IntColumn get personId => integer()
      .nullable()
      .references(People, #id, onDelete: KeyAction.setNull)();

  // ---- v9 ----

  /// Time of the next doctor visit ("HH:mm", 24-hour), when written on the
  /// document next to the follow-up / appointment date. Null otherwise.
  TextColumn get followUpTime => text().nullable()();

  // ---- v12: what the document says about the next visit ----
  // Document information only; appointments are a separate table. Records
  // saved before v12 keep NULL here (the kind is then worked out when read).

  /// FollowUpKind.dbValue: exact_date / interval / conditional / none /
  /// uncertain. Null = not specified.
  TextColumn get followUpKind => text().nullable()();

  /// "Review after 4 weeks" -> 4 (with [followUpIntervalUnit] "weeks").
  IntColumn get followUpIntervalValue => integer().nullable()();

  /// FollowUpIntervalUnit.dbValue: days / weeks / months.
  TextColumn get followUpIntervalUnit => text().nullable()();

  // ---- v15: organising by hospital and visit ----

  /// The hospital this record is filed under (matched from [hospital],
  /// which keeps the name as printed). Null = unknown hospital.
  IntColumn get hospitalId =>
      integer().nullable().references(Hospitals, #id, onDelete: KeyAction.setNull)();

  /// The hospital visit (of the same person) this record belongs to, set
  /// only by the user. Not the printed Visit ID ([visitId]).
  IntColumn get hospitalVisitId =>
      integer().nullable().references(HospitalVisits, #id, onDelete: KeyAction.setNull)();

  // ---- v18 ----

  /// What kind of date [documentDate] is, from the label printed next to it
  /// (DocumentDateKind.dbValue: collection / report / consultation /
  /// prescription / bill / appointment / issue). Null = unknown: records
  /// saved before v18 or a date read without a label. Never inferred from
  /// the document type.
  TextColumn get documentDateKind => text().nullable()();

  // ---- v22 ----

  /// Cloud check of the record (DocumentVerificationStatus.dbValue); null
  /// for records saved before v22 (not checked; never sent automatically).
  TextColumn get verificationStatus => text().nullable()();

  /// When the cloud check last finished (appNow), or null.
  DateTimeColumn get verifiedAt => dateTime().nullable()();
}

@DataClassName('LabResultRow')
@TableIndex(name: 'lab_results_document_id_idx', columns: {#documentId})
class LabResults extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// Order as printed on the report.
  IntColumn get position => integer()();
  TextColumn get testName => text()();
  TextColumn get value => text().nullable()();
  TextColumn get unit => text().nullable()();
  TextColumn get referenceRange => text().nullable()();
  TextColumn get flag => text().nullable()();

  /// Test method as written ("Jaffe", "ISE (Indirect)"). (v4)
  TextColumn get method => text().nullable()();

  /// Page of the original document the row was read from (1-based); null
  /// when unknown (all rows saved before v11). (v11)
  IntColumn get page => integer().nullable()();

  /// False for a row the user left unresolved on review: kept with its
  /// record, shown only there, and never used by Test Results, charts,
  /// the timeline, summaries or reminders. Every row saved before v21 was
  /// confirmed through the review gate, so it is approved. (v21)
  BoolColumn get approved => boolean().withDefault(const Constant(true))();
}

@DataClassName('MedicineRow')
@TableIndex(name: 'medicines_document_id_idx', columns: {#documentId})
class Medicines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get name => text()();
  TextColumn get dosage => text().nullable()();
  TextColumn get frequency => text().nullable()();
  TextColumn get duration => text().nullable()();
  TextColumn get instructions => text().nullable()();

  /// Page of the original document the medicine was read from (1-based);
  /// null when unknown (all rows saved before v11). (v11)
  IntColumn get page => integer().nullable()();

  /// Route as printed ("Oral", "IV", "SC"); null when not printed. (v19)
  TextColumn get route => text().nullable()();
}

/// One per imaging document.
@DataClassName('ImagingReportRow')
class ImagingReports extends Table {
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  TextColumn get scanType => text().nullable()();
  TextColumn get bodyPart => text().nullable()();
  TextColumn get findings => text().nullable()();
  TextColumn get impression => text().nullable()();

  @override
  Set<Column> get primaryKey => {documentId};
}

/// One per bill document; line items in [BillItems].
@DataClassName('MedicalBillRow')
class MedicalBills extends Table {
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  TextColumn get billNumber => text().nullable()();

  /// As printed, e.g. "18,475.00".
  TextColumn get totalAmount => text().nullable()();

  @override
  Set<Column> get primaryKey => {documentId};
}

@DataClassName('BillItemRow')
@TableIndex(name: 'bill_items_document_id_idx', columns: {#documentId})
class BillItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get description => text()();
  TextColumn get amount => text().nullable()();
}

/// Reference information printed by the lab for comparison (a CKD stage
/// table, a guideline category list): kept verbatim, never treated as the
/// patient's results. (v17)
@DataClassName('ReferenceSectionRow')
@TableIndex(name: 'reference_sections_document_id_idx', columns: {#documentId})
class ReferenceSections extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// Order on the report.
  IntColumn get position => integer()();

  /// Kind of reference information; only 'reference_table' for now.
  TextColumn get kind => text().withDefault(const Constant('reference_table'))();

  /// Heading as written, if any.
  TextColumn get title => text().nullable()();

  /// The lines as written.
  TextColumn get body => text()();

  /// Page of the original (1-based); null when unknown.
  IntColumn get page => integer().nullable()();

  /// Line in the extracted text where it starts (1-based); for "show where".
  IntColumn get firstLine => integer().nullable()();
}

/// Discharge summary details that have no column on [Documents] (v19); one
/// row per discharge summary, only when something was entered. Common
/// metadata stays on [Documents]: the treating consultant is the
/// document's doctor (with its printed role), the printed document date is
/// [Documents.documentDate]. Hospital identifiers are never stored.
@DataClassName('DischargeDetailsRow')
class DischargeDetails extends Table {
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// "Date of admission" / "DOA" as written (date only).
  DateTimeColumn get admissionDate => dateTime().nullable()();

  /// "Date of discharge" / "DOD" as written (date only). The record's
  /// medical event date when set (see relevantDateFor).
  DateTimeColumn get dischargeDate => dateTime().nullable()();

  /// Ward as written ("Medical Ward B").
  TextColumn get ward => text().nullable()();

  /// The texts below are kept as written, each from its own printed
  /// section: "Brief history" / "History of present illness".
  TextColumn get briefHistory => text().nullable()();

  /// "Presenting complaints" / "Chief complaints" / "C/O".
  TextColumn get presentingComplaints => text().nullable()();

  /// "Past history" / "Past medical history" / "H/O".
  TextColumn get pastHistory => text().nullable()();

  /// "Course in hospital" / "Treatment given".
  TextColumn get hospitalCourse => text().nullable()();

  /// "On examination" / "General examination" / "O/E".
  TextColumn get examination => text().nullable()();

  /// "Vitals" ("BP 130/80 mmHg, PR 82/min").
  TextColumn get vitals => text().nullable()();

  /// "Condition at discharge".
  TextColumn get dischargeCondition => text().nullable()();

  @override
  Set<Column> get primaryKey => {documentId};
}

/// Listed items of a discharge summary (v19): diagnoses, procedures, ECG
/// and ECHO findings, other investigation findings written as text, and
/// follow-up instructions, each as printed, in order. Numeric results stay
/// in [LabResults] and discharge medicines in [Medicines].
@DataClassName('DischargeItemRow')
@TableIndex(name: 'discharge_items_document_id_idx', columns: {#documentId})
class DischargeItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// DischargeItemKind.dbValue: diagnosis / procedure / ecg / echo /
  /// investigation / follow_up_instruction / other_detail ("Other details
  /// found": the label in [itemText], the value in [detail]).
  TextColumn get kind => text()();

  /// Order within its kind, as printed.
  IntColumn get position => integer()();

  /// The item as written ("Coronary angiography", "LBBB").
  TextColumn get itemText => text()();

  /// Findings written with it ("Minimal CAD; slow flow in LAD and RCA").
  TextColumn get detail => text().nullable()();

  /// Date printed with it (procedure / investigation date).
  DateTimeColumn get itemDate => dateTime().nullable()();

  /// What the document calls it, when printed: a diagnosis's 'admission' /
  /// 'provisional' / 'final'.
  TextColumn get qualifier => text().nullable()();

  /// Page of the original (1-based); null when unknown.
  IntColumn get page => integer().nullable()();
}

/// The pages of a record, in order (v20). Every record has at least one:
/// page 1 is the file [Documents.filePath] points to (kept in step, so code
/// that only knows one file per record keeps working). A record made from
/// several photos has one row per photo, each its own encrypted file.
@DataClassName('DocumentPageRow')
@TableIndex(name: 'document_pages_document_id_idx', columns: {#documentId, #position})
class DocumentPages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// Order in the record (0 = page 1).
  IntColumn get position => integer()();

  /// Opaque DocumentFileStore reference, like [Documents.filePath].
  TextColumn get filePath => text().unique()();

  /// DocumentFileKind.name
  TextColumn get fileKind => text()();

  /// Quarter turns clockwise the user rotated the page for viewing (0-3).
  /// The stored file is never changed.
  IntColumn get rotation => integer().withDefault(const Constant(0))();

  /// SHA-256 of this page's file; null when unknown.
  TextColumn get contentHash => text().nullable()();
}

/// Review trail of one value of a record (v21): every value that was
/// flagged, corrected automatically or changed by the user, with what was
/// read originally. Values never flagged have no row (they passed). The
/// patient is the record's; rows go with their record.
@DataClassName('FieldReviewRow')
@TableIndex(name: 'field_reviews_document_id_idx', columns: {#documentId})
class FieldReviews extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// Stable key of the value: 'doc.date', 'lab:3.value', 'lab:3.row' (lab
  /// rows by printed position, as row ids change on every edit).
  TextColumn get fieldKey => text()();

  /// FieldReviewStatus.dbValue
  TextColumn get status => text()();

  /// As first read; never changed after the row is created.
  TextColumn get originalValue => text().nullable()();
  TextColumn get suggestedValue => text().nullable()();

  /// 'rules' / 'cloud' / null.
  TextColumn get suggestionSource => text().nullable()();
  TextColumn get finalValue => text().nullable()();

  /// The line of the document the value (or suggestion) was read from.
  TextColumn get evidenceText => text().nullable()();
  IntColumn get page => integer().nullable()();

  /// Short, value-free reason code or text ("swapped_rows", "conflict").
  TextColumn get reason => text().nullable()();

  /// How the value was produced (engine and rule id).
  TextColumn get method => text().nullable()();

  /// FieldReviewAction.dbValue; null when no user action yet.
  TextColumn get userAction => text().nullable()();
  DateTimeColumn get decidedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  /// Where the value (or the cloud's reading) is on its page:
  /// {"page": n, "box": [x0, y0, x1, y1]} in 0-1000 (v22); null if unknown.
  TextColumn get region => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {documentId, fieldKey},
      ];
}

/// Cloud check of one page (v22): both the queue (status pending /
/// running / failed, attempts) and the cache (a page with the same
/// [pageHash], [pipelineVersion] and [scope] is never sent again). The
/// result holds what cloud AI read on the page (medical content, in the
/// encrypted database only; identifiers redacted). Rows go with their
/// record.
@DataClassName('PageVerificationRow')
@TableIndex(name: 'page_verifications_document_id_idx', columns: {#documentId})
@TableIndex(name: 'page_verifications_cache_idx', columns: {#pageHash, #pipelineVersion})
class PageVerifications extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId =>
      integer().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// 1-based page of the record.
  IntColumn get page => integer()();

  /// SHA-256 of the page's source (the photo file, or the PDF file plus
  /// page number).
  TextColumn get pageHash => text()();
  IntColumn get pipelineVersion => integer()();

  /// 'page', or 'regions:' plus what was asked (PagePlan.signature).
  TextColumn get scope => text()();

  /// VerificationMode.dbValue the plan was made with.
  TextColumn get mode => text()();

  /// pending / running / done / failed.
  TextColumn get status => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// VerificationFailure.code of the last failure (value-free).
  TextColumn get errorCode => text().nullable()();

  /// Model id the service reported.
  TextColumn get model => text().nullable()();

  /// PageCheck JSON once done.
  TextColumn get resultJson => text().nullable()();

  /// What was asked (PagePlan targets JSON), so a pending page can be
  /// sent later without planning again.
  TextColumn get targetsJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {documentId, page, pipelineVersion, scope},
      ];
}
