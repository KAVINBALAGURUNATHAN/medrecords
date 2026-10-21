import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/identity.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/medicines/data/drift_medicines_repository.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/prescription_prefill.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';

/// Synthetic data only.
void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository documents;
  late DriftMedicinesRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_medicines');
    db = AppDatabase(NativeDatabase.memory());
    documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    repo = DriftMedicinesRepository(db);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<MedicalDocument> addPrescription({int? personId}) async {
    final f = File('${tmp.path}/rx.pdf')..writeAsBytesSync(Uint8List.fromList('%PDF-1.4 synthetic'.codeUnits));
    return documents.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.prescription,
        title: 'Prescription',
        doctor: 'Dr Test',
        documentDate: DateTime(2026, 9, 20),
        personId: personId, identity: chosenBy(personId),
        medicines: const [Medicine(name: 'Test tablet 500 mg', dosage: '1 tablet', frequency: '1-0-1', duration: 'x 5 days')],
      ),
    );
  }

  test('plan CRUD: add, pause, resume, edit, finish, delete', () async {
    final doc = await addPrescription();
    final prefill = prefillFromPrescription(doc, doc.medicines.single, today: DateTime(2026, 10, 5));
    expect(prefill.draft.times, const [DoseTime(8, 0), DoseTime(21, 0)]);
    expect(prefill.draft.startDate, DateTime(2026, 9, 20));
    expect(prefill.draft.endDate, DateTime(2026, 9, 24));

    final plan = await repo.addPlan(prefill.draft);
    expect(plan.medicineName, 'Test tablet 500 mg');
    expect(plan.documentId, doc.id);
    expect(plan.times.map((t) => t.format()), ['08:00', '21:00']);
    expect(plan.active, isTrue);

    await repo.setPlanActive(plan.id, false);
    expect((await repo.watchPlans().first).single.statusOn(DateTime(2026, 9, 21)), PlanStatus.paused);
    await repo.setPlanActive(plan.id, true);

    await repo.updatePlan(
      plan.id,
      MedicationPlanDraft(
        medicineName: ' Test tablet 500 mg ',
        documentId: doc.id,
        dosage: '  ',
        startDate: DateTime(2026, 10, 1),
        times: const [DoseTime(21, 30), DoseTime(7, 0)],
      ),
    );
    var saved = (await repo.watchPlans().first).single;
    expect(saved.medicineName, 'Test tablet 500 mg');
    expect(saved.dosage, isNull);
    expect(saved.endDate, isNull);
    expect(saved.times.map((t) => t.format()), ['07:00', '21:30']);
    expect(saved.active, isTrue, reason: 'editing keeps the state');

    await repo.finishPlan(plan.id, today: DateTime(2026, 10, 5, 15));
    saved = (await repo.watchPlans().first).single;
    expect(saved.active, isFalse);
    expect(saved.endDate, DateTime(2026, 10, 5));
    expect(saved.statusOn(DateTime(2026, 10, 5, 16)), PlanStatus.finished);

    await repo.deletePlan(plan.id);
    expect(await repo.watchPlans().first, isEmpty);
  });

  test('as-needed plans store no times', () async {
    final p = await repo.addPlan(MedicationPlanDraft(
      medicineName: 'Pain relief',
      startDate: DateTime(2026, 10, 1),
      asNeeded: true,
      times: const [DoseTime(8, 0)],
    ));
    expect(p.asNeeded, isTrue);
    expect(p.times, isEmpty);
  });

  test('deleting the prescription or person keeps the plan and reminder', () async {
    final person = await DriftPersonRepository(db).add(name: 'Test Person');
    final doc = await addPrescription(personId: person.id);
    await repo.addPlan(MedicationPlanDraft(
      medicineName: 'Test tablet', startDate: DateTime(2026, 10, 1), documentId: doc.id, personId: person.id));
    await repo.addReminder(ReminderDraft(
      kind: ReminderKind.followUp, title: 'Follow-up visit', dueAt: DateTime(2026, 11, 1, 9), documentId: doc.id, personId: person.id));

    await documents.delete(doc);
    await DriftPersonRepository(db).delete(person.id);
    final plan = (await repo.watchPlans().first).single;
    final reminder = (await repo.watchReminders().first).single;
    expect((plan.documentId, plan.personId), (null, null));
    expect((reminder.documentId, reminder.personId), (null, null));
  });

  test('reminder CRUD and order', () async {
    final later = await repo.addReminder(ReminderDraft(
      kind: ReminderKind.repeatTest, title: 'Repeat: HbA1c', dueAt: DateTime(2027, 1, 5, 9)));
    final sooner = await repo.addReminder(ReminderDraft(
      kind: ReminderKind.followUp, title: 'Follow-up visit', dueAt: DateTime(2026, 11, 1, 9), notify: false));
    var list = await repo.watchReminders().first;
    expect(list.map((r) => r.id), [sooner.id, later.id]);
    expect(list.first.kind, ReminderKind.followUp);
    expect(list.first.notify, isFalse);
    expect(list.last.kind, ReminderKind.repeatTest);

    await repo.setReminderDone(sooner.id, true);
    list = await repo.watchReminders().first;
    expect(list.first.done, isTrue);

    await repo.deleteReminder(sooner.id);
    expect((await repo.watchReminders().first).map((r) => r.id), [later.id]);
  });

  test('recently prescribed excludes medicines already in a plan and old prescriptions', () async {
    final doc = await addPrescription();
    final now = DateTime(2026, 10, 5);
    expect(recentlyPrescribed([doc], const [], now: now).single.medicine.name, 'Test tablet 500 mg');
    expect(recentlyPrescribed([doc], const [], now: DateTime(2027, 6, 1)), isEmpty, reason: 'older than 180 days');
    final plan = await repo.addPlan(prefillFromPrescription(doc, doc.medicines.single, today: now).draft);
    expect(recentlyPrescribed([doc], [plan], now: now), isEmpty);
  });
}
