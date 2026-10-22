import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';
import 'package:medrecords/features/trends/domain/test_groups.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

/// Synthetic values only.
MedicalDocument _doc(
  int id,
  DateTime? date,
  List<LabResult> labs, {
  String? hash,
  String? title,
  String? text,
  int? personId,
}) =>
    MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: title ?? 'Report $id',
      extractedText: text,
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: date,
      contentHash: hash,
      personId: personId,
      labResults: labs,
    );

const _kidneyText = 'SYNTHETIC LAB\nKIDNEY FUNCTION SCREEN\nTest Result Unit Range';

/// A synthetic kidney screen as one report prints it (A/G ratio on page 4).
const _kidneyRows = [
  LabResult(testName: 'UREA. , SERUM', value: '21.40', unit: 'mg/dL', referenceRange: '17-49'),
  LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL', referenceRange: '0.5-1'),
  LabResult(testName: 'ALBUMIN', value: '4.10', unit: 'g/dL', referenceRange: '3.97-4.94'),
  LabResult(testName: 'A/G RATIO', value: '1.40', referenceRange: '0.9-2.0'),
];

final _mar = DateTime(2026, 3, 14);

TestSummary _test(TestResultsView v, String name) =>
    v.tests.singleWhere((t) => normalizeTestName(t.latest.result.testName) == normalizeTestName(name));

void main() {
  group('the same report saved twice (two documents, both kept)', () {
    final first = _doc(1, _mar, _kidneyRows, hash: 'synthetic-hash', text: _kidneyText);
    final second = _doc(2, _mar, _kidneyRows, hash: 'synthetic-hash', text: _kidneyText);

    test('each result is counted once in summaries, groups and the detail list', () {
      final v = buildTestResults([second, first], now: DateTime(2026, 10, 1));
      final ag = _test(v, 'A/G RATIO');
      expect(ag.results, hasLength(1));
      expect(ag.results.single.document.id, 1, reason: 'the first saved copy');
      for (final t in v.tests) {
        expect(t.results, hasLength(1), reason: t.name);
      }
      final kidney = v.groups.singleWhere((g) => g.group == TestGroup.kidney);
      final keys = [for (final t in kidney.tests) t.key];
      expect(keys.toSet(), hasLength(keys.length), reason: 'no duplicate cards');
    });

    test('copies of an earlier report make no extra chart point', () {
      final older = _doc(3, DateTime(2025, 9, 1), const [
        LabResult(testName: 'A/G RATIO', value: '1.54', referenceRange: '0.9-2.0'),
      ]);
      final v = buildTestResults([first, second, older], now: DateTime(2026, 10, 1));
      final trend = _test(v, 'A/G RATIO').trend!;
      expect([for (final p in trend.points) (p.date, p.valueText)], [
        (DateTime(2025, 9, 1), '1.54'),
        (_mar, '1.40'),
      ]);
    });

    test('a value the user edited in one copy is still shown', () {
      final edited = _doc(2, _mar, [
        ..._kidneyRows.take(3),
        const LabResult(testName: 'A/G RATIO', value: '1.45', referenceRange: '0.9-2.0'),
      ], hash: 'synthetic-hash');
      final v = buildTestResults([first, edited], now: DateTime(2026, 10, 1));
      expect([for (final r in _test(v, 'A/G RATIO').results) r.result.value], unorderedEquals(['1.40', '1.45']));
      expect(_test(v, 'CREATININE').results, hasLength(1));
    });

    test('the same rows saved again without a hash (older imports) count once', () {
      final a = _doc(1, _mar, _kidneyRows);
      final b = _doc(2, _mar, _kidneyRows);
      expect(sameReportCopyRows([a, b]), {2: {0, 1, 2, 3}});
      final v = buildTestResults([a, b], now: DateTime(2026, 10, 1));
      for (final t in v.tests) {
        expect(t.results, hasLength(1), reason: t.name);
      }
    });

    test('different reports are never merged', () {
      // Same rows on another date: a new measurement.
      final later = _doc(2, DateTime(2026, 4, 14), _kidneyRows);
      // Same date, one value differs: two different reports.
      final other = _doc(3, _mar, [..._kidneyRows.take(3), const LabResult(testName: 'A/G RATIO', value: '1.2')]);
      // One shared row only: never matched by name and value alone.
      final single = _doc(4, _mar, const [LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL')]);
      final docs = [_doc(1, _mar, _kidneyRows), later, other, single];
      expect(sameReportCopyRows(docs), isEmpty);
      final v = buildTestResults(docs, now: DateTime(2026, 10, 1));
      expect(_test(v, 'CREATININE').results, hasLength(4));
      expect(_test(v, 'A/G RATIO').results, hasLength(3));
    });

    test('a hash shared across different dates keeps both (the user changed a date)', () {
      final moved = _doc(2, DateTime(2026, 3, 15), _kidneyRows, hash: 'synthetic-hash');
      expect(sameReportCopyRows([first, moved]), isEmpty);
    });

    test('doctor summary: no previous value from the copy', () {
      final older = _doc(3, DateTime(2025, 9, 1), const [
        LabResult(testName: 'A/G RATIO', value: '1.54', referenceRange: '0.9-2.0'),
      ]);
      final s = DoctorSummary.build(
        documents: [first, second, older],
        subject: PersonFilter.all,
        now: DateTime(2026, 10, 1),
      );
      final ag = s.labTests.singleWhere((t) => t.name.startsWith('A/G'));
      expect(ag.latest.value, '1.40');
      expect([for (final p in ag.previous) p.value], ['1.54']);
    });
  });

  group('one report', () {
    test('OCR output with one result printed under two spellings is one row at extraction', () {
      final merged = RecordChecks.mergeRepeatedLabs([
        const ExtractedItem(LabResult(testName: 'A/G RATIO', value: '1.40', referenceRange: '0.9-2.0')),
        const ExtractedItem(LabResult(testName: 'Serum Creatinine', value: '0.72', unit: 'mg/dL')),
        const ExtractedItem(LabResult(testName: 'Albumin/Globulin Ratio', value: '1.40', method: 'Calculated')),
        const ExtractedItem(LabResult(testName: 'CREATININE , SERUM', value: '0.72', unit: 'mg/dL')),
        const ExtractedItem(LabResult(testName: 'Creatinine', value: '0.80', unit: 'mg/dL')),
      ]);
      expect([for (final r in merged) '${r.value.testName}=${r.value.value}'],
          ['A/G RATIO=1.40', 'Serum Creatinine=0.72', 'Creatinine=0.80']);
      expect(merged.first.value.method, 'Calculated');
    });

    test('a name printed twice with the same result is listed once; different results stay', () {
      final doc = _doc(1, _mar, const [
        LabResult(testName: 'BLOOD UREA NITROGEN , SERUM', value: '10.0', unit: 'mg/dL'),
        LabResult(testName: 'BUN', value: '10.0', unit: 'mg/dL'),
        LabResult(testName: 'Glucose', value: '96', unit: 'mg/dL'),
        LabResult(testName: 'Glucose', value: '142', unit: 'mg/dL'),
      ]);
      final v = buildTestResults([doc], now: DateTime(2026, 10, 1));
      expect(_test(v, 'BUN').results, hasLength(1));
      expect([for (final r in _test(v, 'Glucose').results) r.result.value], ['96', '142']);
    });

    test('identical values on different dates are two results and two chart points', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 1, 5), const [LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL')]),
        _doc(2, DateTime(2026, 2, 5), const [LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL')]),
      ], now: DateTime(2026, 10, 1));
      final t = _test(v, 'Creatinine');
      expect(t.results, hasLength(2));
      expect(t.trend!.points, hasLength(2));
    });

    test('a urine and a serum result of one test stay apart', () {
      final v = buildTestResults([
        _doc(1, _mar, const [
          LabResult(testName: 'Creatinine, Urine', value: '80', unit: 'mg/dL'),
          LabResult(testName: 'Serum Creatinine', value: '0.8', unit: 'mg/dL'),
        ]),
      ], now: DateTime(2026, 10, 1));
      expect(v.tests, hasLength(2));
    });
  });

  group('test name aliases', () {
    test('A/G ratio spellings are one test', () {
      final key = normalizeTestName('A/G Ratio');
      for (final n in [
        'A/G RATIO', 'AG Ratio', 'A:G Ratio', 'Albumin/Globulin Ratio', 'Albumin Globulin Ratio',
        'ALBUMIN / GLOBULIN RATIO , SERUM', 'Albumin : Globulin Ratio (A/G)', 'A/G Ratio (Albumin/Globulin)',
        'Albumin to Globulin Ratio',
      ]) {
        expect(normalizeTestName(n), key, reason: n);
      }
      expect(displayTestName('Albumin/Globulin Ratio'), 'A/G Ratio (Albumin/Globulin Ratio)');
    });

    test('BUN, Blood Urea Nitrogen and Urea Nitrogen are one test; Urea is another', () {
      final key = normalizeTestName('BUN');
      for (final n in ['Blood Urea Nitrogen', 'BLOOD UREA NITROGEN , SERUM', 'Urea Nitrogen, Blood', 'BUN (Blood Urea Nitrogen)']) {
        expect(normalizeTestName(n), key, reason: n);
      }
      expect(normalizeTestName('Urea'), isNot(key));
      expect(normalizeTestName('BUN/Creatinine Ratio'), isNot(key));
    });

    test('creatinine spellings are one test', () {
      final key = normalizeTestName('Creatinine');
      for (final n in ['CREATININE , SERUM', 'Serum Creatinine', 'S. Creatinine', 'Creatinine - Serum', 'Plasma Creatinine']) {
        expect(normalizeTestName(n), key, reason: n);
      }
      expect(normalizeTestName('Creatinine, Urine'), key, reason: 'the specimen is kept apart by testKeyOf');
      expect(testKeyOf(const LabResult(testName: 'Creatinine, Urine', unit: 'mg/dL')),
          isNot(testKeyOf(const LabResult(testName: 'Serum Creatinine', unit: 'mg/dL'))));
    });

    test('groups still find names with a leading specimen', () {
      expect(testGroupOf('Serum Creatinine'), TestGroup.kidney);
      expect(testGroupOf('Serum Urea'), TestGroup.kidney);
      expect(testGroupOf('Blood Sugar'), TestGroup.sugar);
      expect(testGroupOf('Blood Urea'), TestGroup.kidney);
      expect(testGroupOf('Plasma Glucose Fasting'), TestGroup.sugar);
      expect(testGroupOf('Albumin/Globulin Ratio'), TestGroup.bloodChemistry);
    });
  });

  group('each test in exactly one group', () {
    test('A/G ratio spelt differently on a kidney screen and a plain report is one card', () {
      final v = buildTestResults([
        _doc(1, _mar, const [LabResult(testName: 'A/G RATIO', value: '1.40')], text: _kidneyText),
        _doc(2, DateTime(2025, 9, 1), const [LabResult(testName: 'Albumin/Globulin Ratio', value: '1.54')]),
      ], now: DateTime(2026, 10, 1));
      expect(v.tests, hasLength(1));
      expect(v.tests.single.results, hasLength(2));
      final groupsWithIt = [
        for (final g in v.groups)
          if (g.tests.any((t) => t.key == v.tests.single.key)) g.group,
      ];
      expect(groupsWithIt, [TestGroup.kidney]);
    });

    test('Serum Creatinine and CREATININE are one Kidney card', () {
      final v = buildTestResults([
        _doc(1, _mar, const [LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL')]),
        _doc(2, DateTime(2025, 9, 1), const [LabResult(testName: 'Serum Creatinine', value: '0.8', unit: 'mg/dL')]),
      ], now: DateTime(2026, 10, 1));
      final kidney = v.groups.singleWhere((g) => g.group == TestGroup.kidney);
      expect(kidney.tests, hasLength(1));
      expect(kidney.tests.single.previous!.result.value, '0.8');
      // Every test once across all groups.
      final all = [for (final g in v.groups) ...g.tests.map((t) => t.key)];
      expect(all.toSet(), hasLength(all.length));
    });
  });
}
