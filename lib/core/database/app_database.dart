import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/documents/data/documents_table.dart';
import 'app_database.steps.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [People, Documents, LabResults, Medicines, ImagingReports, MedicalBills, BillItems],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Opens the on-device database in app-private storage.
  ///
  /// This is the single place a database connection is created. Adding
  /// encryption later (e.g. SQLCipher, with the key fetched from Android
  /// Keystore / iOS Keychain) only changes this factory.
  factory AppDatabase.open() => AppDatabase(
        driftDatabase(
          name: 'medrecords',
          native: const DriftNativeOptions(
            // Application Support, not Documents: on iOS the Documents
            // directory can be exposed through the Files app.
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
      );

  /// Bump this and add a step in [migration] for every schema change.
  /// Then run: dart run drift_dev make-migrations
  @override
  int get schemaVersion => 6;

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
        ),
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
