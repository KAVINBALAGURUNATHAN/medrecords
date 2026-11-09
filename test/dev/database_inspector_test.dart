import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/dev/database_viewer/database_inspector.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

/// Synthetic test bytes only. Never put real medical documents in tests.
final _fakePdf = Uint8List.fromList('%PDF-1.4 fake test document'.codeUnits);

void main() {
  late Directory tmp;
  late Directory storeDir;
  late AppDatabase db;
  late DriftDocumentRepository repo;
  late DatabaseInspector inspector;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_inspector');
    storeDir = Directory('${tmp.path}/store');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(storeDir));
    inspector = DatabaseInspector(db, repo);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<MedicalDocument> addDoc(String title) async {
    final f = File('${tmp.path}/$title.pdf')..writeAsBytesSync(_fakePdf);
    return repo.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.labReport,
        title: title,
        documentDate: DateTime(2026, 10, 1),
        hospital: 'Test Hospital',
      ),
    );
  }

  test('lists only real tables with real columns and row counts', () async {
    await addDoc('A');
    await addDoc('B');

    final tables = await inspector.tables();
    expect(tables.map((t) => t.name), [
      'appointments', 'bill_items', 'debug_field_provenance', 'debug_runs', 'discharge_details', 'discharge_items', 'document_findings', 'document_pages', 'document_reading_runs', 'documents', 'dose_log', 'emergency_info', 'field_reviews', 'hospital_visits', 'hospitals', //
      'imaging_reports', 'lab_results', 'medical_bills', 'medication_plans', 'medicines', 'page_verifications', 'people', //
      'reference_sections', 'reminders',
    ]);

    final docs = tables.firstWhere((t) => t.name == 'documents');
    expect(docs.rowCount, 2);
    expect(docs.columns.map((c) => c.name), [
      'id', 'document_type', 'title', 'document_date', 'doctor', //
      'hospital', 'file_path', 'file_kind', 'created_at', 'patient_name',
      'department', 'diagnosis', 'notes', 'follow_up_date', 'follow_up_instructions',
      'tests_ordered', 'extracted_text', 'extraction_source', 'content_hash', 'extraction_engine',
      'patient_age', 'patient_sex', 'facility_location', 'report_date', 'patient_id_number', 'visit_id',
      'doctor_role', 'doctor_source_label', 'person_id', 'follow_up_time',
      'follow_up_kind', 'follow_up_interval_value', 'follow_up_interval_unit',
      'hospital_id', 'hospital_visit_id', // v15
      'document_date_kind', // v18
      'verification_status', 'verified_at', // v22
    ]);
    expect(docs.columns.firstWhere((c) => c.name == 'id').primaryKey, isTrue);
    expect(
      docs.columns.where((c) => c.isDateTime).map((c) => c.name),
      ['document_date', 'created_at', 'follow_up_date', 'report_date', 'verified_at'],
    );
  });

  test('rows hold the raw stored values, newest first', () async {
    await addDoc('Older');
    await addDoc('Newer');
    final table = (await inspector.tables()).firstWhere((t) => t.name == 'documents');

    final rows = await inspector.rows(table);
    expect(rows.map((r) => r.values['title']), ['Newer', 'Older']);
    final row = rows.first;
    expect(row.values['doctor'], isNull);
    expect(row.values['hospital'], 'Test Hospital');
    expect(row.values['document_type'], 'labReport');
    // Drift stores DateTime as Unix seconds in this project.
    expect(row.values['document_date'],
        DateTime(2026, 10, 1).millisecondsSinceEpoch ~/ 1000);
  });

  test('documentFor resolves the row to the domain document', () async {
    final doc = await addDoc('A');
    final table = (await inspector.tables()).firstWhere((t) => t.name == 'documents');
    final row = (await inspector.rows(table)).single;

    final resolved = await inspector.documentFor(table, row);
    expect(resolved?.id, doc.id);
    expect(resolved?.fileRef, doc.fileRef);
  });

  test('deleting a documents row also removes its stored file', () async {
    await addDoc('A');
    await addDoc('B');
    expect(storeDir.listSync(recursive: true).whereType<File>(), hasLength(2));
    final table = (await inspector.tables()).firstWhere((t) => t.name == 'documents');
    final row = (await inspector.rows(table)).first;

    await inspector.deleteRow(table, row);

    expect((await inspector.tables()).firstWhere((t) => t.name == 'documents').rowCount, 1);
    expect(storeDir.listSync(recursive: true).whereType<File>(), hasLength(1));
  });

  test('emergency_info is listed with its real columns', () async {
    final table = (await inspector.tables()).firstWhere((t) => t.name == 'emergency_info');
    expect(table.rowCount, 0);
    expect(table.columns.map((c) => c.name), [
      'person_id', 'blood_group', 'allergies', 'conditions', 'implants_devices', //
      'emergency_contact_1_name', 'emergency_contact_1_phone', 'emergency_contact_1_relation',
      'emergency_contact_2_name', 'emergency_contact_2_phone', 'emergency_contact_2_relation',
      'doctor_name', 'doctor_phone', 'notes', 'updated_at',
    ]);
    expect(table.columns.firstWhere((c) => c.name == 'person_id').primaryKey, isTrue);
    expect(table.columns.where((c) => c.isDateTime).map((c) => c.name), ['updated_at']);
  });

  test('lab_results and medicines list the v11 page column', () async {
    final tables = await inspector.tables();
    expect(tables.firstWhere((t) => t.name == 'lab_results').columns.map((c) => c.name), [
      'id', 'document_id', 'position', 'test_name', 'value', 'unit', 'reference_range', 'flag', 'method', 'page', 'approved',
    ]);
    expect(tables.firstWhere((t) => t.name == 'medicines').columns.map((c) => c.name), [
      'id', 'document_id', 'position', 'name', 'dosage', 'frequency', 'duration', 'instructions', 'page', 'route',
    ]);
  });

  // v10 indexes exist on a fresh database too, and are never listed as tables.
  test('a new database has the v10 indexes, which are not listed as tables', () async {
    final indexes = (await db
            .customSelect("SELECT name, tbl_name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%'")
            .get())
        .map((r) => '${r.read<String>('tbl_name')}.${r.read<String>('name')}')
        .toSet();
    expect(indexes, {
      'documents.documents_timeline_idx',
      'documents.documents_content_hash_idx',
      'document_pages.document_pages_document_id_idx',
      'documents.documents_person_id_idx',
      'lab_results.lab_results_document_id_idx',
      'medicines.medicines_document_id_idx',
      'bill_items.bill_items_document_id_idx',
      'medication_plans.medication_plans_person_id_idx',
      'medication_plans.medication_plans_document_id_idx',
      'reminders.reminders_person_id_idx',
      'reminders.reminders_document_id_idx',
      'appointments.appointments_date_idx',
      'appointments.appointments_person_id_idx',
      'appointments.appointments_source_document_id_idx',
      'dose_log.dose_log_scheduled_at_idx',
      'dose_log.dose_log_person_id_idx',
      // v15
      'hospital_visits.hospital_visits_person_id_idx',
      'hospital_visits.hospital_visits_hospital_id_idx',
      'hospital_visits.hospital_visits_person_date_idx',
      'documents.documents_hospital_id_idx',
      'documents.documents_hospital_visit_id_idx',
      'appointments.appointments_hospital_id_idx',
      'appointments.appointments_hospital_visit_id_idx',
      // v17
      'reference_sections.reference_sections_document_id_idx',
      // v19
      'discharge_items.discharge_items_document_id_idx',
      // v21
      'field_reviews.field_reviews_document_id_idx',
      'page_verifications.page_verifications_document_id_idx',
      'page_verifications.page_verifications_cache_idx',
      // v23 (developer only)
      'debug_runs.debug_runs_document_id_idx',
      'debug_runs.debug_runs_created_at_idx',
      'debug_field_provenance.debug_field_provenance_run_idx',
      'debug_field_provenance.debug_field_provenance_document_id_idx',
      // v24
      'document_findings.document_findings_document_id_idx',
      // v26: one person per normalized name
      'people.people_name_key_idx',
    });
    final appointments = (await inspector.tables()).firstWhere((t) => t.name == 'appointments');
    expect(appointments.rowCount, 0);
    expect(appointments.columns.map((c) => c.name), [
      'id', 'person_id', 'date', 'time', 'doctor', 'hospital', 'notes', 'source_document_id', //
      'source_document_label', 'reminder_enabled', 'reminder_offset', 'reminder_time', 'reminder_at',
      'created_at', 'updated_at', 'date_origin', 'reminder_morning_of', // v14
      'hospital_id', 'hospital_visit_id', // v15
      'source_finding_id', 'source_page', // v25
    ]);
    // v15 hospitals and hospital visits.
    final hospitals = (await inspector.tables()).firstWhere((t) => t.name == 'hospitals');
    expect(hospitals.columns.map((c) => c.name), ['id', 'name', 'location', 'match_key', 'created_at', 'updated_at']);
    expect(hospitals.columns.where((c) => c.isDateTime).map((c) => c.name), ['created_at', 'updated_at']);
    final hospitalVisits = (await inspector.tables()).firstWhere((t) => t.name == 'hospital_visits');
    expect(hospitalVisits.columns.map((c) => c.name), [
      'id', 'person_id', 'hospital_id', 'visit_date', 'notes', 'created_at', 'updated_at',
    ]);
    expect(hospitalVisits.columns.where((c) => c.isDateTime).map((c) => c.name), ['visit_date', 'created_at', 'updated_at']);
    // v13 dose log.
    final doseLog = (await inspector.tables()).firstWhere((t) => t.name == 'dose_log');
    expect(doseLog.rowCount, 0);
    expect(doseLog.columns.map((c) => c.name), [
      'id', 'plan_id', 'person_id', 'scheduled_at', 'status', 'acted_at', 'created_at',
    ]);
    expect(doseLog.columns.where((c) => c.isDateTime).map((c) => c.name), ['scheduled_at', 'acted_at', 'created_at']);
    final plans = (await inspector.tables()).firstWhere((t) => t.name == 'medication_plans');
    expect(plans.columns.map((c) => c.name).skip(plans.columns.length - 3), ['dose_log_from', 'source_finding_id', 'source_page']);
    final tableNames = (await inspector.tables()).map((t) => t.name);
    expect(tableNames.where((n) => n.endsWith('_idx')), isEmpty);
  });
}
