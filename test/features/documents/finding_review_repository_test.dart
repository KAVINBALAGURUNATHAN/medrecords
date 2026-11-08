import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/appointments/data/drift_appointment_repository.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/medicines/data/drift_medicines_repository.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/medicine_check.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';

/// Synthetic data only.
final _fakePdf = Uint8List.fromList('%PDF-1.4 synthetic review test'.codeUnits);

DocumentFinding _med(String name, {bool handwritten = false, MedicineContext context = MedicineContext.newlyPrescribed}) =>
    DocumentFinding(
      kind: FindingKind.medicine,
      state: handwritten ? FindingState.unclear : FindingState.found,
      handwritten: handwritten,
      needsReview: handwritten,
      name: name,
      strength: '500 mg',
      dose: '1 tablet',
      frequency: '1-0-1',
      context: context,
      page: 2,
      evidenceText: '$name 500 mg 1 tab 1-0-1',
    );

const _followUp = DocumentFinding(
  kind: FindingKind.followUp,
  state: FindingState.found,
  followUpRequired: FindingState.found,
  followUpDateKind: FollowUpDateKind.relative,
  timing: 'after 7 days',
  hospital: 'Synth Clinic',
  page: 3,
  evidenceText: 'Review after 7 days at Synth Clinic',
);

const _notMentioned =
    DocumentFinding(kind: FindingKind.followUp, state: FindingState.notMentioned, followUpRequired: FindingState.notMentioned);

const _diet = DocumentFinding(kind: FindingKind.diet, state: FindingState.found, text: 'Low salt', page: 3, evidenceText: 'Low salt');

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('finding_review_test');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<int> upload(String name) async {
    final f = File('${tmp.path}/$name.pdf')..writeAsBytesSync([..._fakePdf, ...name.codeUnits]);
    final d = await repo.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.other,
        title: DocumentType.other.label,
        extractionSource: ExtractionSource.manual,
        verificationStatus: DocumentVerificationStatus.pending,
      ),
    );
    await repo.saveTypeAndDate(d.id, type: DocumentType.prescription);
    return d.id;
  }

  Future<int> assign(int docId) async {
    final personId = await db.into(db.people).insert(PeopleCompanion.insert(name: 'Asha Kumar'));
    await repo.assignPerson(docId, personId, identity: IdentityResolution(IdentityDecision.userChoseOtherPerson, personId: personId));
    return personId;
  }

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS c FROM $table').getSingle()).read<int>('c');

  test('v25 fields are stored: dose, follow-up date kind, hospital, handwritten; all start pending', () async {
    final id = await upload('a');
    await repo.saveFindings(id, [_med('Synthocillin', handwritten: true), _followUp], pages: 3);
    final back = await repo.findingsOf(id);
    expect((back[0].dose, back[0].handwritten, back[0].unverified, back[0].reviewStatus),
        ('1 tablet', true, true, FindingReviewStatus.pending));
    expect((back[1].followUpDateKind, back[1].timing, back[1].hospital, back[1].followUpDate),
        (FollowUpDateKind.relative, 'after 7 days', 'Synth Clinic', null));
    expect(back.every((f) => f.id != null && f.documentId == id), isTrue);
  });

  test('confirming a medicine enforces the same rule as the check screen', () async {
    final id = await upload('rule');
    await repo.saveFindings(id, [_med('Synthocillin', handwritten: true)], pages: 1);
    final f = (await repo.findingsOf(id)).single;
    const ok = MedicineCheck(name: 'Synthocillin', dose: '1 tablet', frequency: '1-0-1', startDate: null, verified: true);
    MedicineCheck withStart(MedicineCheck c, {bool verified = true, String dose = '1 tablet', String frequency = '1-0-1'}) =>
        MedicineCheck(name: c.name, dose: dose, frequency: frequency, startDate: DateTime(2026, 11, 9), verified: verified);
    Future<List<MedicineCheckProblem>> problems(MedicineCheck c, {bool current = true}) async {
      try {
        await repo.confirmMedicineFinding(f.id!, c, confirmedCurrent: current);
        return const [];
      } on MedicineCheckException catch (e) {
        return e.problems;
      }
    }

    // Unassigned record: refused.
    expect(await problems(withStart(ok)), contains(MedicineCheckProblem.notAssigned));
    await assign(id);
    // Not ticked (handwritten stays unverified), no dose, no frequency, no start date: refused.
    expect(await problems(withStart(ok, verified: false)), [MedicineCheckProblem.notVerified]);
    expect(await problems(withStart(ok, dose: ' ')), [MedicineCheckProblem.missingDose]);
    expect(await problems(withStart(ok, frequency: '')), [MedicineCheckProblem.missingFrequency]);
    expect(await problems(ok), [MedicineCheckProblem.missingStartDate]);
    // Undated prescription: "still current" must be confirmed.
    expect(await problems(withStart(ok), current: false), [MedicineCheckProblem.notConfirmedCurrent]);
    expect((await repo.findingsOf(id)).single.reviewStatus, FindingReviewStatus.pending);
    // Strength and duration blank, everything else given: confirmed.
    expect(await problems(withStart(ok)), isEmpty);
    expect((await repo.findingsOf(id)).single.reviewStatus, FindingReviewStatus.confirmed);
  });

  test('a past or stopped medicine can never be confirmed', () async {
    final id = await upload('past');
    await assign(id);
    await repo.saveFindings(id, [_med('Oldamine', context: MedicineContext.historical)], pages: 1);
    final f = (await repo.findingsOf(id)).single;
    expect(
      () => repo.confirmMedicineFinding(
        f.id!,
        MedicineCheck(name: 'Oldamine', dose: '1', frequency: '1-0-1', startDate: DateTime(2026, 11, 9), verified: true),
        confirmedCurrent: true,
      ),
      throwsA(isA<MedicineCheckException>()),
    );
  });

  test('only pending medicines and written follow-ups are offered for review', () async {
    final id = await upload('b');
    await repo.saveFindings(id, [_med('Synthocillin'), _followUp, _diet], pages: 3);
    final other = await upload('c');
    await repo.saveFindings(other, [_notMentioned], pages: 1);
    final pending = await repo.watchPendingReview().first;
    expect(pending.map((p) => p.finding.kind), [FindingKind.medicine, FindingKind.followUp]);
    expect(pending.every((p) => p.document.id == id), isTrue);
  });

  test('a re-read keeps confirmed and dismissed findings and replaces only pending ones', () async {
    final id = await upload('d');
    await assign(id);
    await repo.saveFindings(id, [_med('Synthocillin'), _med('Oldamine'), _med('Newtab'), _followUp], pages: 3);
    final first = await repo.findingsOf(id);
    final confirmed = first.firstWhere((f) => f.name == 'Synthocillin');
    final dismissed = first.firstWhere((f) => f.name == 'Oldamine');
    await repo.setFindingReviewStatus(confirmed.id!, FindingReviewStatus.confirmed);
    await repo.setFindingReviewStatus(dismissed.id!, FindingReviewStatus.dismissed);

    // The same document read again (same items, plus one new).
    await repo.saveFindings(id, [_med('Synthocillin'), _med('Oldamine'), _med('Newtab'), _med('Laterine'), _followUp], pages: 3);
    final again = await repo.findingsOf(id);
    // No duplicates of the reviewed ones; their decisions and ids are kept.
    expect(again.where((f) => f.name == 'Synthocillin'), hasLength(1));
    expect(again.where((f) => f.name == 'Oldamine'), hasLength(1));
    expect(again.firstWhere((f) => f.name == 'Synthocillin').id, confirmed.id);
    expect(again.firstWhere((f) => f.name == 'Synthocillin').reviewStatus, FindingReviewStatus.confirmed);
    expect(again.firstWhere((f) => f.name == 'Oldamine').reviewStatus, FindingReviewStatus.dismissed);
    expect(again.where((f) => f.name == 'Newtab'), hasLength(1));
    expect(again.where((f) => f.name == 'Laterine').single.reviewStatus, FindingReviewStatus.pending);
    final pending = await repo.watchPendingReview().first;
    expect(pending.map((p) => p.finding.name).whereType<String>().toSet(), {'Newtab', 'Laterine'});
  });

  test('confirming needs the record\'s person; dismissing does not; nothing is created by either', () async {
    final id = await upload('e');
    await repo.saveFindings(id, [_med('Synthocillin'), _followUp], pages: 3);
    final f = (await repo.findingsOf(id)).first;
    expect(() => repo.setFindingReviewStatus(f.id!, FindingReviewStatus.confirmed), throwsStateError);
    expect((await repo.findingsOf(id)).first.reviewStatus, FindingReviewStatus.pending);

    await repo.setFindingReviewStatus((await repo.findingsOf(id))[1].id!, FindingReviewStatus.dismissed);
    await assign(id);
    await repo.setFindingReviewStatus(f.id!, FindingReviewStatus.confirmed);
    expect((await repo.findingsOf(id)).first.reviewStatus, FindingReviewStatus.confirmed);
    for (final t in ['medicines', 'medication_plans', 'reminders', 'appointments', 'dose_log']) {
      expect(await count(t), 0, reason: t);
    }
  });

  test('a plan and an appointment set up from a finding carry the record, finding and page; edits keep the link', () async {
    final id = await upload('f');
    final personId = await assign(id);
    await repo.saveFindings(id, [_med('Synthocillin'), _followUp], pages: 3);
    final findings = await repo.findingsOf(id);

    final medicines = DriftMedicinesRepository(db);
    final plan = await medicines.addPlan(
      MedicationPlanDraft(medicineName: 'Synthocillin', startDate: DateTime(2026, 11, 8), times: const [DoseTime(8, 0)])
          .withSource(personId: personId, documentId: id, findingId: findings[0].id!, page: 2),
    );
    expect((plan.documentId, plan.sourceFindingId, plan.sourcePage, plan.personId), (id, findings[0].id, 2, personId));
    // Editing the plan (the sheet returns a draft without the source) keeps the link.
    await medicines.updatePlan(plan.id, MedicationPlanDraft(medicineName: 'Synthocillin', startDate: DateTime(2026, 11, 9), documentId: id));
    final edited = (await medicines.watchPlans().first).single;
    expect((edited.sourceFindingId, edited.sourcePage), (findings[0].id, 2));

    final appointments = DriftAppointmentRepository(db);
    final appt = await appointments.add(AppointmentDraft(
      date: DateTime(2026, 11, 15),
      personId: personId,
      sourceDocumentId: id,
      sourceFindingId: findings[1].id,
      sourcePage: 3,
    ));
    expect((appt.sourceDocumentId, appt.sourceFindingId, appt.sourcePage), (id, findings[1].id, 3));
    await appointments.update(appt.id, AppointmentDraft(date: DateTime(2026, 11, 16), personId: personId, sourceDocumentId: id));
    final updated = (await appointments.findById(appt.id))!;
    expect((updated.sourceFindingId, updated.sourcePage), (findings[1].id, 3));

    // Re-reading keeps the confirmed finding, so the link stays valid.
    await repo.setFindingReviewStatus(findings[0].id!, FindingReviewStatus.confirmed);
    await repo.saveFindings(id, [_med('Synthocillin'), _followUp], pages: 3);
    final row = await (db.select(db.medicationPlans)..where((p) => p.id.equals(plan.id))).getSingle();
    expect(row.sourceFindingId, findings[0].id);
  });

  test('deleting a finding\'s record keeps the plan but clears the links', () async {
    final id = await upload('g');
    final personId = await assign(id);
    await repo.saveFindings(id, [_med('Synthocillin')], pages: 1);
    final f = (await repo.findingsOf(id)).first;
    final medicines = DriftMedicinesRepository(db);
    final plan = await medicines.addPlan(
      MedicationPlanDraft(medicineName: 'Synthocillin', startDate: DateTime(2026, 11, 8))
          .withSource(personId: personId, documentId: id, findingId: f.id!, page: 1),
    );
    await repo.delete((await repo.findById(id))!);
    final row = await (db.select(db.medicationPlans)..where((p) => p.id.equals(plan.id))).getSingle();
    expect((row.documentId, row.sourceFindingId), (null, null));
  });
}
