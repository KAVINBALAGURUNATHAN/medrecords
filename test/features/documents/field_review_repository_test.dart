import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

import '../../helpers/identity.dart';

/// Review trail (v21) and unresolved lab rows: saved, read back, kept
/// apart from approved values, never duplicated, and still there after
/// the database is reopened. Synthetic values only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late File dbFile;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  DriftDocumentRepository open() {
    db = AppDatabase(NativeDatabase(dbFile));
    return DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
  }

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_fr');
    dbFile = File('${tmp.path}/db.sqlite');
    repo = open();
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  var n = 0;
  Future<String> file() async {
    final f = File('${tmp.path}/src${n++}.pdf');
    await f.writeAsBytes(Uint8List.fromList('%PDF-1.4 synthetic $n'.codeUnits));
    return f.path;
  }

  final swapped = FieldReview(
    fieldKey: FieldKeys.lab(FieldKeys.labRow('BUN', 0), 'value'),
    status: FieldReviewStatus.autoCorrected,
    originalValue: '1.0',
    finalValue: '15',
    evidenceText: 'BUN 15 mg/dL 7-20',
    page: 1,
    reason: 'swapped_rows',
    method: 'local_verifier:swap',
    createdAt: DateTime(2026, 11, 1, 10),
  );
  final unresolved = FieldReview(
    fieldKey: FieldKeys.lab(FieldKeys.labRow('Sodium', 0), 'value'),
    status: FieldReviewStatus.conflicting,
    originalValue: '138',
    suggestedValue: '133',
    suggestionSource: SuggestionSource.cloud,
    reason: 'conflict',
    userAction: FieldReviewAction.leftUnresolved,
    decidedAt: DateTime(2026, 11, 1, 10, 5),
  );

  Future<MedicalDocument> save() async => repo.importDocument(
        sourcePath: await file(),
        metadata: NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Synthetic KFT',
          documentDate: DateTime(2026, 10, 30),
          identity: chosenBy(null),
          labResults: const [
            LabResult(testName: 'BUN', value: '15', unit: 'mg/dL', referenceRange: '7-20'),
            LabResult(testName: 'Creatinine', value: '1.0', unit: 'mg/dL', referenceRange: '0.6-1.2'),
          ],
          unresolvedLabResults: const [LabResult(testName: 'Sodium', value: '138', unit: 'mmol/L')],
          fieldReviews: [swapped, unresolved],
        ),
      );

  test('unresolved rows are saved apart from approved rows, with their review trail', () async {
    final doc = await save();
    final back = (await repo.findById(doc.id))!;
    expect(back.labResults.map((l) => l.testName), ['BUN', 'Creatinine']);
    expect(back.unresolvedLabResults.map((l) => (l.testName, l.value)), [('Sodium', '138')]);
    expect(back.openReviewCount, 1);
    final rows = await db.select(db.labResults).get();
    expect(rows.map((r) => (r.testName, r.approved)), [('BUN', true), ('Creatinine', true), ('Sodium', false)]);
    final s = back.fieldReviews.firstWhere((r) => r.fieldKey == swapped.fieldKey);
    expect((s.status, s.originalValue, s.finalValue, s.evidenceText, s.page, s.method, s.userAction),
        (FieldReviewStatus.autoCorrected, '1.0', '15', 'BUN 15 mg/dL 7-20', 1, 'local_verifier:swap', null));
    final u = back.fieldReviews.firstWhere((r) => r.fieldKey == unresolved.fieldKey);
    expect((u.suggestedValue, u.suggestionSource, u.userAction), ('133', SuggestionSource.cloud, FieldReviewAction.leftUnresolved));
    // Lists (summaries) carry the approved rows only.
    final summary = (await repo.watchSummaries().first).single;
    expect(summary.labResults.map((l) => l.testName), ['BUN', 'Creatinine']);
  });

  test('a later decision updates the row but never the original reading; no duplicate rows', () async {
    final doc = await save();
    final back = (await repo.findById(doc.id))!;
    await repo.updateDocument(
      back,
      NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Synthetic KFT',
        documentDate: DateTime(2026, 10, 30),
        identity: chosenBy(null),
        labResults: const [
          LabResult(testName: 'BUN', value: '15', unit: 'mg/dL', referenceRange: '7-20'),
          LabResult(testName: 'Creatinine', value: '1.0', unit: 'mg/dL', referenceRange: '0.6-1.2'),
          LabResult(testName: 'Sodium', value: '133', unit: 'mmol/L'),
        ],
        fieldReviews: [
          FieldReview(
            fieldKey: unresolved.fieldKey,
            status: FieldReviewStatus.userCorrected,
            originalValue: 'something else',
            suggestedValue: '133',
            suggestionSource: SuggestionSource.cloud,
            finalValue: '133',
            userAction: FieldReviewAction.acceptedSuggestion,
            decidedAt: DateTime(2026, 11, 2),
          ),
        ],
      ),
    );
    final again = (await repo.findById(doc.id))!;
    expect(again.unresolvedLabResults, isEmpty);
    expect(again.labResults.map((l) => (l.testName, l.value)).last, ('Sodium', '133'));
    expect(again.openReviewCount, 0);
    final rows = await db.select(db.fieldReviews).get();
    expect(rows, hasLength(2), reason: 'one row per field key');
    final u = rows.firstWhere((r) => r.fieldKey == unresolved.fieldKey);
    expect((u.originalValue, u.finalValue, u.status, u.userAction), ('138', '133', 'user_corrected', 'accepted_suggestion'));
    // The swap row, not given this time, is kept.
    expect(rows.any((r) => r.fieldKey == swapped.fieldKey && r.originalValue == '1.0'), isTrue);
  });

  test('reviews and unresolved rows survive closing and reopening the database', () async {
    final doc = await save();
    await db.close();
    repo = open();
    final back = (await repo.findById(doc.id))!;
    expect(back.unresolvedLabResults.single.testName, 'Sodium');
    expect(back.fieldReviews.map((r) => r.fieldKey).toSet(), {swapped.fieldKey, unresolved.fieldKey});
  });

  test('reviews go with their record', () async {
    final doc = await save();
    await repo.delete(doc);
    expect(await db.select(db.fieldReviews).get(), isEmpty);
    expect(await db.select(db.labResults).get(), isEmpty);
  });

  test('lab row keys survive reordering and count repeats of one test', () {
    expect(FieldKeys.labRowKeys(['Hb', 'TSH', 'Hb']), ['lab:hb#0', 'lab:tsh#0', 'lab:hb#1']);
    expect(FieldKeys.labRowKeys(['TSH', 'Hb']), ['lab:tsh#0', 'lab:hb#0']);
    expect(FieldReviewStatus.fromDb('auto_corrected'), FieldReviewStatus.autoCorrected);
    expect(FieldReviewStatus.values.where((s) => s.isApproved), [
      FieldReviewStatus.passed,
      FieldReviewStatus.autoCorrected,
      FieldReviewStatus.userVerified,
      FieldReviewStatus.userCorrected,
    ]);
  });
}
