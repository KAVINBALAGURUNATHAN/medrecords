// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // Existing user records must survive the upgrade unchanged, with the new
  // extraction columns empty (NULL), never filled with placeholders.
  // Synthetic values only.
  test('migration from v1 to v2 keeps every existing record', () async {
    final oldDocumentsData = <v1.DocumentsData>[
      const v1.DocumentsData(
        id: 1,
        documentType: 'labReport',
        title: 'Lab Report',
        documentDate: 1790793000,
        doctor: '01 October 2026',
        hospital: null,
        filePath: '9cb8e65ad9b19a8e2d6557e6c720fb74.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
      ),
      const v1.DocumentsData(
        id: 2,
        documentType: 'prescription',
        title: 'Prescription',
        documentDate: 1789000000,
        doctor: 'Dr. Test',
        hospital: 'Test Clinic',
        filePath: '0123456789abcdef0123456789abcdef.jpg',
        fileKind: 'image',
        createdAt: 1789100000,
      ),
    ];
    final expectedNewDocumentsData = [
      for (final d in oldDocumentsData)
        v2.DocumentsData(
          id: d.id,
          documentType: d.documentType,
          title: d.title,
          documentDate: d.documentDate,
          doctor: d.doctor,
          hospital: d.hospital,
          filePath: d.filePath,
          fileKind: d.fileKind,
          createdAt: d.createdAt,
        ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, oldDocumentsData);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.documents).get(), expectedNewDocumentsData);
        expect(await newDb.select(newDb.labResults).get(), isEmpty);
      },
    );
  });
}
