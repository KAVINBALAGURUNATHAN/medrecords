import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';
import 'package:medrecords/features/trends/domain/test_groups.dart';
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

String _label(TestGroup g) => switch (g) {
      TestGroup.bloodCount => 'Blood count',
      TestGroup.sugar => 'Sugar (diabetes)',
      TestGroup.kidney => 'Kidney',
      TestGroup.liver => 'Liver',
      TestGroup.thyroid => 'Thyroid',
      TestGroup.cholesterol => 'Cholesterol (lipids)',
      TestGroup.urine => 'Urine',
      TestGroup.vitaminsMinerals => 'Vitamins & minerals',
      TestGroup.other => 'Other',
    };

void main() {
  group('testGroupOf: fixed table', () {
    const table = {
      TestGroup.bloodCount: [
        'Haemoglobin', 'HEMOGLOBIN', 'Hemoglobin (Hb)', 'WBC', 'Total WBC Count', 'Total Leucocyte Count',
        'Platelet Count', 'PLATELETS', 'RBC', 'RBC Count', 'PCV', 'Packed Cell Volume', 'MCV', 'MCH', 'MCHC',
        'ESR', 'Erythrocyte Sedimentation Rate', 'Haemoglobin, Whole Blood',
      ],
      TestGroup.sugar: [
        'Glucose', 'Glucose, Fasting', 'FBS', 'Fasting Blood Sugar', 'PPBS', 'Post Prandial Blood Sugar',
        'HbA1c', 'Glycated Haemoglobin (HbA1c)', 'Glucose - Plasma', 'RBS',
      ],
      TestGroup.kidney: [
        'Urea', 'UREA. , SERUM', 'Blood Urea', 'BUN', 'BLOOD UREA NITROGEN , SERUM', 'Creatinine',
        'Serum Creatinine', 'CREATININE , SERUM', 'eGFR', '.eGFR - ESTIMATED GLOMERULAR FILTRATION RATE',
        'Uric Acid', 'Sodium', 'Sodium (Na)', 'Potassium', 'Chloride',
      ],
      TestGroup.liver: [
        'Bilirubin Total', 'Total Bilirubin', 'Bilirubin (Direct)', 'Indirect Bilirubin', 'SGOT', 'AST',
        'SGOT (AST)', 'SGPT', 'ALT', 'SGPT/ALT', 'ALP', 'Alkaline Phosphatase', 'GGT', 'Albumin',
        'Total Protein', 'A/G Ratio', 'Globulin',
      ],
      TestGroup.thyroid: ['TSH', 'T3', 'T4', 'Free T4', 'FT3', 'Thyroid Stimulating Hormone'],
      TestGroup.cholesterol: [
        'Cholesterol', 'Total Cholesterol', 'Serum Cholesterol', 'HDL', 'HDL Cholesterol', 'LDL',
        'LDL Cholesterol', 'VLDL', 'Triglycerides', 'TRIGLYCERIDE',
      ],
      TestGroup.urine: [
        'Urine Sugar', 'Glucose, Urine', 'Urine Albumin', 'Protein (Urine)', 'Pus Cells - Urine', 'URINE PH',
      ],
      TestGroup.vitaminsMinerals: [
        'Vitamin D', '25-OH Vitamin D', 'Vitamin B12', 'Iron', 'Serum Iron', 'Ferritin', 'Calcium',
      ],
      TestGroup.other: [
        'CRP', 'Pus Cells', 'Dengue NS1', 'HbsAg', 'Hemo Something', 'Sugarcane', 'Kidney', 'Liver panel',
        'Blood Group', 'PSA', 'Troponin', 'Total',
      ],
    };
    for (final MapEntry(key: group, value: names) in table.entries) {
      test('$group', () {
        for (final n in names) {
          expect(testGroupOf(n), group, reason: n);
        }
      });
    }

    test('a urine specimen always wins over the test name', () {
      expect(testGroupOf('Glucose'), TestGroup.sugar);
      expect(testGroupOf('Glucose, Urine'), TestGroup.urine);
      expect(testGroupOf('Albumin'), TestGroup.liver);
      expect(testGroupOf('Albumin, Urine'), TestGroup.urine);
      expect(testGroupOf('Creatinine (Urine)'), TestGroup.urine);
    });

    test('unknown names are Other, never guessed from part of a word', () {
      expect(testGroupOf(''), TestGroup.other);
      expect(testGroupOf('Haemoglobin electrophoresis'), TestGroup.other);
      expect(testGroupOf('Creatinine kinase'), TestGroup.other);
    });
  });

  group('buildTestResults: groups, recent first, outside the range', () {
    final now = DateTime(2026, 10, 2);
    final docs = [
      _doc(1, DateTime(2026, 1, 5), const [
        LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
        LabResult(testName: 'Urea', value: '30', unit: 'mg/dL', referenceRange: '15 - 40'),
        LabResult(testName: 'Hemoglobin', value: '11', unit: 'g/dL', referenceRange: '12 - 15'),
        LabResult(testName: 'TSH', value: '6.2', unit: 'uIU/mL', referenceRange: '0.4 - 4.0'),
      ]),
      _doc(2, DateTime(2026, 8, 1), const [
        LabResult(testName: 'Creatinine', value: '1.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
        LabResult(testName: 'Hemoglobin', value: '12.5', unit: 'g/dL', referenceRange: '12 - 15'),
        LabResult(testName: 'Platelets', value: '2.5'),
        LabResult(testName: 'Urine Sugar', value: 'Nil'),
        LabResult(testName: 'CRP', value: '12', unit: 'mg/L', referenceRange: '< 6 mg/L'),
      ]),
      _doc(3, DateTime(2026, 5, 1), const [
        LabResult(testName: 'Sodium', value: '128', unit: 'mmol/L', referenceRange: '135 - 145'),
        LabResult(testName: 'Ferritin', value: '9', unit: 'ng/mL', referenceRange: '15 - 150'),
      ]),
    ];

    test('groups in fixed order, empty groups left out, counts', () {
      final v = buildTestResults(docs, now: now);
      expect([for (final g in v.groups) g.group], [
        TestGroup.bloodCount,
        TestGroup.kidney,
        TestGroup.thyroid,
        TestGroup.urine,
        TestGroup.vitaminsMinerals,
        TestGroup.other,
      ]);
      expect([for (final g in v.groups) g.tests.length], [2, 3, 1, 1, 1, 1]);
      expect(v.groups.fold<int>(0, (n, g) => n + g.tests.length), v.tests.length);
    });

    test('within a group: newest latest result first, then name A-Z', () {
      final v = buildTestResults(docs, now: now);
      final kidney = v.groups.firstWhere((g) => g.group == TestGroup.kidney);
      expect([for (final t in kidney.tests) t.name], ['Creatinine', 'Sodium', 'Urea']);
      final blood = v.groups.firstWhere((g) => g.group == TestGroup.bloodCount);
      expect([for (final t in blood.tests) t.name], ['Hemoglobin', 'Platelets'], reason: 'same date: A-Z');
      expect(v.tests.map((t) => t.name).toList(), [
        'Creatinine', 'CRP', 'Ferritin', 'Hemoglobin', 'Platelets', 'Sodium', 'TSH (Thyroid Stimulating Hormone)', 'Urea', 'Urine Sugar',
      ], reason: 'the flat list keeps its A-Z order');
    });

    test('outside the range: latest result only, valid numeric range only', () {
      final v = buildTestResults(docs, now: now);
      // Hemoglobin was Low in January but is within range now: not listed.
      // TSH (only result High), Creatinine (latest High), Sodium and Ferritin
      // (Low) are; same date: A-Z. CRP's range has a unit in it: no flag, not listed.
      expect([for (final t in v.outOfRange) t.name], ['Creatinine', 'Ferritin', 'Sodium', 'TSH (Thyroid Stimulating Hormone)']);
      expect([for (final t in v.outOfRange) t.latestOutOfRange],
          [RangePosition.high, RangePosition.low, RangePosition.low, RangePosition.high]);
      expect(v.groups.firstWhere((g) => g.group == TestGroup.kidney).hasOutOfRange, isTrue);
      expect(v.groups.firstWhere((g) => g.group == TestGroup.bloodCount).hasOutOfRange, isFalse);
      expect(v.groups.firstWhere((g) => g.group == TestGroup.other).hasOutOfRange, isFalse);
    });

    test('the date filter applies to every section', () {
      // Last 6 months from 2 Oct: 2 Apr onwards. TSH (Jan) is gone, and
      // Hemoglobin's latest is still Aug.
      final v = buildTestResults(docs, now: now, filter: const TestResultsFilter(dates: TestDateFilter.last6Months));
      expect([for (final t in v.outOfRange) t.name], ['Creatinine', 'Ferritin', 'Sodium']);
      expect(v.groups.any((g) => g.group == TestGroup.thyroid), isFalse);
      expect(v.groups.firstWhere((g) => g.group == TestGroup.kidney).tests.map((t) => t.name), ['Creatinine', 'Sodium']);
    });

    test('search matches a test name or a group name', () {
      final byGroup = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'kidney'), groupName: _label);
      expect([for (final t in byGroup.tests) t.name], ['Creatinine', 'Sodium', 'Urea']);
      expect([for (final g in byGroup.groups) g.group], [TestGroup.kidney]);
      expect([for (final t in byGroup.outOfRange) t.name], ['Creatinine', 'Sodium']);

      final byTest = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'ferr'), groupName: _label);
      expect([for (final t in byTest.tests) t.name], ['Ferritin']);

      final vitamins = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'VITAMINS'), groupName: _label);
      expect([for (final t in vitamins.tests) t.name], ['Ferritin']);

      final noLabels = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'kidney'));
      expect(noLabels.tests, isEmpty, reason: 'group names are only searched when given');
    });
  });
}
