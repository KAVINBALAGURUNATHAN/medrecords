import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/trends/domain/test_groups.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

import '../../helpers/identity.dart';

/// Records (documents) and Test results (measurements) from one saved
/// lab_results table, end to end through the real repository: one report
/// is one record and many measurements, a later report adds history, each
/// measurement links to its own report, people never mix, saving the same
/// report again adds nothing, and unresolved values stay out. Synthetic
/// values only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;
  late int amma, appa;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_rt');
    db = AppDatabase(NativeDatabase(File('${tmp.path}/db.sqlite')));
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    final people = DriftPersonRepository(db);
    amma = (await people.add(name: 'Synthetic Amma')).id;
    appa = (await people.add(name: 'Synthetic Appa')).id;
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

  // Report 1: ten tests, one per line of the printed report.
  const report1 = [
    LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1', page: 1),
    LabResult(testName: 'Urea', value: '30', unit: 'mg/dL', referenceRange: '15 - 40', page: 1),
    LabResult(testName: 'SGPT', value: '28', unit: 'U/L', referenceRange: '0 - 40', page: 1),
    LabResult(testName: 'Hemoglobin', value: '12.4', unit: 'g/dL', referenceRange: '12 - 15', page: 1),
    LabResult(testName: 'Sodium', value: '139', unit: 'mmol/L', referenceRange: '135 - 145', page: 2),
    LabResult(testName: 'Potassium', value: '4.2', unit: 'mmol/L', referenceRange: '3.5 - 5.1', page: 2),
    LabResult(testName: 'TSH', value: '2.1', unit: 'uIU/mL', referenceRange: '0.4 - 4.0', page: 2),
    LabResult(testName: 'Total Cholesterol', value: '180', unit: 'mg/dL', referenceRange: '0 - 200', page: 2),
    LabResult(testName: 'HbA1c', value: '5.6', unit: '%', referenceRange: '4.0 - 5.6', page: 2),
    LabResult(testName: 'Synthetic Marker Z', value: '7', unit: 'U/L', page: 2),
  ];
  // Report 2, later: some of the same tests with other values (another
  // range printed for creatinine), one value left unresolved on review.
  const report2 = [
    LabResult(testName: 'Creatinine', value: '1.3', unit: 'mg/dL', referenceRange: '0.5 - 1.2', page: 1),
    LabResult(testName: 'Hemoglobin', value: '11.1', unit: 'g/dL', referenceRange: '12 - 15', page: 1),
    LabResult(testName: 'TSH', value: '3.4', unit: 'uIU/mL', referenceRange: '0.4 - 4.0', page: 2),
  ];
  const unresolved = [LabResult(testName: 'Glucose Fasting', value: '96', unit: 'mg/dL', page: 2)];

  Future<MedicalDocument> save(
    String title,
    DateTime date,
    List<LabResult> labs, {
    required int person,
    String? hash,
    List<LabResult> unresolvedLabs = const [],
  }) async =>
      repo.importDocument(
        sourcePath: await file(),
        metadata: NewDocumentMetadata(
          type: DocumentType.labReport,
          title: title,
          documentDate: date,
          hospital: 'Synthetic Lab',
          contentHash: hash,
          personId: person,
          identity: chosenBy(person),
          labResults: labs,
          unresolvedLabResults: unresolvedLabs,
        ),
      );

  NewDocumentMetadata resave(MedicalDocument d, List<LabResult> labs) => NewDocumentMetadata(
        type: d.type,
        title: d.title,
        documentDate: d.documentDate,
        hospital: d.hospital,
        personId: d.personId,
        identity: chosenBy(d.personId),
        labResults: labs,
      );

  Future<TestResultsView> health(int person) async {
    final docs = await watchTestDocuments(repo, PersonFilter.person(person)).first;
    return buildTestResults(docs, now: DateTime(2026, 11, 3));
  }

  Future<int> records(int person) async => (await DriftRecordsBrowser(db).entries(PersonFilter.person(person))).length;

  Future<int> labRows() async => (await db.select(db.labResults).get()).length;

  TestSummary testOf(TestResultsView v, String name) {
    final key = testKeyOf(report1.firstWhere((r) => r.testName == name));
    return v.tests.singleWhere((t) => t.key == key);
  }

  test('one report with ten tests: one record, ten measurements in their groups', () async {
    final d1 = await save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1');
    expect(await records(amma), 1);
    expect(await labRows(), 10);

    final v = await health(amma);
    expect(v.tests, hasLength(10));
    final groups = {for (final r in report1) r.testName: testOf(v, r.testName).group};
    expect(groups, {
      'Creatinine': TestGroup.kidney,
      'Urea': TestGroup.kidney,
      'SGPT': TestGroup.liver,
      'Hemoglobin': TestGroup.bloodCount,
      'Sodium': TestGroup.electrolytes,
      'Potassium': TestGroup.electrolytes,
      'TSH': TestGroup.thyroid,
      'Total Cholesterol': TestGroup.cholesterol,
      'HbA1c': TestGroup.sugar,
      'Synthetic Marker Z': TestGroup.other,
    });
    expect([for (final g in v.groups) g.group], [
      TestGroup.kidney,
      TestGroup.liver,
      TestGroup.bloodCount,
      TestGroup.electrolytes,
      TestGroup.thyroid,
      TestGroup.cholesterol,
      TestGroup.sugar,
      TestGroup.other,
    ]);
    for (final t in v.tests) {
      final r = t.results.single;
      expect(r.document.id, d1.id, reason: t.name);
      expect(r.date, DateTime(2026, 3, 10), reason: 'the report date, never the upload date');
      expect(d1.labResults[r.index].testName, r.result.testName, reason: 'the row it came from');
    }
  });

  test('a second report: both records stay, newest value first, history of both with their own ranges', () async {
    final d1 = await save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1');
    final d2 = await save('Synthetic Follow-up', DateTime(2026, 9, 10), report2,
        person: amma, hash: 'synthetic-h2', unresolvedLabs: unresolved);
    expect(await records(amma), 2);

    final v = await health(amma);
    final creatinine = testOf(v, 'Creatinine');
    expect(creatinine.latest.result.value, '1.3');
    expect(creatinine.latest.document.id, d2.id);
    expect([for (final r in creatinine.results) (r.document.id, r.result.value, r.result.referenceRange, r.result.page)], [
      (d2.id, '1.3', '0.5 - 1.2', 1),
      (d1.id, '0.9', '0.6 - 1.1', 1),
    ]);
    expect(creatinine.trend!.points.map((p) => p.valueText), ['0.9', '1.3']);
    expect(testOf(v, 'TSH').results.map((r) => (r.document.id, r.result.page)), [(d2.id, 2), (d1.id, 2)]);
    expect(testOf(v, 'Urea').results.single.document.id, d1.id, reason: 'only on the first report');
    expect(v.tests, hasLength(10), reason: 'no new test from the second report');

    // Unresolved (approved = false) values are saved but never in Test results.
    expect(await labRows(), 14);
    expect(v.tests.any((t) => t.name.toLowerCase().contains('glucose')), isFalse);
  });

  test('Health Insights overview and changes: approved rows only, counted per report', () async {
    final d1 = await save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1');
    final d2 = await save('Synthetic Follow-up', DateTime(2026, 9, 10), report2,
        person: amma, hash: 'synthetic-h2', unresolvedLabs: unresolved);
    await save('Synthetic Panel', DateTime(2026, 10, 1), const [
      LabResult(testName: 'Creatinine', value: '4.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
    ], person: appa, hash: 'synthetic-h3');

    final v = await health(amma);
    expect(v.overview.reports, 2);
    expect(v.overview.tests, 10, reason: 'the unresolved glucose is not counted');
    expect(v.overview.latestDate, DateTime(2026, 9, 10));
    // Latest creatinine 1.3 > its own 1.2; hemoglobin 11.1 < 12. The marker
    // without a printed range is never counted.
    expect(v.overview.outsideRange, 2);
    expect(v.outOfRange.map((t) => t.name), containsAll(['Creatinine', 'Hemoglobin']));
    // Changes: creatinine, hemoglobin and TSH are on both dated reports.
    expect(v.changes.map((t) => t.key).toSet(), {
      for (final n in ['Creatinine', 'Hemoglobin', 'TSH']) testOf(v, n).key,
    });
    final c = testOf(v, 'Creatinine').comparable;
    expect(c.map((e) => e.document.id), [d1.id, d2.id], reason: 'oldest first, each linked to its report');
    expect(testOf(v, 'Urea').trend, isNull, reason: 'one measurement: no chart');

    final his = await health(appa);
    expect(his.overview.reports, 1);
    expect(his.overview.tests, 1);
    expect(his.changes, isEmpty);
  });

  test("another person's results never appear", () async {
    await save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1');
    await save('Synthetic Panel', DateTime(2026, 10, 1), const [
      LabResult(testName: 'Creatinine', value: '4.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
    ], person: appa, hash: 'synthetic-h3');
    final mine = await health(amma);
    expect(testOf(mine, 'Creatinine').results.map((r) => r.result.value), ['0.9']);
    expect(mine.tests.expand((t) => t.results).every((r) => r.document.personId == amma), isTrue);
    final his = await health(appa);
    expect(his.tests.single.latest.result.value, '4.4');
    expect(await records(amma), 1);
    expect(await records(appa), 1);
  });

  test('saving or reprocessing the same report again adds no measurement', () async {
    final d1 = await save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1');
    // The same file again for the same person: refused, nothing written.
    await expectLater(
      save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1'),
      throwsA(isA<DuplicateDocumentException>()),
    );
    expect(await records(amma), 1);
    expect(await labRows(), 10);

    // Reprocessed and saved over the record: its rows are replaced, not added.
    for (var i = 0; i < 2; i++) {
      await repo.updateDocument((await repo.findById(d1.id))!, resave(d1, report1));
    }
    expect(await labRows(), 10);

    // Another copy of the same report (re-scanned: another file): both
    // records are kept, each measurement is counted once.
    await save('Synthetic Panel', DateTime(2026, 3, 10), report1, person: amma, hash: 'synthetic-h1-scan');
    expect(await records(amma), 2);
    final v = await health(amma);
    expect(v.tests, hasLength(10));
    for (final t in v.tests) {
      expect(t.results, hasLength(1), reason: t.name);
      expect(t.results.single.document.id, d1.id, reason: 'the copy saved first');
    }
  });
}
