import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/identity.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/database/database_encryption.dart';
import 'package:medrecords/core/security/encryption_keys.dart';
import 'package:medrecords/core/security/secure_startup.dart';
import 'package:medrecords/core/storage/encrypted_document_file_store.dart';
import 'package:medrecords/features/backup/data/backup_container.dart';
import 'package:medrecords/features/backup/data/backup_service.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/appointments/data/drift_appointment_repository.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/documents/domain/follow_up.dart';
import 'package:medrecords/features/emergency/data/drift_emergency_repository.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/document_pages.dart';
import 'package:medrecords/features/medicines/data/drift_dose_log_repository.dart';
import 'package:medrecords/features/medicines/data/drift_medicines_repository.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/records/data/drift_hospital_repository.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/records/data/drift_hospital_visit_repository.dart';
import 'package:medrecords/features/processing/data/drift_debug_run_store.dart';
import 'package:medrecords/features/processing/domain/debug/hybrid_debug.dart';

import '../../drift/default/generated/schema.dart';

/// Cheap Argon2id so tests stay fast; the app uses KdfParams.recommended.
const _testKdf = KdfParams(memoryKiB: 64, iterations: 1, parallelism: 1);
const _password = 'correct horse 42';

/// Synthetic data only.
Uint8List _fakeFile(String marker) => Uint8List.fromList('%PDF-1.4 synthetic $marker'.codeUnits);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late AppDatabase db;
  late EncryptedDocumentFileStore files;
  late DriftDocumentRepository repo;
  late DriftPersonRepository people;
  late BackupService service;
  late Directory outDir;
  late Directory workDir;

  String p(String name) => '${tmp.path}${Platform.pathSeparator}$name';

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_backup');
    final dbKey = sqlCipherKeyLiteral(Uint8List.fromList(List.generate(32, (i) => 255 - i)));
    db = AppDatabase(NativeDatabase(File(p('live.sqlite')), setup: (d) => applySqlCipherKey(d, dbKey)));
    files = EncryptedDocumentFileStore(Directory(p('documents')), Uint8List.fromList(List.generate(32, (i) => i)));
    repo = DriftDocumentRepository(db, files);
    people = DriftPersonRepository(db);
    outDir = Directory(p('out'));
    workDir = Directory(p('work'));
    service = BackupService(
      database: db,
      fileStore: files,
      workDir: workDir,
      kdf: _testKdf,
      now: () => DateTime(2026, 10, 5, 9, 30),
    );
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<MedicalDocument> addDoc(
    String title, {
    int? personId,
    List<LabResult> labs = const [],
    List<ReferenceSection> refs = const [],
    DateTime? followUpDate,
    String? followUpTime,
  }) async {
    final src = File(p('src_$title.pdf'));
    await src.writeAsBytes(_fakeFile(title));
    return repo.importDocument(
      sourcePath: src.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.labReport,
        title: title,
        documentDate: DateTime(2026, 9, 1),
        personId: personId, identity: chosenBy(personId),
        labResults: labs,
        referenceSections: refs,
        followUpDate: followUpDate,
        followUpTime: followUpTime,
      ),
    );
  }

  Future<List<String>> titles() async => (await repo.watchAll().first).map((d) => d.title).toList()..sort();

  test('round trip: backup, change records, restore brings everything back', () async {
    final asha = await people.add(name: 'Synthetic Asha', relation: 'Mother');
    await people.add(name: 'Synthetic Ravi');
    final a = await addDoc(
      'Alpha',
      personId: asha.id,
      labs: const [LabResult(testName: 'HbA1c', value: '6.1', unit: '%', page: 2)],
      followUpDate: DateTime(2026, 10, 12),
      followUpTime: '10:30',
    );
    await addDoc('Bravo');
    await addDoc('Charlie');

    final backup = await service.createBackup(_password, outputDir: outDir);
    expect(backup.uri.pathSegments.last, 'MedRecords-backup-2026-10-05.mrbak');
    final raw = await backup.readAsBytes();
    expect(ascii.decode(raw.sublist(0, 8)), BackupFormat.magic);
    final rawText = latin1.decode(raw);
    for (final secret in ['Alpha', 'Synthetic', 'HbA1c', 'SQLite format 3', '%PDF']) {
      expect(rawText.contains(secret), isFalse, reason: '$secret must not appear in the backup');
    }
    expect(workDir.listSync(), isEmpty, reason: 'temporary export deleted');

    // Change the phone's data after the backup.
    await repo.delete(a);
    await addDoc('Delta');
    expect(await titles(), ['Bravo', 'Charlie', 'Delta']);

    final prepared = await service.prepareRestore(backup, _password);
    expect(prepared.counts, const BackupCounts(documents: 3, people: 2, files: 3));
    expect(prepared.createdAt.isAtSameMomentAs(DateTime(2026, 10, 5, 9, 30)), isTrue);
    // Nothing changed before confirmation.
    expect(await titles(), ['Bravo', 'Charlie', 'Delta']);

    final result = await service.applyRestore(prepared);
    expect(result, const BackupCounts(documents: 3, people: 2, files: 3));
    expect(await titles(), ['Alpha', 'Bravo', 'Charlie']);
    final docs = await repo.watchAll().first;
    final alpha = docs.firstWhere((d) => d.title == 'Alpha');
    expect(alpha.personId, isNotNull);
    expect(alpha.labResults.single.testName, 'HbA1c');
    expect(alpha.labResults.single.page, 2, reason: 'v11 page survives backup and restore');
    expect(alpha.followUpDate, DateTime(2026, 10, 12));
    expect(alpha.followUpTime, '10:30', reason: 'v9 visit time is restored');
    for (final d in docs) {
      expect(await repo.readOriginal(d), _fakeFile(d.title));
    }
    // Delta's file is gone with its record; only referenced files remain.
    expect((await files.listRefs()).toSet(), docs.map((d) => d.fileRef).toSet());
    expect((await people.watchAll().first).map((p) => p.name).toSet(), {'Synthetic Asha', 'Synthetic Ravi'});
    expect(workDir.listSync(), isEmpty, reason: 'staging removed');
  });

  test('every page of a multi-page record is backed up and restored', () async {
    final paths = <NewPage>[];
    for (final n in [1, 2, 3]) {
      final f = File(p('page$n.jpg'));
      await f.writeAsBytes(_fakeFile('page $n'));
      paths.add(NewPage(sourcePath: f.path, contentHash: 'h$n'));
    }
    final doc = await repo.importPages(
      pages: paths,
      metadata: NewDocumentMetadata(type: DocumentType.labReport, title: 'Pages', contentHash: combinedPagesHash(['h1', 'h2', 'h3'])),
    );
    final backup = await service.createBackup(_password, outputDir: outDir);
    await repo.delete(doc);
    expect(await files.listRefs(), isEmpty);
    final prepared = await service.prepareRestore(backup, _password);
    expect(prepared.counts, const BackupCounts(documents: 1, people: 0, files: 3));
    await service.applyRestore(prepared);
    final restored = (await repo.watchAll().first).single;
    expect(restored.pageCount, 3);
    for (final (i, page) in restored.pages.indexed) {
      expect(await repo.readPage(page), _fakeFile('page ${i + 1}'));
    }
  });

  test('medicine plans and reminders round-trip through backup and restore', () async {
    final medicines = DriftMedicinesRepository(db);
    final asha = await people.add(name: 'Synthetic Asha');
    final doc = await addDoc('Alpha', personId: asha.id);
    await medicines.addPlan(MedicationPlanDraft(
      medicineName: 'Synthetic tablet 5 mg',
      dosage: '1 tablet',
      personId: asha.id,
      documentId: doc.id,
      startDate: DateTime(2026, 9, 1),
      endDate: DateTime(2026, 9, 30),
      times: const [DoseTime(8, 0), DoseTime(21, 0)],
    ));
    final reminder = await medicines.addReminder(ReminderDraft(
      kind: ReminderKind.repeatTest,
      title: 'Repeat: Alpha',
      dueAt: DateTime(2027, 1, 5, 9),
      personId: asha.id,
      documentId: doc.id,
    ));
    await medicines.setReminderDone(reminder.id, true);

    final backup = await service.createBackup(_password, outputDir: outDir);
    expect(latin1.decode(await backup.readAsBytes()).contains('Synthetic tablet'), isFalse);

    // Change after the backup.
    final plans = await medicines.watchPlans().first;
    await medicines.deletePlan(plans.single.id);
    await medicines.deleteReminder(reminder.id);
    await medicines.addReminder(ReminderDraft(kind: ReminderKind.custom, title: 'Later', dueAt: DateTime(2027, 2, 1, 9)));

    await service.applyRestore(await service.prepareRestore(backup, _password));
    final plan = (await medicines.watchPlans().first).single;
    expect(plan.medicineName, 'Synthetic tablet 5 mg');
    expect(plan.dosage, '1 tablet');
    expect(plan.personId, asha.id);
    expect(plan.documentId, doc.id);
    expect(plan.endDate, DateTime(2026, 9, 30));
    expect(plan.times.map((t) => t.format()), ['08:00', '21:00']);
    final restored = (await medicines.watchReminders().first).single;
    expect(restored.title, 'Repeat: Alpha');
    expect(restored.kind, ReminderKind.repeatTest);
    expect(restored.done, isTrue);
    expect(restored.dueAt, DateTime(2027, 1, 5, 9));
  });

  test('the dose log (v13) round-trips through backup and restore', () async {
    final medicines = DriftMedicinesRepository(db);
    final doses = DriftDoseLogRepository(db);
    final asha = await people.add(name: 'Synthetic Asha');
    final plan = await medicines.addPlan(MedicationPlanDraft(
      medicineName: 'Synthetic tablet 5 mg',
      personId: asha.id,
      startDate: DateTime(2026, 9, 1),
      times: const [DoseTime(8, 0), DoseTime(21, 0)],
    ));
    await doses.record(
      planId: plan.id,
      scheduledAt: DateTime(2026, 10, 1, 8),
      status: DoseStatus.taken,
      actedAt: DateTime(2026, 10, 1, 8, 5),
    );
    await doses.record(
      planId: plan.id,
      scheduledAt: DateTime(2026, 10, 1, 21),
      status: DoseStatus.skipped,
      actedAt: DateTime(2026, 10, 1, 21, 30),
    );

    final backup = await service.createBackup(_password, outputDir: outDir);

    // Change after the backup.
    await doses.undo(planId: plan.id, scheduledAt: DateTime(2026, 10, 1, 8));
    await doses.record(
      planId: plan.id,
      scheduledAt: DateTime(2026, 10, 2, 8),
      status: DoseStatus.taken,
      actedAt: DateTime(2026, 10, 2, 8),
    );

    await service.applyRestore(await service.prepareRestore(backup, _password));
    final restored = await doses.watchBetween(DateTime(2026, 9, 1), DateTime(2026, 11, 1)).first;
    expect(restored.map((e) => (e.scheduledAt, e.status, e.actedAt, e.personId)), [
      (DateTime(2026, 10, 1, 8), DoseStatus.taken, DateTime(2026, 10, 1, 8, 5), asha.id),
      (DateTime(2026, 10, 1, 21), DoseStatus.skipped, DateTime(2026, 10, 1, 21, 30), asha.id),
    ]);
    final restoredPlan = (await medicines.watchPlans().first).single;
    expect(restoredPlan.doseLogFrom, plan.doseLogFrom);
  });

  test('appointments and follow-up information round-trip through backup and restore', () async {
    final appointments = DriftAppointmentRepository(db);
    final asha = await people.add(name: 'Synthetic Asha');
    final src = File(p('src_rx.pdf'));
    await src.writeAsBytes(_fakeFile('rx'));
    final doc = await repo.importDocument(
      sourcePath: src.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Rx',
        documentDate: DateTime(2026, 9, 15),
        followUpInstructions: 'Review after 4 weeks',
        personId: asha.id, identity: chosenBy(asha.id),
      ),
    );
    await appointments.add(AppointmentDraft(
      date: DateTime(2026, 10, 13),
      time: '10:00',
      doctor: 'Dr Synthetic',
      personId: asha.id,
      sourceDocumentId: doc.id,
      sourceDocumentLabel: 'Prescription — 15 Sep 2026',
      reminderEnabled: true,
      reminderOffset: ReminderOffset.dayBefore,
      reminderTime: '18:30',
      dateOrigin: AppointmentDateOrigin.documentSuggested,
      reminderMorningOf: true,
    ));

    final backup = await service.createBackup(_password, outputDir: outDir);
    expect(latin1.decode(await backup.readAsBytes()).contains('Dr Synthetic'), isFalse);

    // Change after the backup.
    final saved = (await appointments.watchAll().first).single;
    await appointments.delete(saved.id);
    await appointments.add(AppointmentDraft(date: DateTime(2027, 1, 1)));

    await service.applyRestore(await service.prepareRestore(backup, _password));
    final a = (await appointments.watchAll().first).single;
    expect(a.date, DateTime(2026, 10, 13));
    expect(a.time, '10:00');
    expect(a.doctor, 'Dr Synthetic');
    expect(a.personId, asha.id);
    expect(a.sourceDocumentId, doc.id);
    expect(a.sourceDocumentLabel, 'Prescription — 15 Sep 2026');
    expect(a.reminderEnabled, isTrue);
    expect(a.reminderOffset, ReminderOffset.dayBefore);
    expect(a.reminderAlertAt, DateTime(2026, 10, 12, 18, 30));
    // v14: where the date came from, and the opt-in morning alert.
    expect(a.dateOrigin, AppointmentDateOrigin.documentSuggested);
    expect(a.reminderMorningOf, isTrue);
    expect(a.morningAlertAt, DateTime(2026, 10, 13, 8));
    final restoredDoc = (await repo.findById(doc.id))!;
    expect(restoredDoc.followUpKind, FollowUpKind.interval);
    expect(restoredDoc.followUpIntervalValue, 4);
    expect(restoredDoc.followUpIntervalUnit, FollowUpIntervalUnit.weeks);
    expect(restoredDoc.followUpDate, isNull);
  });

  test('emergency cards round-trip through backup and restore', () async {
    final emergency = DriftEmergencyRepository(db, clock: () => DateTime(2026, 10, 1, 8));
    final asha = await people.add(name: 'Synthetic Asha', relation: 'Mother');
    final ravi = await people.add(name: 'Synthetic Ravi');
    await emergency.save(asha.id, const EmergencyDetails(
      bloodGroup: BloodGroup.oNeg,
      allergies: 'Synthetic allergen',
      conditions: 'Synthetic condition',
      implantsDevices: 'Synthetic device',
      contact1: EmergencyContact(name: 'Contact One', phone: '+00 1111', relation: 'Son'),
      contact2: EmergencyContact(name: 'Contact Two', phone: '2222'),
      doctorName: 'Dr Synthetic',
      doctorPhone: '3333',
      notes: 'Synthetic notes',
    ));

    final backup = await service.createBackup(_password, outputDir: outDir);
    expect(latin1.decode(await backup.readAsBytes()).contains('Synthetic allergen'), isFalse);

    // Change after the backup.
    await emergency.save(asha.id, const EmergencyDetails(allergies: 'Changed'));
    await emergency.save(ravi.id, const EmergencyDetails(notes: 'Added later'));

    await service.applyRestore(await service.prepareRestore(backup, _password));
    final cards = await emergency.watchAll().first;
    expect(cards.keys, [asha.id]);
    final card = cards[asha.id]!;
    expect(card.bloodGroup, BloodGroup.oNeg);
    expect(card.allergies, 'Synthetic allergen');
    expect(card.conditions, 'Synthetic condition');
    expect(card.implantsDevices, 'Synthetic device');
    expect(card.contact1.title, 'Contact One (Son)');
    expect(card.contact1.phone, '+00 1111');
    expect(card.contact2.title, 'Contact Two');
    expect(card.contact2.phone, '2222');
    expect(card.doctorName, 'Dr Synthetic');
    expect(card.doctorPhone, '3333');
    expect(card.notes, 'Synthetic notes');
    expect(card.updatedAt, DateTime(2026, 10, 1, 8));
  });

  test('wrong password is reported and nothing changes', () async {
    await addDoc('Alpha');
    final backup = await service.createBackup(_password, outputDir: outDir);
    await addDoc('Bravo');

    await expectLater(service.prepareRestore(backup, 'wrong password'), throwsA(isA<WrongBackupPasswordException>()));
    expect(await titles(), ['Alpha', 'Bravo']);
    expect(workDir.listSync(), isEmpty);
  });

  test('tampered or truncated file is rejected as damaged', () async {
    await addDoc('Alpha');
    final backup = await service.createBackup(_password, outputDir: outDir);
    final bytes = await backup.readAsBytes();

    final tampered = File(p('tampered.mrbak'));
    await tampered.writeAsBytes(Uint8List.fromList(bytes)..[bytes.length - 40] ^= 0x01);
    await expectLater(service.prepareRestore(tampered, _password), throwsA(isA<DamagedBackupException>()));

    final truncated = File(p('truncated.mrbak'));
    await truncated.writeAsBytes(bytes.sublist(0, bytes.length - 100));
    await expectLater(service.prepareRestore(truncated, _password), throwsA(isA<DamagedBackupException>()));

    // A modified header (here: the KDF salt) no longer matches the password.
    final header = File(p('header.mrbak'));
    await header.writeAsBytes(Uint8List.fromList(bytes)..[30] ^= 0x01);
    await expectLater(service.prepareRestore(header, _password), throwsA(isA<WrongBackupPasswordException>()));

    final notBackup = File(p('random.mrbak'));
    await notBackup.writeAsString('hello, this is not a backup file at all, just some text to fill the header');
    await expectLater(service.prepareRestore(notBackup, _password), throwsA(isA<InvalidBackupFileException>()));

    expect(await titles(), ['Alpha']);
    expect(workDir.listSync(), isEmpty);
  });

  test('a backup from a newer schema is refused', () async {
    final file = File(p('newer.mrbak'));
    final writer = await BackupWriter.create(file, _password, kdf: _testKdf);
    await writer.addEntry(
      'manifest.json',
      BackupManifest(
        appVersion: '9.0.0',
        schemaVersion: db.schemaVersion + 1,
        createdAt: DateTime(2027),
        counts: const BackupCounts(documents: 0, people: 0, files: 0),
        databaseKey: Uint8List(32),
      ).toBytes(),
    );
    await writer.addEntry('database.sqlcipher', Uint8List(0));
    await writer.close();

    await expectLater(service.prepareRestore(file, _password), throwsA(isA<NewerBackupException>()));
    expect(workDir.listSync(), isEmpty);
  });

  test('a backup from an older schema (v5) is upgraded with the app migrations', () async {
    // Build a v5 database (before family members existed), SQLCipher-encrypted.
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(5);
    final raw = schema.rawDatabase;
    raw.execute(
      "INSERT INTO documents (document_type, title, file_path, file_kind, created_at) "
      "VALUES ('prescription', 'Old Synthetic', '${'b' * 32}.pdf', 'pdf', 1790859000)",
    );
    final exportKey = Uint8List.fromList(List.filled(32, 9));
    final exported = File(p('v5.db'));
    raw.execute('ATTACH DATABASE ? AS enc KEY ?', [exported.path, sqlCipherKeyLiteral(exportKey)]);
    raw.select("SELECT sqlcipher_export('enc')");
    raw.execute('PRAGMA enc.user_version = 5');
    raw.execute('DETACH DATABASE enc');

    final file = File(p('old.mrbak'));
    final writer = await BackupWriter.create(file, _password, kdf: _testKdf);
    await writer.addEntry(
      'manifest.json',
      BackupManifest(
        appVersion: '0.9.0',
        schemaVersion: 5,
        createdAt: DateTime(2026, 1, 1),
        counts: const BackupCounts(documents: 1, people: 0, files: 1),
        databaseKey: exportKey,
      ).toBytes(),
    );
    await writer.addEntry('database.sqlcipher', await exported.readAsBytes());
    await writer.addEntry('files/${'b' * 32}.pdf', _fakeFile('old'));
    await writer.close();

    await addDoc('Current');
    final prepared = await service.prepareRestore(file, _password);
    expect(prepared.counts, const BackupCounts(documents: 1, people: 0, files: 1));
    await service.applyRestore(prepared);

    final docs = await repo.watchAll().first;
    expect(docs.single.title, 'Old Synthetic');
    expect(docs.single.personId, isNull);
    expect(await repo.readOriginal(docs.single), _fakeFile('old'));
  });

  test('reference sections (v17) round-trip; a v16 backup restores with none', () async {
    const table = ReferenceSection(title: 'Comment:', body: 'G1 Normal or high >=90\nG2 Mildly decreased 60-89', page: 3, firstLine: 64);
    final a = await addDoc('Kidney', labs: const [LabResult(testName: 'eGFR', value: '88.10')], refs: const [table]);
    final backup = await service.createBackup(_password, outputDir: outDir);
    await repo.delete(a);
    await service.applyRestore(await service.prepareRestore(backup, _password));
    final restored = (await repo.watchAll().first).single;
    expect(restored.labResults.single.testName, 'eGFR');
    final ref = restored.referenceSections.single;
    expect((ref.title, ref.body, ref.page, ref.firstLine), (table.title, table.body, table.page, table.firstLine));

    // An older (v16) backup has no reference_sections table: restored and
    // upgraded with the app migrations; the current table is replaced.
    final verifier = SchemaVerifier(GeneratedHelper());
    final raw = (await verifier.schemaAt(16)).rawDatabase;
    raw.execute(
      "INSERT INTO documents (document_type, title, file_path, file_kind, created_at) "
      "VALUES ('lab_report', 'Old Synthetic', '${'c' * 32}.pdf', 'pdf', 1790859000)",
    );
    raw.execute("INSERT INTO lab_results (document_id, position, test_name, value) VALUES (1, 0, 'Creatinine', '0.9')");
    final exportKey = Uint8List.fromList(List.filled(32, 7));
    final exported = File(p('v16.db'));
    raw.execute('ATTACH DATABASE ? AS enc KEY ?', [exported.path, sqlCipherKeyLiteral(exportKey)]);
    raw.select("SELECT sqlcipher_export('enc')");
    raw.execute('PRAGMA enc.user_version = 16');
    raw.execute('DETACH DATABASE enc');
    final file = File(p('v16.mrbak'));
    final writer = await BackupWriter.create(file, _password, kdf: _testKdf);
    await writer.addEntry(
      'manifest.json',
      BackupManifest(
        appVersion: '1.0.0',
        schemaVersion: 16,
        createdAt: DateTime(2026, 9, 1),
        counts: const BackupCounts(documents: 1, people: 0, files: 1),
        databaseKey: exportKey,
      ).toBytes(),
    );
    await writer.addEntry('database.sqlcipher', await exported.readAsBytes());
    await writer.addEntry('files/${'c' * 32}.pdf', _fakeFile('old16'));
    await writer.close();
    await service.applyRestore(await service.prepareRestore(file, _password));
    final docs = await repo.watchAll().first;
    expect(docs.single.title, 'Old Synthetic');
    expect(docs.single.labResults.single.testName, 'Creatinine');
    expect(docs.single.referenceSections, isEmpty);
    expect(await db.select(db.referenceSections).get(), isEmpty);
  });

  test('the document date kind (v18) round-trips; a v17 backup restores with the kind unknown', () async {
    final src = File(p('src_visit.pdf'));
    await src.writeAsBytes(_fakeFile('visit'));
    final visit = await repo.importDocument(
      sourcePath: src.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Synthetic visit',
        documentDate: DateTime(2026, 9, 4),
        documentDateKind: DocumentDateKind.consultation,
      ),
    );
    final lab = await addDoc('Synthetic lab');
    final backup = await service.createBackup(_password, outputDir: outDir);
    await repo.delete(visit);
    await repo.delete(lab);
    await service.applyRestore(await service.prepareRestore(backup, _password));
    final restored = {for (final d in await repo.watchAll().first) d.title: d};
    expect(restored['Synthetic visit']!.documentDateKind, DocumentDateKind.consultation);
    expect(restored['Synthetic visit']!.documentDate, DateTime(2026, 9, 4));
    expect(restored['Synthetic lab']!.documentDateKind, isNull);

    // A v17 backup has no document_date_kind column: it restores, every
    // value kept, and the kind stays unknown (nothing is guessed).
    final verifier = SchemaVerifier(GeneratedHelper());
    final raw = (await verifier.schemaAt(17)).rawDatabase;
    raw.execute(
      "INSERT INTO documents (document_type, title, file_path, file_kind, created_at, document_date, report_date) "
      "VALUES ('lab_report', 'Old Synthetic', '${'d' * 32}.pdf', 'pdf', 1790859000, 1790793000, 1790879400)",
    );
    final exportKey = Uint8List.fromList(List.filled(32, 9));
    final exported = File(p('v17.db'));
    raw.execute('ATTACH DATABASE ? AS enc KEY ?', [exported.path, sqlCipherKeyLiteral(exportKey)]);
    raw.select("SELECT sqlcipher_export('enc')");
    raw.execute('PRAGMA enc.user_version = 17');
    raw.execute('DETACH DATABASE enc');
    final file = File(p('v17.mrbak'));
    final writer = await BackupWriter.create(file, _password, kdf: _testKdf);
    await writer.addEntry(
      'manifest.json',
      BackupManifest(
        appVersion: '1.0.0',
        schemaVersion: 17,
        createdAt: DateTime(2026, 9, 1),
        counts: const BackupCounts(documents: 1, people: 0, files: 1),
        databaseKey: exportKey,
      ).toBytes(),
    );
    await writer.addEntry('database.sqlcipher', await exported.readAsBytes());
    await writer.addEntry('files/${'d' * 32}.pdf', _fakeFile('old17'));
    await writer.close();
    await service.applyRestore(await service.prepareRestore(file, _password));
    final old = (await repo.watchAll().first).single;
    expect(old.title, 'Old Synthetic');
    expect(old.documentDate, DateTime.fromMillisecondsSinceEpoch(1790793000 * 1000));
    expect(old.reportDate, DateTime.fromMillisecondsSinceEpoch(1790879400 * 1000));
    expect(old.documentDateKind, isNull);
  });

  test('discharge details (v19) round-trip; a v18 backup restores with hospital identifiers removed', () async {
    final src = File(p('src_discharge.pdf'));
    await src.writeAsBytes(_fakeFile('discharge'));
    await repo.importDocument(
      sourcePath: src.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.dischargeSummary,
        title: 'Synthetic discharge',
        documentDate: DateTime(2026, 6, 24),
        medicines: const [Medicine(name: 'Tab Synthetic 75 mg', frequency: 'OD', route: 'PO')],
        discharge: DischargeSummaryDetails(
          admissionDate: DateTime(2026, 6, 20),
          dischargeDate: DateTime(2026, 6, 24),
          ward: 'CCU',
          briefHistory: 'Chest pain for 15 days',
          items: [
            const DischargeItem(kind: DischargeItemKind.diagnosis, text: 'LBBB', stage: DiagnosisStage.finalDiagnosis),
            DischargeItem(kind: DischargeItemKind.procedure, text: 'CAG', detail: 'Minimal CAD', date: DateTime(2026, 6, 21)),
          ],
        ),
      ),
    );
    final backup = await service.createBackup(_password, outputDir: outDir);
    for (final d in await repo.watchAll().first) {
      await repo.delete(d);
    }
    await service.applyRestore(await service.prepareRestore(backup, _password));
    final restored = (await repo.watchAll().first).single;
    final ds = restored.discharge!;
    expect((ds.admissionDate, ds.dischargeDate, ds.ward, ds.briefHistory),
        (DateTime(2026, 6, 20), DateTime(2026, 6, 24), 'CCU', 'Chest pain for 15 days'));
    expect(ds.items.map((i) => (i.kind, i.text, i.detail, i.date, i.stage)), [
      (DischargeItemKind.diagnosis, 'LBBB', null, null, DiagnosisStage.finalDiagnosis),
      (DischargeItemKind.procedure, 'CAG', 'Minimal CAD', DateTime(2026, 6, 21), null),
    ]);
    expect(restored.medicines.single.route, 'PO');

    // A v18 backup still holds hospital identifiers: restoring it runs the
    // v19 step, which deletes them and redacts them in the stored text.
    final verifier = SchemaVerifier(GeneratedHelper());
    final raw = (await verifier.schemaAt(18)).rawDatabase;
    raw.execute(
      "INSERT INTO documents (document_type, title, file_path, file_kind, created_at, patient_id_number, visit_id, "
      "extracted_text, diagnosis) VALUES ('labReport', 'Old Synthetic', '${'e' * 32}.pdf', 'pdf', 1790859000, "
      "'SYN-UHID-9', 'V-9', 'UHID: SYN-UHID-9 Hb 13.2 g/dL', 'Synthetic dx')",
    );
    final exportKey = Uint8List.fromList(List.filled(32, 11));
    final exported = File(p('v18.db'));
    raw.execute('ATTACH DATABASE ? AS enc KEY ?', [exported.path, sqlCipherKeyLiteral(exportKey)]);
    raw.select("SELECT sqlcipher_export('enc')");
    raw.execute('PRAGMA enc.user_version = 18');
    raw.execute('DETACH DATABASE enc');
    final file = File(p('v18.mrbak'));
    final writer = await BackupWriter.create(file, _password, kdf: _testKdf);
    await writer.addEntry(
      'manifest.json',
      BackupManifest(
        appVersion: '1.0.0',
        schemaVersion: 18,
        createdAt: DateTime(2026, 9, 1),
        counts: const BackupCounts(documents: 1, people: 0, files: 1),
        databaseKey: exportKey,
      ).toBytes(),
    );
    await writer.addEntry('database.sqlcipher', await exported.readAsBytes());
    await writer.addEntry('files/${'e' * 32}.pdf', _fakeFile('old18'));
    await writer.close();
    await service.applyRestore(await service.prepareRestore(file, _password));
    final old = (await repo.watchAll().first).single;
    expect((old.title, old.diagnosis, old.discharge), ('Old Synthetic', 'Synthetic dx', null));
    final row = await db.select(db.documents).getSingle();
    expect((row.patientIdNumber, row.visitId), (null, null));
    expect(row.extractedText, 'UHID: [removed] Hb 13.2 g/dL');
    expect(await repo.readOriginal(old), _fakeFile('old18'), reason: 'the original file is not modified');
  });

  test('the review trail and unresolved lab rows (v21) round-trip through backup and restore', () async {
    final src = File(p('src_review.pdf'));
    await src.writeAsBytes(_fakeFile('review'));
    await repo.importDocument(
      sourcePath: src.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Synthetic KFT',
        labResults: const [LabResult(testName: 'BUN', value: '15', unit: 'mg/dL')],
        unresolvedLabResults: const [LabResult(testName: 'Sodium', value: '138')],
        fieldReviews: [
          FieldReview(
            fieldKey: 'lab:bun#0.value',
            status: FieldReviewStatus.autoCorrected,
            originalValue: '1.0',
            finalValue: '15',
            method: 'local_verifier:swap',
            createdAt: DateTime(2026, 10, 1),
          ),
        ],
      ),
    );
    final backup = await service.createBackup(_password, outputDir: outDir);
    for (final d in await repo.watchAll().first) {
      await repo.delete(d);
    }
    await service.applyRestore(await service.prepareRestore(backup, _password));
    final restored = (await repo.findById((await repo.watchAll().first).single.id))!;
    expect(restored.labResults.map((l) => l.testName), ['BUN']);
    expect(restored.unresolvedLabResults.map((l) => l.testName), ['Sodium']);
    final r = restored.fieldReviews.single;
    expect((r.fieldKey, r.status, r.originalValue, r.finalValue), ('lab:bun#0.value', FieldReviewStatus.autoCorrected, '1.0', '15'));
  });

  test('developer extraction runs (v23) are never in a backup and never restored', () async {
    final doc = await addDoc('Synthetic debug');
    final runs = DriftDebugRunStore(db);
    await runs.saveRuns(doc.id, [
      DebugRun(runId: 'phone-syn1', createdAt: DateTime(2026, 10, 1), mode: DebugRunMode.phone, finalJson: '{}'),
    ]);
    expect(await runs.recentRuns(), hasLength(1));
    final backup = await service.createBackup(_password, outputDir: outDir);
    // The live runs stay until a restore replaces the records.
    expect(await runs.recentRuns(), hasLength(1));
    await service.applyRestore(await service.prepareRestore(backup, _password));
    expect(await titles(), ['Synthetic debug']);
    expect(await runs.recentRuns(), isEmpty, reason: 'the backup holds no runs and the old ones went with the replaced records');
    expect(await db.select(db.debugFieldProvenance).get(), isEmpty);
  });

  test('other details round-trip for any type; identifiers are never in the backup', () async {
    final src = File(p('src_other.pdf'));
    await src.writeAsBytes(_fakeFile('other'));
    await repo.importDocument(
      sourcePath: src.path,
      metadata: const NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Synthetic prescription',
        extractedText: 'HOSP NO: 0900123456\nHosp.No. SYN-77\nLab ID: LB-5501\nAllergies: NKDA',
        otherDetails: [
          OtherDetail(label: 'Blood Group', value: 'B+'),
          OtherDetail(label: 'Allergies', value: 'NKDA'),
          OtherDetail(label: 'UHID', value: 'SYN-UHID-1'),
        ],
      ),
    );
    final backup = await service.createBackup(_password, outputDir: outDir);
    for (final d in await repo.watchAll().first) {
      await repo.delete(d);
    }
    await service.applyRestore(await service.prepareRestore(backup, _password));
    final restored = (await repo.watchAll().first).single;
    expect(restored.otherDetails.map((o) => (o.label, o.value)), [('Blood Group', 'B+'), ('Allergies', 'NKDA')]);
    expect(restored.discharge, isNull, reason: 'other details alone are not discharge details');
    final row = await db.select(db.documents).getSingle();
    for (final id in ['0900123456', 'SYN-77', 'LB-5501']) {
      expect(row.extractedText, isNot(contains(id)));
    }
    final items = await db.select(db.dischargeItems).get();
    expect(items.map((i) => '${i.itemText} ${i.detail}').join(' '), isNot(contains('SYN-UHID-1')));
  });

  test('cancelling a prepared restore leaves the records and removes staging', () async {
    await addDoc('Alpha');
    final backup = await service.createBackup(_password, outputDir: outDir);
    await addDoc('Bravo');
    final prepared = await service.prepareRestore(backup, _password);
    await service.discardRestore(prepared);
    expect(await titles(), ['Alpha', 'Bravo']);
    expect(workDir.listSync(), isEmpty);
  });

  test('password shorter than 8 characters is refused', () async {
    await expectLater(service.createBackup('short', outputDir: outDir), throwsArgumentError);
  });

  test('large entries span several chunks', () async {
    final file = File(p('chunks.mrbak'));
    final big = Uint8List.fromList(List.generate(300000, (i) => i % 251));
    final writer = await BackupWriter.create(file, _password, kdf: _testKdf, chunkSize: 4096);
    await writer.addEntry('a', big);
    await writer.addEntry('b', Uint8List.fromList([1, 2, 3]));
    await writer.close();
    final reader = await BackupReader.open(file, _password);
    final entries = await reader.entries().toList();
    expect(entries.map((e) => e.name), ['a', 'b']);
    expect(entries.first.data, big);
    expect(entries.last.data, [1, 2, 3]);
  });

  test('hospitals, visits and record links round-trip through backup and restore', () async {
    final appointments = DriftAppointmentRepository(db);
    final hospitals = DriftHospitalRepository(db);
    final visits = DriftHospitalVisitRepository(db, repo, appointments);
    expect(
      db.allTables.map((t) => t.actualTableName).take(4),
      ['people', 'hospitals', 'hospital_visits', 'documents'],
      reason: 'restore inserts in this order: hospitals and visits before the records linking to them',
    );
    final tables = db.allTables.map((t) => t.actualTableName).toList();
    expect(tables.indexOf('hospital_visits'), lessThan(tables.indexOf('appointments')));

    final asha = await people.add(name: 'Synthetic Asha');
    final src = File(p('src_h.pdf'));
    await src.writeAsBytes(_fakeFile('h'));
    final doc = await repo.importDocument(
      sourcePath: src.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Lab',
        hospital: 'Apollo Hospitals Pvt Ltd',
        facilityLocation: 'Synthetic Road',
        documentDate: DateTime(2026, 9, 1),
        personId: asha.id, identity: chosenBy(asha.id),
      ),
    );
    final ap = await appointments.add(
        AppointmentDraft(date: DateTime(2026, 9, 1), personId: asha.id, hospital: 'APOLLO HOSPITAL'));
    final visit = await visits.create(
        personId: asha.id, hospitalId: doc.hospitalId, visitDate: DateTime(2026, 9, 1), notes: 'Synthetic check-up');
    await visits.linkDocument(visit.id, doc.id);
    await visits.linkAppointment(visit.id, ap.id);

    final backup = await service.createBackup(_password, outputDir: outDir);

    // Change after the backup.
    await visits.delete(visit.id);
    await hospitals.delete(doc.hospitalId!);
    await hospitals.findOrCreate('Synthetic Other Clinic');

    await service.applyRestore(await service.prepareRestore(backup, _password));
    final h = (await hospitals.watchAll().first).single;
    expect((h.id, h.name, h.location, h.matchKey), (doc.hospitalId, 'Apollo Hospitals Pvt Ltd', 'Synthetic Road', 'apollo hospital'));
    final v = (await visits.findById(visit.id))!;
    expect((v.personId, v.hospitalId, v.visitDate, v.notes), (asha.id, h.id, DateTime(2026, 9, 1), 'Synthetic check-up'));
    final d = (await repo.findById(doc.id))!;
    expect((d.hospitalId, d.hospitalVisitId, d.hospital), (h.id, v.id, 'Apollo Hospitals Pvt Ltd'));
    final a = (await appointments.findById(ap.id))!;
    expect((a.hospitalId, a.hospitalVisitId, a.hospital), (h.id, v.id, 'APOLLO HOSPITAL'));
  });

  group('monthly folders (backup format 2)', () {
    File stored(String ref) => File([p('documents'), ...ref.split('/')].join(Platform.pathSeparator));

    /// A record saved by an older version: flat file name.
    Future<String> addFlatDoc(String title, String hexChar) async {
      final ref = '${hexChar * 32}.pdf';
      await files.writeRef(ref, _fakeFile(title));
      await db.into(db.documents).insert(
          DocumentsCompanion.insert(documentType: 'lab_report', title: title, filePath: ref, fileKind: 'pdf'));
      return ref;
    }

    /// Copy of [backup] whose manifest says [format].
    Future<File> withFormat(File backup, Object? format) async {
      final entries = await (await BackupReader.open(backup, _password)).entries().toList();
      final out = File(p('format_$format.mrbak'));
      final writer = await BackupWriter.create(out, _password, kdf: _testKdf);
      for (final e in entries) {
        if (e.name == 'manifest.json') {
          final json = jsonDecode(utf8.decode(e.data)) as Map<String, Object?>;
          json['format'] = format;
          await writer.addEntry(e.name, utf8.encode(jsonEncode(json)));
        } else {
          await writer.addEntry(e.name, e.data);
        }
      }
      await writer.close();
      return out;
    }

    test('mixed flat and monthly files round-trip; entries keep the canonical path', () async {
      final flat = await addFlatDoc('Old flat', 'a');
      final monthly = await addDoc('New monthly');
      expect(monthly.fileRef, startsWith('medical_records/2026/10/'));

      final backup = await service.createBackup(_password, outputDir: outDir);
      final entries = await (await BackupReader.open(backup, _password)).entries().toList();
      final manifest = jsonDecode(utf8.decode(entries.first.data)) as Map;
      expect(manifest['format'], 2);
      expect(entries.map((e) => e.name), containsAll(['files/$flat', 'files/${monthly.fileRef}']));

      // Wipe both, plus a newer monthly record that the restore must remove.
      for (final d in await repo.watchAll().first) {
        await repo.delete(d);
      }
      final later = await addDoc('Later');
      expect(stored(later.fileRef).existsSync(), isTrue);

      final prepared = await service.prepareRestore(backup, _password);
      // Staging holds the month folders.
      final staged = workDir.listSync(recursive: true).whereType<File>().map((f) => f.path).toList();
      expect(staged.where((s) => s.contains('medical_records')), hasLength(1));
      await service.applyRestore(prepared);

      final docs = await repo.watchAll().first;
      expect(docs.map((d) => d.fileRef).toSet(), {flat, monthly.fileRef});
      for (final d in docs) {
        expect(await repo.readOriginal(d), _fakeFile(d.title));
      }
      expect(stored(later.fileRef).existsSync(), isFalse, reason: 'nested unreferenced file cleaned up');
      expect((await files.listRefs()).toSet(), {flat, monthly.fileRef});
      expect(workDir.listSync(), isEmpty);
    });

    test('a format 1 backup (flat names) still restores', () async {
      final flat = await addFlatDoc('Old flat', 'b');
      final v1 = await withFormat(await service.createBackup(_password, outputDir: outDir), 1);
      await repo.delete((await repo.watchAll().first).single);
      await service.applyRestore(await service.prepareRestore(v1, _password));
      final doc = (await repo.watchAll().first).single;
      expect(doc.fileRef, flat);
      expect(await repo.readOriginal(doc), _fakeFile('Old flat'));
    });

    test('format 2 is accepted; a later format is refused as newer, a broken one as invalid', () async {
      await addDoc('Alpha');
      final backup = await service.createBackup(_password, outputDir: outDir);
      final v2 = await withFormat(backup, 2);
      await service.discardRestore(await service.prepareRestore(v2, _password));
      await expectLater(
          service.prepareRestore(await withFormat(backup, 3), _password), throwsA(isA<NewerBackupException>()));
      await expectLater(service.prepareRestore(await withFormat(backup, 0), _password),
          throwsA(isA<InvalidBackupFileException>()));
      await expectLater(service.prepareRestore(await withFormat(backup, 'two'), _password),
          throwsA(isA<InvalidBackupFileException>()));
      expect(workDir.listSync(), isEmpty);
      expect(await titles(), ['Alpha'], reason: 'nothing changed');
    });

    test('file entries outside the reference rules are refused', () async {
      await addDoc('Alpha');
      final backup = await service.createBackup(_password, outputDir: outDir);
      for (final bad in [
        'files/medical_records/2026/13/${'c' * 32}.pdf',
        'files/medical_records/../${'c' * 32}.pdf',
        'files/medical_records\\2026\\10\\${'c' * 32}.pdf',
      ]) {
        final entries = await (await BackupReader.open(backup, _password)).entries().toList();
        final out = File(p('bad.mrbak'));
        final writer = await BackupWriter.create(out, _password, kdf: _testKdf);
        for (final e in entries) {
          await writer.addEntry(e.name.startsWith('files/') ? bad : e.name, e.data);
        }
        await writer.close();
        await expectLater(service.prepareRestore(out, _password), throwsA(isA<InvalidBackupFileException>()),
            reason: bad);
      }
      expect(workDir.listSync(), isEmpty);
    });

    test('a crash during restore leaves only unreferenced files, which the sweep quarantines', () async {
      final gone = await addDoc('Gone');
      final backup = await service.createBackup(_password, outputDir: outDir);
      await repo.delete(gone);
      final current = await addDoc('Current');
      await service.prepareRestore(backup, _password);

      // Simulated crash after the staged files were moved in, before the
      // rows were replaced: move them the way applyRestore does.
      final stagingRoot = workDir.listSync().whereType<Directory>().single;
      final staged = files.withRoot(Directory('${stagingRoot.path}${Platform.pathSeparator}files'));
      for (final ref in await staged.listRefs()) {
        await staged.moveTo(files, ref);
      }
      expect(stored(gone.fileRef).existsSync(), isTrue);

      final now = DateTime(2026, 10, 9);
      stored(gone.fileRef).setLastModifiedSync(now.subtract(const Duration(days: 2)));
      stored(current.fileRef).setLastModifiedSync(now.subtract(const Duration(days: 2)));
      final report = await recoverDocumentStorage(database: db, files: files, now: () => now);
      await service.cleanUpLeftovers();

      expect(report.quarantined, 1);
      expect(stored(gone.fileRef).existsSync(), isFalse);
      expect(await repo.readOriginal(current), _fakeFile('Current'), reason: 'live record untouched');
      expect(await titles(), ['Current']);
      expect(workDir.listSync(), isEmpty);
    });
  });

  test('event dates and timeline order survive backup and restore', () async {
    Future<void> save(String title, DocumentType type, DateTime? date, {DischargeSummaryDetails? discharge}) async {
      final src = File(p('src_$title.pdf'));
      await src.writeAsBytes(_fakeFile(title));
      await repo.importDocument(
        sourcePath: src.path,
        metadata: NewDocumentMetadata(
            type: type, title: title, documentDate: date, identity: chosenBy(null), discharge: discharge),
      );
    }

    await save('Discharge', DocumentType.dischargeSummary, DateTime(2024, 6, 18),
        discharge: DischargeSummaryDetails(admissionDate: DateTime(2024, 6, 18), dischargeDate: DateTime(2024, 6, 20)));
    await save('Lab', DocumentType.labReport, DateTime(2025, 11, 27));
    await save('June 1st', DocumentType.labReport, DateTime(2024, 6, 1));
    await save('Undated', DocumentType.labReport, null);
    List<Object> layout(List<MedicalDocument> docs) => [
          for (final e in timelineEntries(docs)) e is MedicalDocument ? e.title : e,
        ];
    final before = layout(await repo.watchSummaries().first);
    expect(before, [
      DateTime(2025, 11), 'Lab', DateTime(2024, 6), 'Discharge', 'June 1st', const UndatedSection(), 'Undated',
    ]);

    final backup = await service.createBackup(_password, outputDir: outDir);
    for (final d in await repo.watchAll().first) {
      await repo.delete(d);
    }
    await service.applyRestore(await service.prepareRestore(backup, _password));
    expect(layout(await repo.watchSummaries().first), before);
  });
}
