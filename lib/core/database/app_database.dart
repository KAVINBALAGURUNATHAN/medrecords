import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../security/encryption_keys.dart';
import '../utils/app_clock.dart';
import '../../features/documents/domain/follow_up.dart';
import 'database_encryption.dart';

import '../../features/appointments/data/appointments_table.dart';
import '../../features/appointments/domain/appointment_date_origin.dart';
import '../../features/documents/data/documents_table.dart';
import '../../features/documents/data/findings_tables.dart';
import '../../features/emergency/data/emergency_table.dart';
import '../../features/medicines/data/medicines_tables.dart';
import '../../features/records/data/hospitals_table.dart';
import '../../features/records/domain/hospital_name.dart';
import '../../features/documents/domain/hospital_identifiers.dart';
import '../../features/people/domain/person_name_key.dart';
import '../../features/processing/data/debug_tables.dart';
import 'app_database.steps.dart';

part 'app_database.g.dart';

@DriftDatabase(
  // Order matters for backup restore: rows are inserted in this order
  // (referenced tables first) and deleted in reverse.
  tables: [
    People, Hospitals, HospitalVisits, Documents, ReferenceSections, LabResults, Medicines, ImagingReports, MedicalBills, BillItems, //
    DischargeDetails, DischargeItems,
    MedicationPlans, Reminders, EmergencyInfo, Appointments, DoseLog, DocumentPages, FieldReviews,
    PageVerifications,
    // Developer-only (v23); never in backups.
    DebugRuns, DebugFieldProvenance,
    // Background full reading (v24): unverified findings, internal only.
    DocumentFindings, DocumentReadingRuns,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// File name inside Application Support (not Documents: on iOS the
  /// Documents directory can be exposed through the Files app).
  static const fileName = 'medrecords.sqlite';

  /// Opens the on-device SQLCipher database at [file].
  ///
  /// This is the single place the app's database connection is created
  /// (see SecureStartup). [key] is the random 256-bit key from the OS secure
  /// store; it is applied with PRAGMA key before any other statement, on the
  /// background isolate that owns the connection. Never logged.
  factory AppDatabase.openEncrypted({required File file, required Uint8List key}) {
    final keyLiteral = sqlCipherKeyLiteral(key);
    return AppDatabase(
      driftDatabase(
        name: 'medrecords',
        native: DriftNativeOptions(
          databasePath: () async => file.path,
          setup: (db) => applySqlCipherKey(db, keyLiteral),
        ),
      ),
    );
  }

  /// Bump this and add a step in [migration] for every schema change.
  /// Then run: dart run drift_dev make-migrations
  @override
  int get schemaVersion => 26;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // One step per version (1 -> 2, 2 -> 3, ...) so existing records are
        // preserved. Never drop tables holding user data.
        onUpgrade: stepByStep(
          from1To2: (m, schema) async {
            // documents: new nullable extraction columns, and document_date
            // becomes nullable. alterTable rebuilds the table and copies
            // every existing row; new columns start as NULL.
            await m.alterTable(TableMigration(
              schema.documents,
              newColumns: [
                schema.documents.patientName,
                schema.documents.department,
                schema.documents.diagnosis,
                schema.documents.notes,
                schema.documents.followUpDate,
                schema.documents.followUpInstructions,
                schema.documents.testsOrdered,
                schema.documents.extractedText,
                schema.documents.extractionSource,
                schema.documents.contentHash,
              ],
            ));
            await m.createIndex(schema.documentsContentHashIdx);
            await m.createTable(schema.labResults);
            await m.createTable(schema.medicines);
            await m.createTable(schema.imagingReports);
            await m.createTable(schema.medicalBills);
            await m.createTable(schema.billItems);
          },
          from2To3: (m, schema) async {
            await m.addColumn(schema.documents, schema.documents.extractionEngine);
          },
          from3To4: (m, schema) async {
            await m.addColumn(schema.documents, schema.documents.patientAge);
            await m.addColumn(schema.documents, schema.documents.patientSex);
            await m.addColumn(schema.documents, schema.documents.facilityLocation);
            await m.addColumn(schema.documents, schema.documents.reportDate);
            await m.addColumn(schema.documents, schema.documents.patientIdNumber);
            await m.addColumn(schema.documents, schema.documents.visitId);
            await m.addColumn(schema.labResults, schema.labResults.method);
          },
          from4To5: (m, schema) async {
            await m.addColumn(schema.documents, schema.documents.doctorRole);
            await m.addColumn(schema.documents, schema.documents.doctorSourceLabel);
          },
          from5To6: (m, schema) async {
            // Family members. Existing records keep person_id NULL and show
            // under "Unassigned"; nothing is guessed from patient names.
            await m.createTable(schema.people);
            await m.addColumn(schema.documents, schema.documents.personId);
          },
          from6To7: (m, schema) async {
            // Medicine reminders and follow-up / repeat-test reminders.
            // New, empty tables; existing records are not touched.
            await m.createTable(schema.medicationPlans);
            await m.createTable(schema.reminders);
          },
          from7To8: (m, schema) async {
            // Emergency card per person: a new, empty table. Nothing is
            // filled in from existing records.
            await m.createTable(schema.emergencyInfo);
          },
          from8To9: (m, schema) async {
            // Time of the next doctor visit. Existing records keep NULL:
            // no time is guessed for them.
            await m.addColumn(schema.documents, schema.documents.followUpTime);
          },
          from9To10: (m, schema) async {
            // Indexes only, for speed with hundreds of records. No row is
            // changed. The timeline index (document_date, created_at)
            // replaces the one on document_date alone.
            await m.database.customStatement('DROP INDEX IF EXISTS documents_document_date_idx');
            await m.createIndex(schema.documentsTimelineIdx);
            await m.createIndex(schema.documentsPersonIdIdx);
            await m.createIndex(schema.labResultsDocumentIdIdx);
            await m.createIndex(schema.medicinesDocumentIdIdx);
            await m.createIndex(schema.billItemsDocumentIdIdx);
            await m.createIndex(schema.medicationPlansPersonIdIdx);
            await m.createIndex(schema.medicationPlansDocumentIdIdx);
            await m.createIndex(schema.remindersPersonIdIdx);
            await m.createIndex(schema.remindersDocumentIdIdx);
          },
          from10To11: (m, schema) async {
            // Page of the original each lab row / medicine was read from.
            // Existing rows keep NULL: no page is guessed for them.
            await m.addColumn(schema.labResults, schema.labResults.page);
            await m.addColumn(schema.medicines, schema.medicines.page);
          },
          from11To12: (m, schema) async {
            // Follow-up as document information (kind + interval). Existing
            // rows keep NULL: the kind is worked out from the written
            // follow-up date / instructions when read; nothing is guessed.
            await m.addColumn(schema.documents, schema.documents.followUpKind);
            await m.addColumn(schema.documents, schema.documents.followUpIntervalValue);
            await m.addColumn(schema.documents, schema.documents.followUpIntervalUnit);
            // One appointment system.
            await m.createTable(schema.appointments);
            await m.createIndex(schema.appointmentsDateIdx);
            await m.createIndex(schema.appointmentsPersonIdIdx);
            await m.createIndex(schema.appointmentsSourceDocumentIdIdx);
            await convertVisitRemindersToAppointments(m.database);
          },
          from12To13: (m, schema) async {
            // Dose log: a new, empty table. Nothing is recorded for the
            // past, and existing plans count doses only from now on, so
            // days before the upgrade are never shown as "missed".
            await m.createTable(schema.doseLog);
            await m.createIndex(schema.doseLogScheduledAtIdx);
            await m.createIndex(schema.doseLogPersonIdIdx);
            await m.addColumn(schema.medicationPlans, schema.medicationPlans.doseLogFrom);
            await m.database.customStatement(
              'UPDATE medication_plans SET dose_log_from = ?',
              [appNow().millisecondsSinceEpoch ~/ 1000],
            );
          },
          from13To14: (m, schema) async {
            // Where each appointment's date came from, kept apart from the
            // linked record, and the optional "on the day" alert (off).
            await m.addColumn(schema.appointments, schema.appointments.dateOrigin);
            await m.addColumn(schema.appointments, schema.appointments.reminderMorningOf);
            await deriveAppointmentDateOrigins(m.database);
          },
          from14To15: (m, schema) async {
            // Hospitals (shared by the family) and hospital visits (per
            // person, created only by the user). Records get links to
            // both; the printed hospital text and Visit ID are untouched.
            await m.createTable(schema.hospitals);
            await m.createTable(schema.hospitalVisits);
            await m.createIndex(schema.hospitalVisitsPersonIdIdx);
            await m.createIndex(schema.hospitalVisitsHospitalIdIdx);
            await m.createIndex(schema.hospitalVisitsPersonDateIdx);
            await m.addColumn(schema.documents, schema.documents.hospitalId);
            await m.addColumn(schema.documents, schema.documents.hospitalVisitId);
            await m.createIndex(schema.documentsHospitalIdIdx);
            await m.createIndex(schema.documentsHospitalVisitIdIdx);
            await m.addColumn(schema.appointments, schema.appointments.hospitalId);
            await m.addColumn(schema.appointments, schema.appointments.hospitalVisitId);
            await m.createIndex(schema.appointmentsHospitalIdIdx);
            await m.createIndex(schema.appointmentsHospitalVisitIdIdx);
            await backfillHospitals(m.database);
          },
          from15To16: (m, schema) async {
            // General reminders: optional description, hospital and snooze,
            // and date-only reminders. Additive only: existing reminders
            // keep every value and all had a time (has_time = true).
            await m.addColumn(schema.reminders, schema.reminders.description);
            await m.addColumn(schema.reminders, schema.reminders.hasTime);
            await m.addColumn(schema.reminders, schema.reminders.hospitalId);
            await m.addColumn(schema.reminders, schema.reminders.snoozedUntil);
          },
          from16To17: (m, schema) async {
            // Reference information printed by the lab (CKD stage tables,
            // guideline categories): a new, empty table. Existing records
            // are not re-read or changed; nothing is backfilled.
            await m.createTable(schema.referenceSections);
            await m.createIndex(schema.referenceSectionsDocumentIdIdx);
          },
          from17To18: (m, schema) async {
            // What kind of date the document date is (collection, report,
            // consultation, ...). Additive only: existing records keep
            // NULL (unknown) and keep today's behaviour; nothing is guessed.
            await m.addColumn(schema.documents, schema.documents.documentDateKind);
          },
          from18To19: (m, schema) async {
            // Discharge summary details and listed items: new, empty
            // tables; existing records are not re-read and nothing is
            // backfilled. Medicines get an optional route (NULL for
            // existing rows).
            await m.createTable(schema.dischargeDetails);
            await m.createTable(schema.dischargeItems);
            await m.createIndex(schema.dischargeItemsDocumentIdIdx);
            await m.addColumn(schema.medicines, schema.medicines.route);
            // Hospital identifiers are no longer kept: the stored values
            // are deleted and labelled values in the stored text redacted.
            // Every other value of every row is unchanged. The encrypted
            // original files are not modified.
            await removeHospitalIdentifiers(m.database);
          },
          from19To20: (m, schema) async {
            // Pages of a record: every existing record gets one page, its
            // current file (same reference, kind and hash). No file is
            // moved, renamed, deleted or merged; documents.file_path stays
            // page 1.
            await m.createTable(schema.documentPages);
            await m.createIndex(schema.documentPagesDocumentIdIdx);
            await m.database.customStatement(
              'INSERT INTO document_pages (document_id, position, file_path, file_kind, rotation, content_hash) '
              'SELECT id, 0, file_path, file_kind, 0, content_hash FROM documents ORDER BY id',
            );
          },
          from20To21: (m, schema) async {
            // Review trail per value and the approved flag of lab rows.
            // Additive only: every existing lab row was confirmed through
            // the review gate, so it is approved (default true); no review
            // rows are made, so no value is marked as checked by the user.
            await m.addColumn(schema.labResults, schema.labResults.approved);
            await m.createTable(schema.fieldReviews);
            await m.createIndex(schema.fieldReviewsDocumentIdIdx);
          },
          from21To22: (m, schema) async {
            // Cloud check (v22). Additive only: existing records keep
            // verification_status NULL (not checked) and are never sent
            // automatically; no review row is changed; the page queue and
            // cache starts empty.
            await m.addColumn(schema.documents, schema.documents.verificationStatus);
            await m.addColumn(schema.documents, schema.documents.verifiedAt);
            await m.addColumn(schema.fieldReviews, schema.fieldReviews.region);
            await m.createTable(schema.pageVerifications);
            await m.createIndex(schema.pageVerificationsDocumentIdIdx);
            await m.createIndex(schema.pageVerificationsCacheIdx);
          },
          from22To23: (m, schema) async {
            // Developer-only extraction runs and field provenance (v23):
            // two new, empty tables. No existing row is changed. Never in
            // backups; pruned after [debugRunRetention].
            await m.createTable(schema.debugRuns);
            await m.createIndex(schema.debugRunsDocumentIdIdx);
            await m.createIndex(schema.debugRunsCreatedAtIdx);
            await m.createTable(schema.debugFieldProvenance);
            await m.createIndex(schema.debugFieldProvenanceRunIdx);
            await m.createIndex(schema.debugFieldProvenanceDocumentIdIdx);
          },
          from23To24: (m, schema) async {
            // Background full reading (v24): two new, empty tables for the
            // unverified findings and each record's reading state. Additive
            // only: no existing table or row is changed.
            await m.createTable(schema.documentFindings);
            await m.createIndex(schema.documentFindingsDocumentIdIdx);
            await m.createTable(schema.documentReadingRuns);
          },
          from24To25: (m, schema) async {
            // Family review of the reading (v25): new nullable or defaulted
            // columns only. Existing findings become "pending"; no existing
            // row or value is changed.
            final f = schema.documentFindings;
            await m.addColumn(f, f.reviewStatus);
            await m.addColumn(f, f.reviewedAt);
            await m.addColumn(f, f.dose);
            await m.addColumn(f, f.followUpDate);
            await m.addColumn(f, f.followUpDateKind);
            await m.addColumn(f, f.hospital);
            await m.addColumn(f, f.handwritten);
            await m.addColumn(schema.medicationPlans, schema.medicationPlans.sourceFindingId);
            await m.addColumn(schema.medicationPlans, schema.medicationPlans.sourcePage);
            await m.addColumn(schema.reminders, schema.reminders.sourceFindingId);
            await m.addColumn(schema.reminders, schema.reminders.sourcePage);
            await m.addColumn(schema.appointments, schema.appointments.sourceFindingId);
            await m.addColumn(schema.appointments, schema.appointments.sourcePage);
          },
          from25To26: (m, schema) async {
            // Unique family-member names (v26): a new nullable name_key with
            // a UNIQUE index. No name, id or link changes. For each key the
            // OLDEST person gets it; people who already shared a name keep
            // NULL (allowed several times by SQLite's unique index) and are
            // listed for the user to resolve, never merged or deleted.
            await m.addColumn(schema.people, schema.people.nameKey);
            final rows = await customSelect('SELECT id, name FROM people ORDER BY id').get();
            final taken = <String>{};
            for (final r in rows) {
              final key = personNameKey(r.read<String>('name'));
              if (key.isEmpty || !taken.add(key)) continue;
              await customUpdate('UPDATE people SET name_key = ? WHERE id = ?',
                  variables: [Variable.withString(key), Variable.withInt(r.read<int>('id'))]);
            }
            await m.createIndex(schema.peopleNameKeyIdx);
          },
        ),
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

/// Developer-only tables (v23): left out of backup exports and restores.
const developerOnlyTables = ['debug_field_provenance', 'debug_runs'];

/// How long developer extraction runs are kept (pruned at start).
const debugRunRetention = Duration(days: 30);

/// v12: open follow-up VISIT reminders (ReminderKind.followUp, not done)
/// become appointments, so there is one appointment system. Per record,
/// the earliest such reminder becomes the appointment's reminder (custom
/// alert at the same time; on only if it was on). The appointment takes
/// the date and time of the visit written on its record, and that
/// record's doctor and hospital (its title is kept as the source label).
/// The converted reminder row is removed so
/// it does not fire twice; any second visit reminder for the same record
/// is left as it was (still listed and still notifying). Reminders without
/// a record, or whose record has no follow-up date, are not touched.
/// Every stored file a row refers to: each record's page 1
/// (documents.file_path) and all its pages (v20). [schema] is the attached
/// database name ('main', 'mr_export'). The startup sweep, backups and
/// restore cleanup all use this, so no page file is ever treated as unused.
String referencedFilesSql([String schema = 'main']) =>
    'SELECT file_path FROM $schema.documents UNION SELECT file_path FROM $schema.document_pages';

Future<void> convertVisitRemindersToAppointments(GeneratedDatabase db) async {
  const chosen = '''
    SELECT r.id FROM reminders r JOIN documents d ON d.id = r.document_id
    WHERE r.kind = 'follow_up' AND r.done = 0 AND d.follow_up_date IS NOT NULL
      AND r.id = (
        SELECT r2.id FROM reminders r2
        WHERE r2.document_id = r.document_id AND r2.kind = 'follow_up' AND r2.done = 0
        ORDER BY r2.due_at, r2.id LIMIT 1
      )''';
  await db.customStatement('''
    INSERT INTO appointments (person_id, date, time, doctor, hospital, notes, source_document_id,
      source_document_label, reminder_enabled, reminder_offset, reminder_time, reminder_at, created_at, updated_at)
    SELECT COALESCE(r.person_id, d.person_id), d.follow_up_date, d.follow_up_time, d.doctor, d.hospital,
      NULL, d.id, d.title, r.notify, 'custom', NULL, r.due_at, r.created_at, r.created_at
    FROM reminders r JOIN documents d ON d.id = r.document_id
    WHERE r.id IN ($chosen)
    ORDER BY r.id''');
  await db.customStatement('DELETE FROM reminders WHERE id IN ($chosen)');
}

/// v14: fills appointments.date_origin for appointments saved before it
/// existed, from what is known for sure:
/// - no linked record at all (added by the user) -> user;
/// - linked record still present -> compared with that record: its written
///   next-visit date (document_exact), the date its interval suggests
///   (document_suggested), otherwise the user picked it (user) — see
///   [deriveAppointmentDateOrigin];
/// - linked record since deleted -> left NULL: it cannot be told, and the
///   app then shows only the linked record, with no date-origin line.
/// Nothing else is changed.
Future<void> deriveAppointmentDateOrigins(GeneratedDatabase db) async {
  await db.customStatement(
    "UPDATE appointments SET date_origin = 'user' "
    'WHERE source_document_id IS NULL AND source_document_label IS NULL',
  );
  final rows = await db.customSelect(
    'SELECT a.id, a.date, d.document_date, d.follow_up_date, d.follow_up_instructions, '
    'd.follow_up_kind, d.follow_up_interval_value, d.follow_up_interval_unit '
    'FROM appointments a JOIN documents d ON d.id = a.source_document_id',
  ).get();
  DateTime? at(int? seconds) => seconds == null ? null : DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  for (final r in rows) {
    final followUpDate = at(r.readNullable<int>('follow_up_date'));
    final kind = FollowUpKind.fromDb(r.readNullable<String>('follow_up_kind'));
    // As MedicalDocument.followUp: records saved before v12 have no kind
    // and are classified from what is written.
    final info = kind == null
        ? classifyFollowUp(date: followUpDate, instructions: r.readNullable<String>('follow_up_instructions'))
        : FollowUpInfo(
            kind: kind,
            intervalValue: r.readNullable<int>('follow_up_interval_value'),
            intervalUnit: FollowUpIntervalUnit.fromDb(r.readNullable<String>('follow_up_interval_unit')),
          );
    final origin = deriveAppointmentDateOrigin(
      date: at(r.read<int>('date'))!,
      followUpDate: followUpDate,
      info: info,
      documentDate: at(r.readNullable<int>('document_date')),
    );
    await db.customStatement('UPDATE appointments SET date_origin = ? WHERE id = ?', [origin.dbValue, r.read<int>('id')]);
  }
}

/// v15: one hospital per distinct printed hospital name (by
/// [hospitalMatchKey], so "Apollo Hospitals Pvt Ltd" and "APOLLO HOSPITAL"
/// are one), from documents (by id) then appointments (by id). The first
/// name seen is the display name; the location is the first
/// documents.facility_location written for that hospital. Each record's
/// hospital_id is set; its printed `hospital` text is never changed. No
/// visits are created.
Future<void> backfillHospitals(GeneratedDatabase db) async {
  final docs = await db
      .customSelect(
        "SELECT id, hospital, facility_location FROM documents WHERE trim(coalesce(hospital, '')) <> '' ORDER BY id",
      )
      .get();
  final appts = await db
      .customSelect("SELECT id, hospital FROM appointments WHERE trim(coalesce(hospital, '')) <> '' ORDER BY id")
      .get();
  final names = <String, String>{}; // key -> first name seen
  final locations = <String, String>{}; // key -> first location written
  final docKeys = <int, String>{};
  final apptKeys = <int, String>{};
  String displayName(String name) => name.length > 200 ? name.substring(0, 200) : name;
  for (final r in docs) {
    final name = r.read<String>('hospital').trim();
    final key = hospitalMatchKey(name);
    if (key.isEmpty) continue;
    names.putIfAbsent(key, () => displayName(name));
    final location = r.readNullable<String>('facility_location')?.trim();
    if (location != null && location.isNotEmpty) locations.putIfAbsent(key, () => location);
    docKeys[r.read<int>('id')] = key;
  }
  for (final r in appts) {
    final name = r.read<String>('hospital').trim();
    final key = hospitalMatchKey(name);
    if (key.isEmpty) continue;
    names.putIfAbsent(key, () => displayName(name));
    apptKeys[r.read<int>('id')] = key;
  }
  final now = appNow().millisecondsSinceEpoch ~/ 1000;
  final ids = <String, int>{};
  for (final MapEntry(:key, :value) in names.entries) {
    await db.customStatement(
      'INSERT INTO hospitals (name, location, match_key, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
      [value, locations[key], key, now, now],
    );
    final row = await db
        .customSelect('SELECT id FROM hospitals WHERE match_key = ?', variables: [Variable.withString(key)])
        .getSingle();
    ids[key] = row.read<int>('id');
  }
  for (final MapEntry(:key, :value) in docKeys.entries) {
    await db.customStatement('UPDATE documents SET hospital_id = ? WHERE id = ?', [ids[value], key]);
  }
  for (final MapEntry(:key, :value) in apptKeys.entries) {
    await db.customStatement('UPDATE appointments SET hospital_id = ? WHERE id = ?', [ids[value], key]);
  }
}

/// v19: deletes hospital identifiers (UHID / MR / IP / visit numbers):
/// documents.patient_id_number and visit_id become NULL for every row, and
/// labelled identifier values in documents.extracted_text are replaced by
/// "[removed]" ([redactHospitalIdentifiers]). Nothing else is changed.
Future<void> removeHospitalIdentifiers(GeneratedDatabase db) async {
  await db.customStatement(
    'UPDATE documents SET patient_id_number = NULL, visit_id = NULL '
    'WHERE patient_id_number IS NOT NULL OR visit_id IS NOT NULL',
  );
  final rows = await db.customSelect('SELECT id, extracted_text FROM documents WHERE extracted_text IS NOT NULL').get();
  for (final r in rows) {
    final text = r.read<String>('extracted_text');
    final redacted = redactHospitalIdentifiers(text);
    if (redacted != text) {
      await db.customStatement('UPDATE documents SET extracted_text = ? WHERE id = ?', [redacted, r.read<int>('id')]);
    }
  }
}
