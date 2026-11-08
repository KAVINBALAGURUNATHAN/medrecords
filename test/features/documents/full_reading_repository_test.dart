import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';

/// Synthetic data only.
final _fakePdf = Uint8List.fromList('%PDF-1.4 synthetic test document'.codeUnits);

const _findings = [
  DocumentFinding(
    kind: FindingKind.medicine,
    state: FindingState.found,
    name: 'Synthocillin',
    strength: '500 mg',
    frequency: '1-0-1',
    duration: '5 days',
    context: MedicineContext.newlyPrescribed,
    page: 1,
    evidenceText: 'Synthocillin 500 mg 1-0-1 x 5 days',
  ),
  DocumentFinding(
    kind: FindingKind.medicine,
    state: FindingState.found,
    name: 'Oldamine',
    context: MedicineContext.historical,
    page: 2,
    evidenceText: 'Past h/o Oldamine',
  ),
  DocumentFinding(
    kind: FindingKind.followUp,
    state: FindingState.found,
    followUpRequired: FindingState.found,
    department: 'Cardiology',
    timing: 'after 1 week',
    page: 2,
    evidenceText: 'Review in Cardiology after 1 week',
  ),
  DocumentFinding(
    kind: FindingKind.diet,
    state: FindingState.unclear,
    text: 'Low salt',
    page: 2,
    evidenceText: 'Low salt',
    needsReview: true,
    reviewReason: ReviewReason.ambiguous,
  ),
];

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('full_reading_repo_test');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  /// A file-only upload whose type and date were already read.
  Future<int> readUpload(String name) async {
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
    await repo.saveTypeAndDate(d.id, type: DocumentType.dischargeSummary);
    return d.id;
  }

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS c FROM $table').getSingle()).read<int>('c');

  test('only records whose type and date were read wait for the full reading', () async {
    final f = File('${tmp.path}/w.pdf')..writeAsBytesSync([..._fakePdf, 1]);
    final waiting = await repo.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.other,
        title: 'Other',
        extractionSource: ExtractionSource.manual,
        verificationStatus: DocumentVerificationStatus.pending,
      ),
    );
    final read = await readUpload('r');
    expect([for (final d in await repo.awaitingFullReading(maxAttempts: 8)) d.id], [read]);
    expect(waiting.id, isNot(read));
  });

  test('findings are stored linked to the record, the run is done, and nothing else is written', () async {
    final id = await readUpload('a');
    await repo.markReadingProcessing(id);
    // Processing is visible while the reading runs.
    expect(await repo.readingStateOf(id), ReadingRunState.processing);

    await repo.saveFindings(id, _findings, pages: 2, model: 'fake-model');
    expect(await repo.readingStateOf(id), ReadingRunState.done);
    expect(await repo.awaitingFullReading(maxAttempts: 8), isEmpty);

    final back = await repo.findingsOf(id);
    expect(back.map((f) => f.kind), [FindingKind.medicine, FindingKind.medicine, FindingKind.followUp, FindingKind.diet]);
    expect((back[0].name, back[0].frequency, back[0].page, back[0].evidenceText),
        ('Synthocillin', '1-0-1', 1, 'Synthocillin 500 mg 1-0-1 x 5 days'));
    // Historical mention kept as such, with no invented dose.
    expect((back[1].context, back[1].frequency, back[1].strength), (MedicineContext.historical, null, null));
    expect((back[2].followUpRequired, back[2].department), (FindingState.found, 'Cardiology'));
    expect((back[3].state, back[3].needsReview, back[3].reviewReason), (FindingState.unclear, true, ReviewReason.ambiguous));

    // Never turned into medicines, reminders, appointments or follow-up.
    for (final t in ['medicines', 'medication_plans', 'reminders', 'appointments']) {
      expect(await count(t), 0, reason: t);
    }
    final doc = (await repo.findById(id))!;
    expect(doc.followUpDate, isNull);
    expect(doc.followUpInstructions, isNull);
    expect(doc.medicines, isEmpty);
  });

  test('a second reading replaces the findings; Not mentioned is kept as such', () async {
    final id = await readUpload('b');
    await repo.saveFindings(id, _findings, pages: 2);
    await repo.saveFindings(
      id,
      const [DocumentFinding(kind: FindingKind.followUp, state: FindingState.notMentioned, followUpRequired: FindingState.notMentioned)],
      pages: 1,
    );
    final back = await repo.findingsOf(id);
    expect(back, hasLength(1));
    expect((back.single.state, back.single.followUpRequired), (FindingState.notMentioned, FindingState.notMentioned));
  });

  test('a failure keeps no findings, counts the attempt and is retried until the limit', () async {
    final id = await readUpload('c');
    await repo.markReadingProcessing(id);
    await repo.markReadingFailed(id, 'LlmException');
    expect(await repo.readingStateOf(id), ReadingRunState.failed);
    expect(await repo.findingsOf(id), isEmpty);
    expect([for (final d in await repo.awaitingFullReading(maxAttempts: 2)) d.id], [id]);
    await repo.markReadingFailed(id, 'LlmException');
    expect(await repo.awaitingFullReading(maxAttempts: 2), isEmpty);
  });

  test('deleting the record deletes its findings and reading state', () async {
    final id = await readUpload('d');
    await repo.saveFindings(id, _findings, pages: 2);
    expect(await count('document_findings'), 4);
    await repo.delete((await repo.findById(id))!);
    expect(await count('document_findings'), 0);
    expect(await count('document_reading_runs'), 0);
  });
}
