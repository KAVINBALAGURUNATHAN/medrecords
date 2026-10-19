import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/trends/domain/lab_result_list.dart';
import 'package:medrecords/features/trends/domain/lab_trends.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';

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
    // Only the exact reprint is a repeat; urea, "BUN" (another printed name)
    // and a different value stay separate.
    expect(repeatedRowIndexes(rows), [null, null, 1, null, null]);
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

    test('uses the report date, and skips non-numeric and undated results', () {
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
      expect([for (final p in trends.single.points) p.date], [DateTime(2026, 1, 3), DateTime(2026, 3, 1)]);
      expect([for (final p in trends.single.points) p.documentId], [1, 4]);
    });
  });

  group('groupLabResultsByDate', () {
    test('newest date first, unknown date last, never the upload date', () {
      final groups = groupLabResultsByDate([
        _doc(1, null, const [LabResult(testName: 'Urea', value: '30')]),
        _doc(2, DateTime(2026, 1, 1), const [LabResult(testName: 'Urea', value: '25')]),
        _doc(3, DateTime(2026, 5, 1), const [
          LabResult(testName: 'Urea', value: '28', unit: 'mg/dL'),
          LabResult(testName: 'Sodium', value: '140', unit: 'mmol/L'),
        ]),
        _doc(4, DateTime(2026, 6, 1), const []),
      ]);
      expect([for (final g in groups) g.date], [DateTime(2026, 5, 1), DateTime(2026, 1, 1), null]);
      expect([for (final r in groups.first.reports.single.results) r.result.testName], ['Urea', 'Sodium']);
      expect(groups.last.reports.single.document.id, 1);
    });

    test('exact repeats in one report are listed once; reports on one date are kept apart', () {
      final groups = groupLabResultsByDate([
        _doc(1, DateTime(2026, 1, 1), const [
          LabResult(testName: 'Urea', value: '30', unit: 'mg/dL'),
          LabResult(testName: 'UREA', value: '30', unit: 'mg/dL'),
        ]),
        _doc(2, DateTime(2026, 1, 1), const [LabResult(testName: 'Urea', value: '31', unit: 'mg/dL')]),
      ]);
      expect(groups, hasLength(1));
      expect([for (final r in groups.single.reports) r.document.id], [2, 1]);
      expect(groups.single.reports.last.results, hasLength(1));
    });

    test('High / Low only with a plain numeric value and range', () {
      final groups = groupLabResultsByDate([
        _doc(1, DateTime(2026, 1, 1), const [
          LabResult(testName: 'A', value: '5', referenceRange: '1 - 4'),
          LabResult(testName: 'B', value: '0.5', referenceRange: '1 - 4'),
          LabResult(testName: 'C', value: '2', referenceRange: '1 - 4'),
          LabResult(testName: 'D', value: '5', referenceRange: 'see note'),
          LabResult(testName: 'E', value: 'Positive', referenceRange: '1 - 4'),
          LabResult(testName: 'F', value: '5'),
        ]),
      ]);
      expect([for (final r in groups.single.reports.single.results) r.position],
          [RangePosition.high, RangePosition.low, RangePosition.within, null, null, null]);
    });
  });
}
