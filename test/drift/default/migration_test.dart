// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'generated/schema_v8.dart' as v8;
import 'generated/schema_v9.dart' as v9;
import 'generated/schema_v10.dart' as v10;
import 'generated/schema_v11.dart' as v11;
import 'generated/schema_v12.dart' as v12;
import 'generated/schema_v13.dart' as v13;
import 'generated/schema_v14.dart' as v14;
import 'generated/schema_v15.dart' as v15;
import 'generated/schema_v16.dart' as v16;
import 'generated/schema_v17.dart' as v17;
import 'generated/schema_v18.dart' as v18;
import 'generated/schema_v19.dart' as v19;
import 'generated/schema_v20.dart' as v20;
import 'generated/schema_v21.dart' as v21;
import 'generated/schema_v22.dart' as v22;
import 'generated/schema_v23.dart' as v23;
import 'generated/schema_v24.dart' as v24;
import 'generated/schema_v25.dart' as v25;
import 'generated/schema_v26.dart' as v26;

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

  // v6 adds family members. Existing records keep every value and get
  // person_id NULL ("Unassigned"); no person is created or guessed.
  test('migration from v5 to v6 keeps records and leaves them unassigned', () async {
    const oldDocs = <v5.DocumentsData>[
      v5.DocumentsData(
        id: 1,
        documentType: 'labReport',
        title: 'Blood test',
        documentDate: 1790793000,
        hospital: 'Test Lab',
        filePath: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
        patientName: 'Test Patient',
        doctorRole: 'Referring doctor',
      ),
      v5.DocumentsData(
        id: 2,
        documentType: 'prescription',
        title: 'Prescription',
        filePath: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.jpg',
        fileKind: 'image',
        createdAt: 1789100000,
      ),
    ];
    const oldLabs = <v5.LabResultsData>[
      v5.LabResultsData(id: 1, documentId: 1, position: 0, testName: 'Creatinine', value: '0.66', unit: 'mg/dL'),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 5,
      newVersion: 6,
      createOld: v5.DatabaseAtV5.new,
      createNew: v6.DatabaseAtV6.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, oldDocs);
        batch.insertAll(oldDb.labResults, oldLabs);
      },
      validateItems: (newDb) async {
        final docs = await newDb.select(newDb.documents).get();
        expect(docs.map((d) => d.id), [1, 2]);
        expect(docs.map((d) => d.personId), [null, null]);
        expect(docs.first.title, 'Blood test');
        expect(docs.first.patientName, 'Test Patient');
        expect(docs.first.doctorRole, 'Referring doctor');
        expect(docs.first.documentDate, 1790793000);
        expect(await newDb.select(newDb.people).get(), isEmpty);
        final labs = await newDb.select(newDb.labResults).get();
        expect(labs.single.value, '0.66');
      },
    );
  });

  // v7 adds medicine plans and reminders as new, empty tables. Every
  // existing record, person and assignment is kept.
  test('migration from v6 to v7 keeps records and adds empty reminder tables', () async {
    final oldPeople = <v6.PeopleData>[
      v6.PeopleData(id: 1, name: 'Test Person', relation: 'Me', createdAt: 1789000000),
    ];
    const oldDocs = <v6.DocumentsData>[
      v6.DocumentsData(
        id: 1,
        documentType: 'prescription',
        title: 'Prescription',
        documentDate: 1790793000,
        doctor: 'Dr Test',
        filePath: 'cccccccccccccccccccccccccccccccc.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
        followUpInstructions: 'review after 2 weeks',
        personId: 1,
      ),
    ];
    const oldMedicines = <v6.MedicinesData>[
      v6.MedicinesData(id: 1, documentId: 1, position: 0, name: 'Test tablet', frequency: '1-0-1', duration: '5 days'),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 6,
      newVersion: 7,
      createOld: v6.DatabaseAtV6.new,
      createNew: v7.DatabaseAtV7.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, oldPeople);
        batch.insertAll(oldDb.documents, oldDocs);
        batch.insertAll(oldDb.medicines, oldMedicines);
      },
      validateItems: (newDb) async {
        final docs = await newDb.select(newDb.documents).get();
        expect(docs.single.personId, 1);
        expect(docs.single.followUpInstructions, 'review after 2 weeks');
        expect((await newDb.select(newDb.people).get()).single.name, 'Test Person');
        expect((await newDb.select(newDb.medicines).get()).single.frequency, '1-0-1');
        expect(await newDb.select(newDb.medicationPlans).get(), isEmpty);
        expect(await newDb.select(newDb.reminders).get(), isEmpty);
      },
    );
  });

  // v8 adds the emergency card as a new, empty table: nothing is filled in
  // from existing records. Existing people, records and plans are kept.
  test('migration from v7 to v8 keeps records and adds an empty emergency table', () async {
    final oldPeople = <v7.PeopleData>[
      v7.PeopleData(id: 1, name: 'Test Person', relation: 'Me', createdAt: 1789000000),
    ];
    const oldDocs = <v7.DocumentsData>[
      v7.DocumentsData(
        id: 1,
        documentType: 'prescription',
        title: 'Prescription',
        documentDate: 1790793000,
        filePath: 'dddddddddddddddddddddddddddddddd.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
        diagnosis: 'Synthetic diagnosis',
        personId: 1,
      ),
    ];
    final oldPlans = <v7.MedicationPlansData>[
      v7.MedicationPlansData(
        id: 1,
        personId: 1,
        documentId: 1,
        medicineName: 'Test tablet',
        startDate: 1790793000,
        times: '08:00',
        asNeeded: 0,
        active: 1,
        createdAt: 1790859000,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 7,
      newVersion: 8,
      createOld: v7.DatabaseAtV7.new,
      createNew: v8.DatabaseAtV8.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, oldPeople);
        batch.insertAll(oldDb.documents, oldDocs);
        batch.insertAll(oldDb.medicationPlans, oldPlans);
      },
      validateItems: (newDb) async {
        expect((await newDb.select(newDb.people).get()).single.relation, 'Me');
        final docs = await newDb.select(newDb.documents).get();
        expect(docs.single.diagnosis, 'Synthetic diagnosis');
        expect(docs.single.personId, 1);
        expect((await newDb.select(newDb.medicationPlans).get()).single.medicineName, 'Test tablet');
        expect(await newDb.select(newDb.emergencyInfo).get(), isEmpty);
      },
    );
  });

  test('v8 emergency_info rejects an unknown blood group and cascades on person delete', () async {
    final schema = await verifier.schemaAt(7);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 8);
    await db.customStatement("INSERT INTO people (id, name, created_at) VALUES (1, 'Test', 0)");
    await db.customStatement(
      "INSERT INTO emergency_info (person_id, blood_group, allergies, updated_at) VALUES (1, 'O+', 'Synthetic', 0)",
    );
    await db.customStatement("INSERT INTO people (id, name, created_at) VALUES (2, 'Other', 0)");
    await expectLater(
      db.customStatement("INSERT INTO emergency_info (person_id, blood_group, updated_at) VALUES (2, 'Z', 0)"),
      throwsA(anything),
    );
    await db.customStatement('DELETE FROM people WHERE id = 1');
    expect(await db.select(db.emergencyInfo).get(), isEmpty);
    await db.close();
  });

  // v9 adds the time of the next doctor visit. Existing records keep their
  // follow-up date and get no time (NULL); nothing is guessed.
  test('migration from v8 to v9 keeps records and leaves follow_up_time empty', () async {
    const oldDocs = <v8.DocumentsData>[
      v8.DocumentsData(
        id: 1,
        documentType: 'appointment',
        title: 'Appointment',
        documentDate: 1790793000,
        filePath: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
        followUpDate: 1791993000,
        followUpInstructions: 'Review after 2 weeks',
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 8,
      newVersion: 9,
      createOld: v8.DatabaseAtV8.new,
      createNew: v9.DatabaseAtV9.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch.insertAll(oldDb.documents, oldDocs),
      validateItems: (newDb) async {
        final doc = (await newDb.select(newDb.documents).get()).single;
        expect(doc.followUpInstructions, 'Review after 2 weeks');
        expect(doc.followUpDate, 1791993000);
        expect(doc.followUpTime, null);
      },
    );
  });

  // v10 adds indexes only. Every row of every table is kept exactly as it
  // was, and the new indexes exist.
  test('migration from v9 to v10 keeps every row and adds the indexes', () async {
    const people = <v9.PeopleData>[v9.PeopleData(id: 1, name: 'Synthetic Asha', relation: 'Me', createdAt: 1789000000)];
    const docs = <v9.DocumentsData>[
      v9.DocumentsData(
        id: 1,
        documentType: 'labReport',
        title: 'Blood test',
        documentDate: 1790793000,
        filePath: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
        extractedText: 'HAEMOGLOBIN 13.2 g/dL',
        contentHash: 'abc123',
        personId: 1,
      ),
      v9.DocumentsData(
        id: 2,
        documentType: 'prescription',
        title: 'Prescription',
        filePath: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.jpg',
        fileKind: 'image',
        createdAt: 1789100000,
        followUpDate: 1791993000,
        followUpTime: '10:30',
      ),
    ];
    const labs = <v9.LabResultsData>[
      v9.LabResultsData(id: 1, documentId: 1, position: 0, testName: 'Haemoglobin', value: '13.2', unit: 'g/dL'),
    ];
    const meds = <v9.MedicinesData>[v9.MedicinesData(id: 1, documentId: 2, position: 0, name: 'Paracetamol 500')];
    const items = <v9.BillItemsData>[v9.BillItemsData(id: 1, documentId: 2, position: 0, description: 'Consultation')];
    const plans = <v9.MedicationPlansData>[
      v9.MedicationPlansData(
        id: 1,
        personId: 1,
        documentId: 2,
        medicineName: 'Paracetamol 500',
        startDate: 1790793000,
        times: '08:00',
        asNeeded: 0,
        active: 1,
        createdAt: 1790859000,
      ),
    ];
    const reminders = <v9.RemindersData>[
      v9.RemindersData(
        id: 1,
        personId: 1,
        documentId: 2,
        kind: 'follow_up',
        title: 'Doctor visit',
        dueAt: 1791993000,
        notify: 1,
        done: 0,
        createdAt: 1790859000,
      ),
    ];

    List<Map<String, Object?>> json(Iterable<DataClass> rows) => [for (final r in rows) r.toJson()];

    await verifier.testWithDataIntegrity(
      oldVersion: 9,
      newVersion: 10,
      createOld: v9.DatabaseAtV9.new,
      createNew: v10.DatabaseAtV10.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.labResults, labs);
        batch.insertAll(oldDb.medicines, meds);
        batch.insertAll(oldDb.billItems, items);
        batch.insertAll(oldDb.medicationPlans, plans);
        batch.insertAll(oldDb.reminders, reminders);
      },
      validateItems: (newDb) async {
        expect(json(await newDb.select(newDb.people).get()), json(people));
        expect(json(await newDb.select(newDb.documents).get()), json(docs));
        expect(json(await newDb.select(newDb.labResults).get()), json(labs));
        expect(json(await newDb.select(newDb.medicines).get()), json(meds));
        expect(json(await newDb.select(newDb.billItems).get()), json(items));
        expect(json(await newDb.select(newDb.medicationPlans).get()), json(plans));
        expect(json(await newDb.select(newDb.reminders).get()), json(reminders));

        final indexes = (await newDb
                .customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%'")
                .get())
            .map((r) => r.read<String>('name'))
            .toSet();
        expect(indexes, {
          'documents_timeline_idx',
          'documents_content_hash_idx',
          'documents_person_id_idx',
          'lab_results_document_id_idx',
          'medicines_document_id_idx',
          'bill_items_document_id_idx',
          'medication_plans_person_id_idx',
          'medication_plans_document_id_idx',
          'reminders_person_id_idx',
          'reminders_document_id_idx',
        });
      },
    );
  });

  // v11 adds the page a lab row / medicine was read from. Existing rows are
  // kept exactly as they were, with page NULL (never guessed).
  test('migration from v10 to v11 keeps every row and leaves page empty', () async {
    const docs = <v10.DocumentsData>[
      v10.DocumentsData(
        id: 1,
        documentType: 'labReport',
        title: 'Blood test',
        documentDate: 1790793000,
        filePath: 'cccccccccccccccccccccccccccccccc.pdf',
        fileKind: 'pdf',
        createdAt: 1790859000,
      ),
    ];
    const labs = <v10.LabResultsData>[
      v10.LabResultsData(
        id: 1,
        documentId: 1,
        position: 0,
        testName: 'Haemoglobin',
        value: '13.2',
        unit: 'g/dL',
        referenceRange: '13.0 - 17.0',
        method: 'Photometry',
      ),
      v10.LabResultsData(id: 2, documentId: 1, position: 1, testName: 'Haemoglobin', value: '13.2', unit: 'g/dL'),
    ];
    const meds = <v10.MedicinesData>[
      v10.MedicinesData(id: 1, documentId: 1, position: 0, name: 'Metformin', dosage: '500 mg', frequency: 'BD'),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 10,
      newVersion: 11,
      createOld: v10.DatabaseAtV10.new,
      createNew: v11.DatabaseAtV11.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.labResults, labs);
        batch.insertAll(oldDb.medicines, meds);
      },
      validateItems: (newDb) async {
        final rows = await newDb.select(newDb.labResults).get();
        expect(rows.length, 2, reason: 'repeated rows are never removed');
        for (final (i, r) in rows.indexed) {
          expect(r.testName, labs[i].testName);
          expect(r.value, labs[i].value);
          expect(r.unit, labs[i].unit);
          expect(r.referenceRange, labs[i].referenceRange);
          expect(r.method, labs[i].method);
          expect(r.page, null);
        }
        final med = (await newDb.select(newDb.medicines).get()).single;
        expect(med.name, 'Metformin');
        expect(med.dosage, '500 mg');
        expect(med.page, null);
        expect((await newDb.select(newDb.documents).get()).single.documentDate, 1790793000);
      },
    );
  });

  test('migration from v11 to v12 keeps records, leaves follow-up kind empty '
      'and turns open visit reminders into appointments', () async {
    const people = <v11.PeopleData>[
      v11.PeopleData(id: 1, name: 'Asha', createdAt: 1790000000),
    ];
    const docs = <v11.DocumentsData>[
      // Written visit date and time, with two visit reminders.
      v11.DocumentsData(
        id: 1,
        documentType: 'prescription',
        title: 'Prescription',
        documentDate: 1789000000,
        doctor: 'Dr Test Kumar',
        hospital: 'Test Hospital',
        filePath: 'dddddddddddddddddddddddddddddddd.pdf',
        fileKind: 'pdf',
        createdAt: 1789100000,
        followUpDate: 1791000000,
        followUpTime: '10:30',
        followUpInstructions: 'Next visit',
        personId: 1,
      ),
      // Only instructions: no follow-up date.
      v11.DocumentsData(
        id: 2,
        documentType: 'doctorVisit',
        title: 'Visit',
        filePath: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee.pdf',
        fileKind: 'pdf',
        createdAt: 1789200000,
        followUpInstructions: 'Review after 4 weeks',
      ),
    ];
    const reminders = <v11.RemindersData>[
      // Day before (earliest): converted.
      v11.RemindersData(
        id: 1,
        documentId: 1,
        kind: 'follow_up',
        title: 'Doctor visit with Dr Test Kumar',
        dueAt: 1790900000,
        notify: 1,
        done: 0,
        createdAt: 1789100100,
      ),
      // Two hours before: left as it was.
      v11.RemindersData(
        id: 2,
        documentId: 1,
        kind: 'follow_up',
        title: 'Doctor visit with Dr Test Kumar',
        dueAt: 1790990000,
        notify: 1,
        done: 0,
        createdAt: 1789100100,
      ),
      // Record without a follow-up date: not touched.
      v11.RemindersData(
        id: 3,
        documentId: 2,
        kind: 'follow_up',
        title: 'Doctor visit',
        dueAt: 1791500000,
        notify: 1,
        done: 0,
        createdAt: 1789200100,
      ),
      // Repeat test: not touched.
      v11.RemindersData(
        id: 4,
        documentId: 1,
        kind: 'repeat_test',
        title: 'Repeat: Prescription',
        dueAt: 1795000000,
        notify: 1,
        done: 0,
        createdAt: 1789100100,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 11,
      newVersion: 12,
      createOld: v11.DatabaseAtV11.new,
      createNew: v12.DatabaseAtV12.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.reminders, reminders);
      },
      validateItems: (newDb) async {
        final rows = await (newDb.select(newDb.documents)
              ..orderBy([(d) => OrderingTerm(expression: d.id)]))
            .get();
        expect(rows.length, 2);
        for (final (i, r) in rows.indexed) {
          expect(r.title, docs[i].title);
          expect(r.followUpDate, docs[i].followUpDate);
          expect(r.followUpTime, docs[i].followUpTime);
          expect(r.followUpInstructions, docs[i].followUpInstructions);
          expect(r.followUpKind, null);
          expect(r.followUpIntervalValue, null);
          expect(r.followUpIntervalUnit, null);
        }
        final appt = (await newDb.select(newDb.appointments).get()).single;
        expect(appt.sourceDocumentId, 1);
        expect(appt.personId, 1);
        expect(appt.date, 1791000000, reason: 'the visit date on the record');
        expect(appt.time, '10:30');
        expect(appt.doctor, 'Dr Test Kumar');
        expect(appt.hospital, 'Test Hospital');
        expect(appt.sourceDocumentLabel, 'Prescription');
        expect(appt.reminderEnabled, 1);
        expect(appt.reminderOffset, 'custom');
        expect(appt.reminderAt, 1790900000, reason: 'same alert time');
        final left = await (newDb.select(newDb.reminders)
              ..orderBy([(r) => OrderingTerm(expression: r.id)]))
            .get();
        expect(left.map((r) => r.id), [2, 3, 4]);
      },
    );
  });

  test('migration from v12 to v13 keeps plans, adds an empty dose log and '
      'counts doses of existing plans only from the upgrade', () async {
    const people = <v12.PeopleData>[v12.PeopleData(id: 1, name: 'Asha', createdAt: 1780000000)];
    const plans = <v12.MedicationPlansData>[
      v12.MedicationPlansData(
        id: 1,
        personId: 1,
        medicineName: 'Synthetic tablet 5 mg',
        dosage: '1 tablet',
        startDate: 1780000000,
        times: '08:00,21:00',
        asNeeded: 0,
        active: 1,
        createdAt: 1780000000,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 12,
      newVersion: 13,
      createOld: v12.DatabaseAtV12.new,
      createNew: v13.DatabaseAtV13.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.medicationPlans, plans);
      },
      validateItems: (newDb) async {
        final plan = (await newDb.select(newDb.medicationPlans).get()).single;
        expect(plan.medicineName, 'Synthetic tablet 5 mg');
        expect(plan.times, '08:00,21:00');
        expect(plan.createdAt, 1780000000, reason: 'created_at is not changed');
        // The pinned test clock: 2026-10-02 09:00.
        expect(plan.doseLogFrom, DateTime(2026, 10, 2, 9).millisecondsSinceEpoch ~/ 1000);
        expect(await newDb.select(newDb.doseLog).get(), isEmpty);
      },
    );
  });

  test('v13 dose_log: one row per plan and time, checked status, cascades with its plan', () async {
    final schema = await verifier.schemaAt(13);
    final db = AppDatabase(schema.newConnection());
    await db.customStatement('PRAGMA foreign_keys = ON');
    await db.customStatement("INSERT INTO medication_plans (id, medicine_name, start_date, times, created_at) "
        "VALUES (1, 'Synthetic', 1780000000, '08:00', 1780000000)");
    await db.customStatement(
        "INSERT INTO dose_log (plan_id, scheduled_at, status, acted_at, created_at) VALUES (1, 1790000000, 'taken', 1790000100, 1790000100)");
    await expectLater(
      db.customStatement(
          "INSERT INTO dose_log (plan_id, scheduled_at, status, created_at) VALUES (1, 1790000000, 'skipped', 1790000100)"),
      throwsA(anything),
      reason: 'unique (plan_id, scheduled_at)',
    );
    await expectLater(
      db.customStatement(
          "INSERT INTO dose_log (plan_id, scheduled_at, status, created_at) VALUES (1, 1790003600, 'forgotten', 1790000100)"),
      throwsA(anything),
      reason: 'status is taken / skipped / missed',
    );
    await db.customStatement('DELETE FROM medication_plans WHERE id = 1');
    expect((await db.customSelect('SELECT COUNT(*) AS n FROM dose_log').getSingle()).read<int>('n'), 0);
    await db.close();
  });

  test('migration from v13 to v14 keeps appointments and records where each date came from', () async {
    int sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;
    final docs = <v13.DocumentsData>[
      // 1: written next-visit date 10 Oct 2026.
      v13.DocumentsData(
        id: 1,
        documentType: 'prescription',
        title: 'Prescription',
        documentDate: sec(DateTime(2026, 9, 15)),
        filePath: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.pdf',
        fileKind: 'pdf',
        createdAt: 1789100000,
        followUpDate: sec(DateTime(2026, 10, 10)),
        followUpKind: 'exact_date',
      ),
      // 2: "Review after 4 weeks" from 15 Sep 2026 -> suggested 13 Oct.
      v13.DocumentsData(
        id: 2,
        documentType: 'prescription',
        title: 'Prescription',
        documentDate: sec(DateTime(2026, 9, 15)),
        filePath: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.pdf',
        fileKind: 'pdf',
        createdAt: 1789100000,
        followUpInstructions: 'Review after 4 weeks',
        followUpKind: 'interval',
        followUpIntervalValue: 4,
        followUpIntervalUnit: 'weeks',
      ),
      // 3: no follow-up written at all, no document date (the bug report).
      const v13.DocumentsData(
        id: 3,
        documentType: 'prescription',
        title: 'Prescription',
        filePath: 'cccccccccccccccccccccccccccccccc.pdf',
        fileKind: 'pdf',
        createdAt: 1789100000,
      ),
      // 4: pre-v12 record (no kind): instructions only.
      v13.DocumentsData(
        id: 4,
        documentType: 'doctorVisit',
        title: 'Visit',
        documentDate: sec(DateTime(2026, 9, 1)),
        filePath: 'dddddddddddddddddddddddddddddddd.pdf',
        fileKind: 'pdf',
        createdAt: 1789100000,
        followUpInstructions: 'Review after 2 weeks',
      ),
    ];
    v13.AppointmentsData appt(int id, DateTime date, {int? doc, String? label}) => v13.AppointmentsData(
          id: id,
          date: sec(date),
          time: '10:00',
          sourceDocumentId: doc,
          sourceDocumentLabel: label ?? (doc == null ? null : 'Prescription — 15 Sep 2026'),
          reminderEnabled: 1,
          reminderOffset: 'day_before',
          reminderTime: '09:00',
          createdAt: 1789200000,
          updatedAt: 1789200000,
        );
    final appointments = [
      appt(1, DateTime(2026, 10, 10), doc: 1), // the written date
      appt(2, DateTime(2026, 10, 12), doc: 1), // changed by the user
      appt(3, DateTime(2026, 10, 13), doc: 2), // the suggestion, unchanged
      appt(4, DateTime(2026, 10, 15), doc: 3), // picked: nothing written
      appt(5, DateTime(2026, 10, 15)), // added by the user
      appt(6, DateTime(2026, 10, 15), label: 'Prescription — 1 Sep 2026'), // document since deleted
      appt(7, DateTime(2026, 9, 15), doc: 4), // pre-v12 instructions: suggested 2 weeks after 1 Sep
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 13,
      newVersion: 14,
      createOld: v13.DatabaseAtV13.new,
      createNew: v14.DatabaseAtV14.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.appointments, appointments);
      },
      validateItems: (newDb) async {
        final rows = await (newDb.select(newDb.appointments)..orderBy([(a) => OrderingTerm(expression: a.id)])).get();
        expect(rows.map((r) => r.dateOrigin), [
          'document_exact',
          'user',
          'document_suggested',
          'user',
          'user',
          null,
          'document_suggested',
        ]);
        for (final (i, r) in rows.indexed) {
          final old = appointments[i];
          expect(r.date, old.date, reason: 'dates are not changed');
          expect(r.time, old.time);
          expect(r.sourceDocumentId, old.sourceDocumentId);
          expect(r.sourceDocumentLabel, old.sourceDocumentLabel);
          expect(r.reminderEnabled, 1);
          expect(r.reminderOffset, 'day_before');
          expect(r.reminderTime, '09:00');
          expect(r.updatedAt, old.updatedAt, reason: 'updated_at is not changed');
          expect(r.reminderMorningOf, 0, reason: 'the second alert is opt-in');
        }
      },
    );
  });

  test('migration from v14 to v15 keeps records and files them under one hospital per name', () async {
    const people = [
      v14.PeopleData(id: 1, name: 'Synthetic Asha', createdAt: 1789000000),
      v14.PeopleData(id: 2, name: 'Synthetic Ravi', createdAt: 1789000000),
    ];
    v14.DocumentsData doc(int id, {String? hospital, String? location, int? person}) => v14.DocumentsData(
          id: id,
          documentType: 'labReport',
          title: 'Report $id',
          documentDate: 1789000000 + id,
          hospital: hospital,
          facilityLocation: location,
          filePath: '${'$id'.padLeft(32, 'a')}.pdf',
          fileKind: 'pdf',
          createdAt: 1789100000,
          visitId: id == 1 ? 'V-77' : null,
          personId: person,
        );
    final docs = [
      doc(1, hospital: 'Apollo Hospitals Pvt Ltd', person: 1),
      doc(2, hospital: 'APOLLO HOSPITAL', location: 'Greams Road, Chennai', person: 2),
      doc(3, hospital: '  City Clinic  '),
      doc(4),
      doc(5, hospital: '   '),
    ];
    const appointments = [
      v14.AppointmentsData(
        id: 1, personId: 1, date: 1790000000, hospital: 'Apollo Hospital.', reminderEnabled: 0, //
        createdAt: 1789200000, updatedAt: 1789200000, reminderMorningOf: 0,
      ),
      v14.AppointmentsData(
        id: 2, date: 1790000000, hospital: 'Sunrise Eye Care', reminderEnabled: 0, //
        createdAt: 1789200000, updatedAt: 1789200000, reminderMorningOf: 0,
      ),
      v14.AppointmentsData(
        id: 3, date: 1790000000, reminderEnabled: 0, createdAt: 1789200000, updatedAt: 1789200000, //
        reminderMorningOf: 0,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 14,
      newVersion: 15,
      createOld: v14.DatabaseAtV14.new,
      createNew: v15.DatabaseAtV15.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.appointments, appointments);
      },
      validateItems: (newDb) async {
        final hospitals = await (newDb.select(newDb.hospitals)..orderBy([(h) => OrderingTerm(expression: h.id)])).get();
        expect(hospitals.map((h) => (h.name, h.matchKey, h.location)), [
          ('Apollo Hospitals Pvt Ltd', 'apollo hospital', 'Greams Road, Chennai'),
          ('City Clinic', 'city clinic', null),
          ('Sunrise Eye Care', 'sunrise eye care', null),
        ]);
        final apollo = hospitals[0].id;
        final rows = await (newDb.select(newDb.documents)..orderBy([(d) => OrderingTerm(expression: d.id)])).get();
        expect(rows.map((d) => d.hospitalId), [apollo, apollo, hospitals[1].id, null, null]);
        for (final (i, r) in rows.indexed) {
          expect(r.hospital, docs[i].hospital, reason: 'printed hospital text is never changed');
          expect(r.visitId, docs[i].visitId, reason: 'printed Visit ID is untouched');
          expect(r.personId, docs[i].personId);
          expect(r.documentDate, docs[i].documentDate);
          expect(r.hospitalVisitId, null, reason: 'no visit is created automatically');
        }
        final appts = await (newDb.select(newDb.appointments)..orderBy([(a) => OrderingTerm(expression: a.id)])).get();
        expect(appts.map((a) => a.hospitalId), [apollo, hospitals[2].id, null]);
        expect(appts.map((a) => a.hospital), ['Apollo Hospital.', 'Sunrise Eye Care', null]);
        expect(appts.map((a) => a.hospitalVisitId), [null, null, null]);
        expect(await newDb.select(newDb.hospitalVisits).get(), isEmpty);
      },
    );
  });

  test('migration from v15 to v16 keeps every reminder and adds the general reminder columns', () async {
    const people = [v15.PeopleData(id: 1, name: 'Synthetic Asha', createdAt: 1789000000)];
    const hospitals = [
      v15.HospitalsData(id: 1, name: 'Synthetic Clinic', matchKey: 'synthetic clinic', createdAt: 1789000000, updatedAt: 1789000000),
    ];
    const reminders = [
      v15.RemindersData(
        id: 1, personId: 1, kind: 'repeat_test', title: 'Repeat HbA1c', dueAt: 1790000000, //
        notify: 1, done: 0, createdAt: 1789100000,
      ),
      v15.RemindersData(
        id: 2, kind: 'custom', title: 'Renew insurance', dueAt: 1791000000, notify: 0, done: 1, //
        createdAt: 1789200000,
      ),
      v15.RemindersData(
        id: 3, personId: 1, kind: 'follow_up', title: 'Eye check', dueAt: 1792000000, notify: 1, done: 0, //
        createdAt: 1789300000,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 15,
      newVersion: 16,
      createOld: v15.DatabaseAtV15.new,
      createNew: v16.DatabaseAtV16.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.hospitals, hospitals);
        batch.insertAll(oldDb.reminders, reminders);
      },
      validateItems: (newDb) async {
        final rows = await (newDb.select(newDb.reminders)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(rows, hasLength(3));
        for (final (i, r) in rows.indexed) {
          final old = reminders[i];
          expect(r.id, old.id);
          expect(r.personId, old.personId);
          expect(r.kind, old.kind, reason: 'categories are not rewritten');
          expect(r.title, old.title);
          expect(r.dueAt, old.dueAt);
          expect(r.notify, old.notify);
          expect(r.done, old.done);
          expect(r.createdAt, old.createdAt);
          expect(r.hasTime, 1, reason: 'every reminder before v16 had a time');
          expect(r.description, isNull);
          expect(r.hospitalId, isNull);
          expect(r.snoozedUntil, isNull);
        }
      },
    );
  });

  test('v16 reminders.hospital_id is cleared when the hospital is deleted', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final hospital = await db.into(db.hospitals).insert(
          HospitalsCompanion.insert(name: 'Synthetic Clinic', matchKey: 'synthetic clinic'),
        );
    final id = await db.into(db.reminders).insert(RemindersCompanion.insert(
          kind: 'document',
          title: 'Collect report',
          dueAt: DateTime(2026, 11, 2),
          hasTime: const Value(false),
          hospitalId: Value(hospital),
        ));
    await (db.delete(db.hospitals)..where((h) => h.id.equals(hospital))).go();
    final row = await (db.select(db.reminders)..where((r) => r.id.equals(id))).getSingle();
    expect(row.hospitalId, isNull);
    expect(row.hasTime, isFalse);
    expect(row.title, 'Collect report');
  });

  test('migration from v16 to v17 keeps every record and adds an empty reference_sections table', () async {
    const people = [v16.PeopleData(id: 1, name: 'Synthetic Asha', createdAt: 1789000000)];
    const docs = [
      v16.DocumentsData(
        id: 1, personId: 1, documentType: 'lab_report', title: 'Synthetic kidney panel', //
        filePath: 'docs/1.pdf', fileKind: 'pdf', createdAt: 1789100000, documentDate: 1789000000,
        extractedText: 'eGFR 88.10 mL/min/1.73m2 >60\nG1 Normal or high >=90',
      ),
      v16.DocumentsData(
        id: 2, documentType: 'prescription', title: 'Synthetic prescription', filePath: 'docs/2.jpg', //
        fileKind: 'image', createdAt: 1789200000,
      ),
    ];
    const labs = [
      v16.LabResultsData(id: 1, documentId: 1, position: 0, testName: 'eGFR', value: '88.10', unit: 'mL/min/1.73m2', referenceRange: '>60', page: 1),
      v16.LabResultsData(id: 2, documentId: 1, position: 1, testName: 'Creatinine', value: '0.9', unit: 'mg/dL'),
    ];
    const meds = [v16.MedicinesData(id: 1, documentId: 2, position: 0, name: 'Synthetic tablet 5 mg', dosage: '1-0-1')];
    await verifier.testWithDataIntegrity(
      oldVersion: 16,
      newVersion: 17,
      createOld: v16.DatabaseAtV16.new,
      createNew: v17.DatabaseAtV17.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.labResults, labs);
        batch.insertAll(oldDb.medicines, meds);
      },
      validateItems: (newDb) async {
        final d = await (newDb.select(newDb.documents)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(d.map((r) => (r.id, r.title, r.extractedText, r.personId)),
            [for (final o in docs) (o.id, o.title, o.extractedText, o.personId)]);
        final l = await (newDb.select(newDb.labResults)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(l.map((r) => (r.testName, r.value, r.unit, r.referenceRange, r.page)),
            [for (final o in labs) (o.testName, o.value, o.unit, o.referenceRange, o.page)]);
        final m = await newDb.select(newDb.medicines).get();
        expect(m.single.name, meds.single.name);
        expect(await newDb.select(newDb.referenceSections).get(), isEmpty, reason: 'nothing is backfilled');
      },
    );
  });

  test('v17 reference sections are deleted with their record', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final doc = await db.into(db.documents).insert(DocumentsCompanion.insert(
          documentType: 'lab_report', title: 'Synthetic', filePath: 'x.pdf', fileKind: 'pdf'));
    await db.into(db.referenceSections).insert(
        ReferenceSectionsCompanion.insert(documentId: doc, position: 0, body: 'G1 Normal or high >=90'));
    final row = await db.select(db.referenceSections).getSingle();
    expect(row.kind, 'reference_table');
    await (db.delete(db.documents)..where((d) => d.id.equals(doc))).go();
    expect(await db.select(db.referenceSections).get(), isEmpty);
  });

  test('migration from v17 to v18 keeps every record and leaves the date kind unknown', () async {
    const people = [v17.PeopleData(id: 1, name: 'Synthetic Asha', createdAt: 1789000000)];
    const docs = [
      v17.DocumentsData(
        id: 1, personId: 1, documentType: 'lab_report', title: 'Synthetic CBC', //
        filePath: 'docs/1.pdf', fileKind: 'pdf', createdAt: 1789100000, documentDate: 1789000000,
        reportDate: 1789086400, extractedText: 'Collected on 01/09/2026\nHb 13.2 g/dL',
      ),
      v17.DocumentsData(
        id: 2, documentType: 'prescription', title: 'Synthetic prescription', filePath: 'docs/2.jpg', //
        fileKind: 'image', createdAt: 1789200000, documentDate: 1789150000, doctor: 'Dr. Synthetic',
      ),
      v17.DocumentsData(
        id: 3, documentType: 'invoice', title: 'Synthetic bill', filePath: 'docs/3.pdf', //
        fileKind: 'pdf', createdAt: 1789300000,
      ),
    ];
    const labs = [v17.LabResultsData(id: 1, documentId: 1, position: 0, testName: 'Haemoglobin', value: '13.2', unit: 'g/dL')];
    const refs = [v17.ReferenceSectionsData(id: 1, documentId: 1, position: 0, kind: 'reference_table', body: 'G1 >=90')];
    await verifier.testWithDataIntegrity(
      oldVersion: 17,
      newVersion: 18,
      createOld: v17.DatabaseAtV17.new,
      createNew: v18.DatabaseAtV18.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.labResults, labs);
        batch.insertAll(oldDb.referenceSections, refs);
      },
      validateItems: (newDb) async {
        final d = await (newDb.select(newDb.documents)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(
          d.map((r) => (r.id, r.title, r.documentType, r.documentDate, r.reportDate, r.doctor, r.extractedText, r.personId, r.createdAt)),
          [for (final o in docs) (o.id, o.title, o.documentType, o.documentDate, o.reportDate, o.doctor, o.extractedText, o.personId, o.createdAt)],
        );
        expect(d.map((r) => r.documentDateKind), everyElement(isNull), reason: 'no backfill: legacy rows stay unknown');
        final l = await newDb.select(newDb.labResults).get();
        expect(l.single.value, '13.2');
        final rs = await newDb.select(newDb.referenceSections).get();
        expect(rs.single.body, 'G1 >=90');
      },
    );
  });

  test('migration from v18 to v19 keeps every record, deletes hospital identifiers and adds empty discharge tables',
      () async {
    const people = [v18.PeopleData(id: 1, name: 'Synthetic Asha', createdAt: 1789000000)];
    const docs = [
      v18.DocumentsData(
        id: 1, personId: 1, documentType: 'dischargeSummary', title: 'Synthetic discharge', //
        filePath: 'medical_records/2026/06/a.pdf', fileKind: 'pdf', createdAt: 1789100000, documentDate: 1789000000,
        documentDateKind: 'discharge', patientName: 'Synthetic Asha', patientIdNumber: 'SYN-UHID-1', visitId: 'IP-77',
        diagnosis: 'Acute gastroenteritis', doctor: 'Dr. Synthetic',
        extractedText: 'DISCHARGE SUMMARY\nUHID: SYN-0042 IP No: IP/24/1234\nDiagnosis: Fever\nHb 13.2 g/dL',
      ),
      v18.DocumentsData(
        id: 2, documentType: 'labReport', title: 'Synthetic CBC', filePath: 'docs/2.pdf', //
        fileKind: 'pdf', createdAt: 1789200000, patientIdNumber: 'MR-5', extractedText: 'Haemoglobin 13.2 g/dL',
      ),
    ];
    const labs = [v18.LabResultsData(id: 1, documentId: 2, position: 0, testName: 'Haemoglobin', value: '13.2', unit: 'g/dL')];
    const meds = [v18.MedicinesData(id: 1, documentId: 1, position: 0, name: 'Synthetic tablet 5 mg', dosage: '1-0-1')];
    await verifier.testWithDataIntegrity(
      oldVersion: 18,
      newVersion: 19,
      createOld: v18.DatabaseAtV18.new,
      createNew: v19.DatabaseAtV19.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.labResults, labs);
        batch.insertAll(oldDb.medicines, meds);
      },
      validateItems: (newDb) async {
        final d = await (newDb.select(newDb.documents)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(
          d.map((r) => (r.id, r.title, r.documentType, r.documentDate, r.documentDateKind, r.patientName, r.diagnosis,
              r.doctor, r.personId, r.createdAt, r.filePath)),
          [
            for (final o in docs)
              (o.id, o.title, o.documentType, o.documentDate, o.documentDateKind, o.patientName, o.diagnosis, o.doctor,
                  o.personId, o.createdAt, o.filePath),
          ],
        );
        expect(d.map((r) => (r.patientIdNumber, r.visitId)), everyElement((null, null)), reason: 'identifiers deleted');
        expect(d[0].extractedText, 'DISCHARGE SUMMARY\nUHID: [removed] IP No: [removed]\nDiagnosis: Fever\nHb 13.2 g/dL');
        expect(d[1].extractedText, 'Haemoglobin 13.2 g/dL', reason: 'text without identifiers is unchanged');
        expect((await newDb.select(newDb.labResults).getSingle()).value, '13.2');
        final m = await newDb.select(newDb.medicines).getSingle();
        expect((m.name, m.dosage, m.route), ('Synthetic tablet 5 mg', '1-0-1', null));
        expect(await newDb.select(newDb.dischargeDetails).get(), isEmpty, reason: 'nothing is backfilled');
        expect(await newDb.select(newDb.dischargeItems).get(), isEmpty);
      },
    );
  });

  test('v19 discharge details and items are deleted with their record', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final doc = await db.into(db.documents).insert(DocumentsCompanion.insert(
          documentType: 'dischargeSummary', title: 'Synthetic', filePath: 'x.pdf', fileKind: 'pdf'));
    await db.into(db.dischargeDetails).insert(DischargeDetailsCompanion.insert(documentId: Value(doc), ward: const Value('CCU')));
    await db.into(db.dischargeItems).insert(
        DischargeItemsCompanion.insert(documentId: doc, kind: 'diagnosis', position: 0, itemText: 'LBBB'));
    await (db.delete(db.documents)..where((d) => d.id.equals(doc))).go();
    expect(await db.select(db.dischargeDetails).get(), isEmpty);
    expect(await db.select(db.dischargeItems).get(), isEmpty);
  });

  test('migration from v19 to v20 gives every record one page: its own file, unchanged', () async {
    const docs = [
      v19.DocumentsData(
        id: 1, documentType: 'labReport', title: 'Synthetic CBC', filePath: 'medical_records/2026/06/a.jpg', //
        fileKind: 'image', createdAt: 1789100000, contentHash: 'h1', extractedText: 'Hb 13.2',
      ),
      v19.DocumentsData(
        id: 2, documentType: 'prescription', title: 'Synthetic Rx', filePath: '0123456789abcdef0123456789abcdef.pdf', //
        fileKind: 'pdf', createdAt: 1789200000,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 19,
      newVersion: 20,
      createOld: v19.DatabaseAtV19.new,
      createNew: v20.DatabaseAtV20.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch.insertAll(oldDb.documents, docs),
      validateItems: (newDb) async {
        final d = await (newDb.select(newDb.documents)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(d.map((r) => (r.id, r.title, r.filePath, r.fileKind, r.contentHash, r.extractedText)),
            [for (final o in docs) (o.id, o.title, o.filePath, o.fileKind, o.contentHash, o.extractedText)]);
        final p = await (newDb.select(newDb.documentPages)..orderBy([(r) => OrderingTerm(expression: r.documentId)])).get();
        expect(p.map((r) => (r.documentId, r.position, r.filePath, r.fileKind, r.rotation, r.contentHash)), [
          (1, 0, 'medical_records/2026/06/a.jpg', 'image', 0, 'h1'),
          (2, 0, '0123456789abcdef0123456789abcdef.pdf', 'pdf', 0, null),
        ]);
      },
    );
  });

  test('migration from v20 to v21 keeps every lab row approved and adds no review rows', () async {
    const docs = [
      v20.DocumentsData(
        id: 1, documentType: 'labReport', title: 'Synthetic KFT', filePath: 'medical_records/2026/10/k.pdf', //
        fileKind: 'pdf', createdAt: 1790000000,
      ),
    ];
    const labs = [
      v20.LabResultsData(id: 1, documentId: 1, position: 0, testName: 'BUN', value: '15', unit: 'mg/dL'),
      v20.LabResultsData(id: 2, documentId: 1, position: 1, testName: 'Creatinine', value: '1.0', unit: 'mg/dL'),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 20,
      newVersion: 21,
      createOld: v20.DatabaseAtV20.new,
      createNew: v21.DatabaseAtV21.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.labResults, labs);
      },
      validateItems: (newDb) async {
        final l = await (newDb.select(newDb.labResults)..orderBy([(r) => OrderingTerm(expression: r.id)])).get();
        expect(l.map((r) => (r.id, r.testName, r.value, r.unit, r.approved)),
            [(1, 'BUN', '15', 'mg/dL', 1), (2, 'Creatinine', '1.0', 'mg/dL', 1)]);
        expect(await newDb.select(newDb.fieldReviews).get(), isEmpty);
      },
    );
  });
  test('migration from v21 to v22: records stay not checked, reviews unchanged, no page checks', () async {
    const docs = [
      v21.DocumentsData(
        id: 1, documentType: 'labReport', title: 'Synthetic KFT', filePath: 'medical_records/2026/10/k.pdf', //
        fileKind: 'pdf', createdAt: 1790000000, extractedText: 'BUN 15 mg/dL',
      ),
    ];
    const reviews = [
      v21.FieldReviewsData(
        id: 1, documentId: 1, fieldKey: 'lab:bun#0.value', status: 'user_verified', originalValue: '15', //
        createdAt: 1790000000,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 21,
      newVersion: 22,
      createOld: v21.DatabaseAtV21.new,
      createNew: v22.DatabaseAtV22.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.fieldReviews, reviews);
      },
      validateItems: (newDb) async {
        final d = await newDb.select(newDb.documents).getSingle();
        expect((d.title, d.extractedText, d.verificationStatus, d.verifiedAt), ('Synthetic KFT', 'BUN 15 mg/dL', null, null));
        final r = await newDb.select(newDb.fieldReviews).getSingle();
        expect((r.fieldKey, r.status, r.originalValue, r.region), ('lab:bun#0.value', 'user_verified', '15', null));
        expect(await newDb.select(newDb.pageVerifications).get(), isEmpty);
      },
    );
  });
  test('migration from v22 to v23: two empty developer tables, records unchanged', () async {
    const docs = [
      v22.DocumentsData(
        id: 1, documentType: 'dischargeSummary', title: 'Synthetic DS', filePath: 'medical_records/2026/10/d.jpg', //
        fileKind: 'image', createdAt: 1790000000, extractedText: 'DEPT: CARDIOLOGY',
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 22,
      newVersion: 23,
      createOld: v22.DatabaseAtV22.new,
      createNew: v23.DatabaseAtV23.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch.insertAll(oldDb.documents, docs),
      validateItems: (newDb) async {
        final d = await newDb.select(newDb.documents).getSingle();
        expect((d.title, d.extractedText), ('Synthetic DS', 'DEPT: CARDIOLOGY'));
        expect(await newDb.select(newDb.debugRuns).get(), isEmpty);
        expect(await newDb.select(newDb.debugFieldProvenance).get(), isEmpty);
      },
    );
  });
  test('migration from v23 to v24: two empty reading tables, records unchanged', () async {
    const docs = [
      v23.DocumentsData(
        id: 1, documentType: 'prescription', title: 'Synthetic Rx', filePath: 'medical_records/2026/11/r.jpg', //
        fileKind: 'image', createdAt: 1790000000, patientName: 'Asha Kumar', verificationStatus: 'cloud_checked',
        extractionEngine: 'cloudAi', extractionSource: 'manual',
      ),
    ];
    const meds = [
      v23.MedicinesData(id: 1, documentId: 1, position: 0, name: 'Synthocillin', dosage: '500 mg'),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 23,
      newVersion: 24,
      createOld: v23.DatabaseAtV23.new,
      createNew: v24.DatabaseAtV24.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.medicines, meds);
      },
      validateItems: (newDb) async {
        final d = await newDb.select(newDb.documents).getSingle();
        expect((d.title, d.patientName, d.verificationStatus), ('Synthetic Rx', 'Asha Kumar', 'cloud_checked'));
        final m = await newDb.select(newDb.medicines).getSingle();
        expect((m.name, m.dosage), ('Synthocillin', '500 mg'));
        expect(await newDb.select(newDb.documentFindings).get(), isEmpty);
        expect(await newDb.select(newDb.documentReadingRuns).get(), isEmpty);
      },
    );
  });

  test('migration from v24 to v25: review and source columns added, every row unchanged', () async {
    const docs = [
      v24.DocumentsData(
        id: 1, documentType: 'prescription', title: 'Synthetic Rx', filePath: 'medical_records/2026/11/r.jpg', //
        fileKind: 'image', createdAt: 1790000000, patientName: 'Asha Kumar', verificationStatus: 'cloud_checked',
        extractionEngine: 'cloudAi', extractionSource: 'manual',
      ),
    ];
    const findings = [
      v24.DocumentFindingsData(
        id: 1, documentId: 1, kind: 'medicine', state: 'found', position: 0, name: 'Synthocillin', //
        frequency: '1-0-1', page: 1, evidenceText: 'Synthocillin 1-0-1', needsReview: 0, readAt: 1790000000,
      ),
    ];
    const plans = [
      v24.MedicationPlansData(
        id: 1, documentId: 1, medicineName: 'Synthomed', startDate: 1790000000, times: '08:00', //
        asNeeded: 0, active: 1, createdAt: 1790000000,
      ),
    ];
    const appts = [
      v24.AppointmentsData(
        id: 1, date: 1790000000, sourceDocumentId: 1, reminderEnabled: 0, createdAt: 1790000000, //
        updatedAt: 1790000000, reminderMorningOf: 0,
      ),
    ];
    const reminders = [
      v24.RemindersData(
        id: 1, kind: 'custom', title: 'Synthetic', dueAt: 1790000000, notify: 1, done: 0, createdAt: 1790000000, hasTime: 1,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 24,
      newVersion: 25,
      createOld: v24.DatabaseAtV24.new,
      createNew: v25.DatabaseAtV25.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.documentFindings, findings);
        batch.insertAll(oldDb.medicationPlans, plans);
        batch.insertAll(oldDb.appointments, appts);
        batch.insertAll(oldDb.reminders, reminders);
      },
      validateItems: (newDb) async {
        final f = await newDb.select(newDb.documentFindings).getSingle();
        expect((f.name, f.frequency, f.evidenceText), ('Synthocillin', '1-0-1', 'Synthocillin 1-0-1'));
        // Existing findings start as pending; the new fields are empty.
        expect((f.reviewStatus, f.reviewedAt, f.dose, f.followUpDate, f.followUpDateKind, f.hospital, f.handwritten),
            ('pending', null, null, null, null, null, 0));
        final p = await newDb.select(newDb.medicationPlans).getSingle();
        expect((p.medicineName, p.documentId, p.sourceFindingId, p.sourcePage), ('Synthomed', 1, null, null));
        final a = await newDb.select(newDb.appointments).getSingle();
        expect((a.sourceDocumentId, a.sourceFindingId, a.sourcePage), (1, null, null));
        final r = await newDb.select(newDb.reminders).getSingle();
        expect((r.title, r.sourceFindingId, r.sourcePage), ('Synthetic', null, null));
        final d = await newDb.select(newDb.documents).getSingle();
        expect((d.title, d.patientName), ('Synthetic Rx', 'Asha Kumar'));
      },
    );
  });

  test('migration from v25 to v26: name keys added, existing duplicates kept unchanged', () async {
    const people = [
      v25.PeopleData(id: 1, name: 'Asha Kumar', relation: 'Mother', createdAt: 1790000000),
      v25.PeopleData(id: 2, name: '  asha   kumar ', relation: 'Aunt', createdAt: 1790000001),
      v25.PeopleData(id: 3, name: 'Ravi Kumar', createdAt: 1790000002),
    ];
    const docs = [
      v25.DocumentsData(
        id: 1, documentType: 'prescription', title: 'Synthetic Rx', filePath: 'medical_records/2026/11/r.jpg', //
        fileKind: 'image', createdAt: 1790000000, personId: 2,
      ),
    ];
    const plans = [
      v25.MedicationPlansData(
        id: 1, personId: 2, medicineName: 'Synthomed', startDate: 1790000000, times: '08:00', //
        asNeeded: 0, active: 1, createdAt: 1790000000,
      ),
    ];
    await verifier.testWithDataIntegrity(
      oldVersion: 25,
      newVersion: 26,
      createOld: v25.DatabaseAtV25.new,
      createNew: v26.DatabaseAtV26.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.people, people);
        batch.insertAll(oldDb.documents, docs);
        batch.insertAll(oldDb.medicationPlans, plans);
      },
      validateItems: (newDb) async {
        final rows = await (newDb.select(newDb.people)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();
        // Names, ids and relations unchanged; nobody merged or deleted.
        expect([for (final r in rows) (r.id, r.name, r.relation)],
            [(1, 'Asha Kumar', 'Mother'), (2, '  asha   kumar ', 'Aunt'), (3, 'Ravi Kumar', null)]);
        // The oldest of the two duplicates holds the key; the other keeps NULL.
        expect([for (final r in rows) r.nameKey], ['asha kumar', null, 'ravi kumar']);
        // Their records stay with them.
        expect((await newDb.select(newDb.documents).getSingle()).personId, 2);
        expect((await newDb.select(newDb.medicationPlans).getSingle()).personId, 2);
        // The unique index exists.
        final idx = await newDb.customSelect("SELECT sql FROM sqlite_master WHERE name = 'people_name_key_idx'").getSingle();
        expect(idx.read<String>('sql'), contains('UNIQUE'));
      },
    );
  });
}
