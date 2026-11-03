import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/trends/domain/lab_trends.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

/// Synthetic values only.
MedicalDocument _doc(int id, DateTime? date, List<LabResult> labs) => MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: 'Report $id',
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: date,
      labResults: labs,
    );

void main() {
  group('parseLabNumber', () {
    test('plain numbers only', () {
      expect(parseLabNumber('0.66'), 0.66);
      expect(parseLabNumber(' 13 '), 13);
      expect(parseLabNumber('1,200'), 1200);
      for (final s in ['<5', 'Positive', '12-14', '5 mg', '', null, '1.2.3']) {
        expect(parseLabNumber(s), isNull, reason: '$s');
      }
    });
  });

  group('ReferenceRange / High-Low', () {
    RangePosition? pos(String value, String? range) =>
        rangePositionOf(LabResult(testName: 'T', value: value, referenceRange: range));

    test('a - b', () {
      expect(pos('0.5', '0.6 - 1.1'), RangePosition.low);
      expect(pos('0.6', '0.6-1.1'), RangePosition.within);
      expect(pos('1.2', '0.6 – 1.1'), RangePosition.high);
      expect(pos('12', '10 to 20'), RangePosition.within);
    });

    test('<x and >x', () {
      expect(pos('250', '<200'), RangePosition.high);
      expect(pos('150', '< 200'), RangePosition.within);
      expect(pos('35', '>40'), RangePosition.low);
      expect(pos('45', '> 40'), RangePosition.within);
      expect(pos('40', '>=40'), RangePosition.within);
    });

    test('anything not plainly numeric gives no flag', () {
      expect(pos('Positive', '0.6 - 1.1'), isNull);
      expect(pos('1.5', null), isNull);
      expect(pos('1.5', 'Negative'), isNull);
      expect(pos('1.5', '0.6 - 1.1 mg/dL'), isNull);
      expect(pos('1.5', 'Male: 0.7-1.3 Female: 0.6-1.1'), isNull);
      expect(pos('<0.5', '0.6 - 1.1'), isNull);
      expect(pos('1.5', '2 - 1'), isNull);
    });
  });

  test('normalizeTestName drops case, punctuation and specimen suffix', () {
    expect(normalizeTestName('CREATININE, SERUM'), normalizeTestName('Creatinine'));
    expect(normalizeTestName('Creatinine (Serum)'), 'creatinine');
    expect(normalizeTestName('HbA1c'), 'hba1c');
    expect(normalizeTestName('Urine'), 'urine');
  });

  test('repeatedRowIndexes labels exact repeats only', () {
    final rows = [
      const LabResult(testName: 'Sodium', value: '140', unit: 'mmol/L'),
      const LabResult(testName: 'Potassium', value: '4.1', unit: 'mmol/L'),
      const LabResult(testName: 'SODIUM, SERUM', value: '140', unit: 'mmol/L'),
      const LabResult(testName: 'Sodium', value: '141', unit: 'mmol/L'),
    ];
    expect(repeatedRowIndexes(rows), [null, null, 0, null]);
  });

  test('"Blood" in Blood Urea Nitrogen is part of the name, not a specimen', () {
    expect(specimenOf('BLOOD UREA NITROGEN'), isNull);
    expect(specimenOf('Blood Urea'), isNull);
    expect(specimenOf('BLOOD UREA NITROGEN , SERUM'), 'serum');
    expect(specimenOf('Blood Glucose'), 'blood');
    expect(specimenOf('Urine Glucose'), 'urine');
    // Synthetic values: one panel prints ", SERUM", another panel does not.
    final rows = [
      const LabResult(testName: 'UREA. , SERUM', value: '30', unit: 'mg/dL', referenceRange: '17-49'),
      const LabResult(testName: 'BLOOD UREA NITROGEN , SERUM', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0'),
      const LabResult(testName: 'BLOOD UREA NITROGEN', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0'),
      const LabResult(testName: 'BUN', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0'),
      const LabResult(testName: 'Blood Urea Nitrogen', value: '15', unit: 'mg/dL', referenceRange: '8.0 - 23.0'),
    ];
    // Exact reprints are repeats ("BUN" is the abbreviation of the same
    // test); urea and a different value stay separate.
    expect(repeatedRowIndexes(rows), [null, null, 1, 1, null]);
    // Specimens that really differ are still told apart.
    expect(
      isSameLabResult(const LabResult(testName: 'Glucose, Urine', value: '1', unit: 'g/dL'),
          const LabResult(testName: 'Glucose, Serum', value: '1', unit: 'g/dL')),
      isFalse,
    );
  });

  group('buildLabTrends', () {
    test('only tests in 2+ dated reports, matched by normalised name', () {
      final trends = buildLabTrends([
        _doc(1, DateTime(2026, 1, 10), const [
          LabResult(testName: 'Creatinine, Serum', value: '0.70', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          LabResult(testName: 'Glucose', value: '90', unit: 'mg/dL'),
        ]),
        _doc(2, DateTime(2026, 6, 2), const [
          LabResult(testName: 'CREATININE', value: '0.66', unit: 'mg/dL', referenceRange: '0.6 - 1.2'),
          LabResult(testName: 'Creatinine', value: '0.66', unit: 'mg/dL'), // repeat in same report
          LabResult(testName: 'Urine colour', value: 'Pale yellow'),
        ]),
        _doc(3, null, const [LabResult(testName: 'Glucose', value: '99', unit: 'mg/dL')]),
      ]);
      expect(trends, hasLength(1));
      final t = trends.single;
      expect(t.name, 'Creatinine');
      expect(t.unit, 'mg/dL');
      expect(t.points.map((p) => p.valueText), ['0.70', '0.66']);
      expect(t.latestRangeText, '0.6 - 1.2');
      expect(t.latestRange?.high, 1.2);
    });

    test('different units are never combined', () {
      final trends = buildLabTrends([
        _doc(1, DateTime(2026, 1, 1), const [LabResult(testName: 'Glucose', value: '90', unit: 'mg/dL')]),
        _doc(2, DateTime(2026, 2, 1), const [LabResult(testName: 'Glucose', value: '5.2', unit: 'mmol/L')]),
      ]);
      expect(trends, isEmpty);
    });

    test('two reports on the same date are not a trend', () {
      final trends = buildLabTrends([
        _doc(1, DateTime(2026, 1, 1), const [LabResult(testName: 'Glucose', value: '90', unit: 'mg/dL')]),
        _doc(2, DateTime(2026, 1, 1), const [LabResult(testName: 'Glucose', value: '95', unit: 'mg/dL')]),
      ]);
      expect(trends, isEmpty);
    });

    test('uses the collection date (not the later report date), and skips non-numeric and undated results', () {
      final trends = buildLabTrends([
        MedicalDocument(
          id: 1,
          type: DocumentType.labReport,
          title: 'Report 1',
          fileRef: '1.pdf',
          fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 1),
          documentDate: DateTime(2026, 1, 1),
          reportDate: DateTime(2026, 1, 3, 14, 30),
          labResults: const [LabResult(testName: 'Glucose', value: '90', unit: 'mg/dL')],
        ),
        _doc(2, DateTime(2026, 2, 1), const [LabResult(testName: 'Glucose', value: 'Positive', unit: 'mg/dL')]),
        _doc(3, null, const [LabResult(testName: 'Glucose', value: '99', unit: 'mg/dL')]),
        _doc(4, DateTime(2026, 3, 1), const [LabResult(testName: 'Glucose', value: '96', unit: 'mg/dL')]),
      ]);
      expect(trends, hasLength(1));
      expect([for (final p in trends.single.points) p.date], [DateTime(2026, 1, 1), DateTime(2026, 3, 1)]);
      expect([for (final p in trends.single.points) p.documentId], [1, 4]);
    });
  });

  group('buildTestResults (Health: one entry per test)', () {
    final now = DateTime(2026, 10, 1);
    LabResult r(String name, String value, {String? unit = 'mg/dL', String? range}) =>
        LabResult(testName: name, value: value, unit: unit, referenceRange: range);

    test('latest and previous come from different dates; direction is factual', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 1, 1), [r('Creatinine', '0.8')]),
        _doc(2, DateTime(2026, 6, 1), [r('CREATININE , SERUM', '1.1', range: '0.5-1')]),
        _doc(3, DateTime(2026, 3, 1), [r('Creatinine', '0.9')]),
      ], now: now);
      final t = v.tests.single;
      expect(t.latest.result.value, '1.1');
      expect(t.latest.date, DateTime(2026, 6, 1));
      expect(t.previous!.result.value, '0.9');
      expect(t.previous!.date, DateTime(2026, 3, 1));
      expect(t.direction, TestDirection.up);
      expect(t.latest.position, RangePosition.high);
      expect(t.trend!.points.map((p) => p.valueText), ['0.8', '0.9', '1.1']);
    });

    test('lower, same, and no direction for a non-numeric value', () {
      List<TestSummary> two(String a, String b) => buildTestResults([
            _doc(1, DateTime(2026, 1, 1), [r('Urea', a)]),
            _doc(2, DateTime(2026, 2, 1), [r('Urea', b)]),
          ], now: now).tests;
      expect(two('30', '25').single.direction, TestDirection.down);
      expect(two('30', '30').single.direction, TestDirection.same);
      expect(two('30', 'Pending').single.direction, isNull);
      expect(two('30', 'Pending').single.trend, isNull, reason: 'one numeric date only');
    });

    test('a chart needs numeric results on 2 dates; same-date reports have no previous', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 1, 1), [r('Urea', '30')]),
        _doc(2, DateTime(2026, 1, 1), [r('Urea', '31')]),
      ], now: now);
      expect(v.tests.single.trend, isNull);
      expect(v.tests.single.previous, isNull);
      expect(v.tests.single.results, hasLength(2));
    });

    test('different units and urine vs blood are separate tests, never mixed', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 1, 1), [r('Glucose', '90'), r('Glucose, Urine', 'Nil', unit: null)]),
        _doc(2, DateTime(2026, 2, 1), [r('Glucose', '5.1', unit: 'mmol/L')]),
      ], now: now);
      expect(v.tests, hasLength(3));
      for (final t in v.tests) {
        expect(t.trend, isNull);
        expect(t.previous, isNull);
      }
    });

    test('a value printed several times in one report counts once', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 1, 1), [r('BLOOD UREA NITROGEN , SERUM', '14'), r('BLOOD UREA NITROGEN', '14')]),
        _doc(2, DateTime(2026, 2, 1), [
          r('CREATININE', '0.8'), r('CREATININE , SERUM', '0.8'), r('Creatinine', '0.8'),
        ]),
        _doc(3, DateTime(2026, 1, 1), [r('Creatinine', '0.7')]),
      ], now: now);
      final bun = v.tests.firstWhere((t) => t.name == 'BUN (Blood Urea Nitrogen)');
      expect(bun.results, hasLength(1));
      final cr = v.tests.firstWhere((t) => t.name.toLowerCase() == 'creatinine');
      expect(cr.results, hasLength(2));
      expect(cr.previous!.result.value, '0.7');
    });

    test('undated results are listed last in their test, never latest, previous or charted', () {
      final v = buildTestResults([
        _doc(1, null, [r('Urea', '40')]),
        _doc(2, DateTime(2026, 1, 1), [r('Urea', '30')]),
        _doc(3, DateTime(2025, 1, 1), [r('Urea', '35')]),
      ], now: now);
      final t = v.tests.single;
      expect([for (final e in t.results) e.result.value], ['30', '35', '40']);
      expect(t.latest.result.value, '30');
      expect(t.previous!.result.value, '35');
      expect(t.undated.single.result.value, '40');
      expect([for (final p in t.trend!.points) p.valueText], ['35', '30']);
      expect(v.undated.single.result.value, '40');
    });

    test('a test only on undated reports still has a card, with no previous or chart', () {
      final v = buildTestResults([
        _doc(1, null, [r('Urea', '40')]),
        _doc(2, null, [r('Urea', '42')]),
      ], now: now);
      final t = v.tests.single;
      expect(t.results, hasLength(2));
      expect(t.latest.date, isNull);
      expect(t.previous, isNull);
      expect(t.trend, isNull);
    });

    test('the same test in another unit is linked, never combined', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 1, 1), [r('Glucose', '90', unit: 'mg/dL')]),
        _doc(2, DateTime(2026, 2, 1), [r('Glucose', '5.1', unit: 'mmol/L')]),
        _doc(3, DateTime(2026, 3, 1), [r('Urea', '30', unit: 'mg/dL')]),
      ], now: now);
      final mg = v.tests.firstWhere((t) => t.unit == 'mg/dL' && t.name == 'Glucose');
      expect([for (final t in v.otherUnitsOf(mg)) t.unit], ['mmol/L']);
      expect(mg.trend, isNull);
      expect(v.otherUnitsOf(v.tests.firstWhere((t) => t.name == 'Urea')), isEmpty);
    });

    test('search by name and date filters', () {
      final docs = [
        _doc(1, DateTime(2025, 1, 1), [r('Urea', '30'), r('Sodium', '140', unit: 'mmol/L')]),
        _doc(2, DateTime(2026, 6, 1), [r('Urea', '28')]),
        _doc(3, null, [r('Urea', '29')]),
      ];
      final byName = buildTestResults(docs, filter: const TestResultsFilter(query: 'sod'), now: now);
      expect(byName.tests.map((t) => t.name), ['Sodium']);
      expect(byName.undated, isEmpty);
      final recent = buildTestResults(docs, filter: const TestResultsFilter(dates: TestDateFilter.last6Months), now: now);
      expect(recent.tests.single.results.single.result.value, '28');
      expect(recent.undated, isEmpty, reason: 'undated only under All');
      final custom = buildTestResults(docs,
          filter: TestResultsFilter(dates: TestDateFilter.custom, from: DateTime(2024, 12, 1), to: DateTime(2025, 1, 1)),
          now: now);
      expect(custom.tests.map((t) => t.name), ['Sodium', 'Urea']);
      expect(custom.hasAnyResult, isTrue);
      expect(buildTestResults(docs, filter: const TestResultsFilter(query: 'zzz'), now: now).hasAnyResult, isTrue);
      expect(buildTestResults(const [], now: now).hasAnyResult, isFalse);
    });
  });
}
