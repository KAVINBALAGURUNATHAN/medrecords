import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';
import 'package:medrecords/features/trends/domain/test_groups.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

/// Synthetic values only.
MedicalDocument _doc(int id, DateTime? date, List<LabResult> labs, {String? title, String? text}) =>
    MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: title ?? 'Report $id',
      extractedText: text,
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: date,
      labResults: labs,
    );

String _label(TestGroup g) => switch (g) {
      TestGroup.kidney => 'Kidney function',
      TestGroup.liver => 'Liver function',
      TestGroup.bloodCount => 'Blood count',
      TestGroup.electrolytes => 'Electrolytes',
      TestGroup.thyroid => 'Thyroid',
      TestGroup.cholesterol => 'Lipid profile',
      TestGroup.sugar => 'Blood sugar',
      TestGroup.urine || TestGroup.vitaminsMinerals || TestGroup.bloodChemistry || TestGroup.other => 'Other tests',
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
        'Uric Acid',
      ],
      TestGroup.electrolytes: ['Sodium', 'Sodium (Na)', 'Potassium', 'Chloride', 'Serum Potassium'],
      TestGroup.liver: [
        'Bilirubin Total', 'Total Bilirubin', 'Bilirubin (Direct)', 'Indirect Bilirubin', 'SGOT', 'AST',
        'SGOT (AST)', 'SGPT', 'ALT', 'SGPT/ALT', 'ALP', 'Alkaline Phosphatase', 'GGT',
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
      // Shared by kidney and liver reports: never one organ by name alone.
      TestGroup.bloodChemistry: [
        'Albumin', 'Total Protein', 'Protein, Total', 'PROTEIN, TOTAL', 'A/G Ratio', 'Globulin', 'Serum Albumin',
        'ALBUMIN , SERUM', 'Albumin/Globulin Ratio',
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
      expect(testGroupOf('Albumin'), TestGroup.bloodChemistry);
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
      // Health's eight groups: urine and vitamin tests are under Other tests.
      expect([for (final g in v.groups) g.group], [
        TestGroup.kidney,
        TestGroup.bloodCount,
        TestGroup.electrolytes,
        TestGroup.thyroid,
        TestGroup.other,
      ]);
      expect([for (final g in v.groups) g.tests.length], [2, 2, 1, 1, 3]);
      expect(v.groups.fold<int>(0, (n, g) => n + g.tests.length), v.tests.length);
    });

    test('within a group: newest latest result first, then name A-Z', () {
      final v = buildTestResults(docs, now: now);
      final kidney = v.groups.firstWhere((g) => g.group == TestGroup.kidney);
      expect([for (final t in kidney.tests) t.name], ['Creatinine', 'Urea']);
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
      expect(v.groups.firstWhere((g) => g.group == TestGroup.other).hasOutOfRange, isTrue, reason: 'Ferritin');
    });

    test('the date filter applies to every section', () {
      // Last 6 months from 2 Oct: 2 Apr onwards. TSH (Jan) is gone, and
      // Hemoglobin's latest is still Aug.
      final v = buildTestResults(docs, now: now, filter: const TestResultsFilter(dates: TestDateFilter.last6Months));
      expect([for (final t in v.outOfRange) t.name], ['Creatinine', 'Ferritin', 'Sodium']);
      expect(v.groups.any((g) => g.group == TestGroup.thyroid), isFalse);
      expect(v.groups.firstWhere((g) => g.group == TestGroup.kidney).tests.map((t) => t.name), ['Creatinine']);
      expect(v.groups.firstWhere((g) => g.group == TestGroup.electrolytes).tests.map((t) => t.name), ['Sodium']);
    });

    test('search matches a test name or a group name', () {
      final byGroup = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'kidney'), groupName: _label);
      expect([for (final t in byGroup.tests) t.name], ['Creatinine', 'Urea']);
      expect([for (final g in byGroup.groups) g.group], [TestGroup.kidney]);
      expect([for (final t in byGroup.outOfRange) t.name], ['Creatinine']);

      final electrolytes =
          buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'electro'), groupName: _label);
      expect([for (final t in electrolytes.tests) t.name], ['Sodium']);

      final byTest = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'ferr'), groupName: _label);
      expect([for (final t in byTest.tests) t.name], ['Ferritin']);

      final other = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'OTHER TESTS'), groupName: _label);
      expect([for (final t in other.tests) t.name], ['CRP', 'Ferritin', 'Urine Sugar']);

      final noLabels = buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'kidney'));
      expect(noLabels.tests, isEmpty, reason: 'group names are only searched when given');
    });
  });
  group('report panel: title or printed heading, never the tests on it', () {
    final now = DateTime(2026, 10, 2);
    // The shared rows of a kidney screen (synthetic values).
    const shared = [
      LabResult(testName: 'Protein, Total', value: '6.71', unit: 'g/dL', referenceRange: '6.4 - 8.3'),
      LabResult(testName: 'Albumin', value: '4.00', unit: 'g/dL', referenceRange: '3.5 - 5.2'),
      LabResult(testName: 'Globulin', value: '2.71', unit: 'g/dL', referenceRange: '2.0 - 3.5'),
      LabResult(testName: 'A/G Ratio', value: '1.48', referenceRange: '1.0 - 2.1'),
    ];
    const kidneyText = 'SYNTHETIC LAB\nKIDNEY FUNCTION SCREEN\nTest Result Unit Reference\n'
        'Creatinine 0.9 mg/dL 0.6 - 1.1\nProtein, Total 6.71 g/dL 6.4 - 8.3\nAlbumin 4.00 g/dL 3.5 - 5.2';
    Map<String, TestGroup> groupsOf(List<MedicalDocument> docs) =>
        {for (final t in buildTestResults(docs, now: now).tests) t.name: t.group};

    MedicalDocument titled(String title, {String? text}) => _doc(1, null, const [], title: title, text: text);

    test('equivalent phrases name the same panel; unknown is null', () {
      const cases = {
        'KIDNEY FUNCTION SCREEN': ReportPanel.kidney,
        'Kidney Function Test (KFT)': ReportPanel.kidney,
        'Renal Function Test': ReportPanel.kidney,
        'RENAL PROFILE': ReportPanel.kidney,
        'KFT': ReportPanel.kidney,
        'RFT - Serum': ReportPanel.kidney,
        'LIVER FUNCTION TEST': ReportPanel.liver,
        'Liver Function Test (LFT)': ReportPanel.liver,
        'LFT': ReportPanel.liver,
        'Hepatic Function Panel': ReportPanel.liver,
        'Hepatic Panel': ReportPanel.liver,
        'LIPID PROFILE': ReportPanel.lipid,
        'Thyroid Profile': ReportPanel.thyroid,
        'Thyroid Function Test': ReportPanel.thyroid,
        'HbA1c Report': ReportPanel.diabetes,
        'Glucose Test': ReportPanel.diabetes,
        'COMPLETE BLOOD COUNT (CBC)': ReportPanel.bloodCount,
        'Haemogram': ReportPanel.bloodCount,
      };
      for (final MapEntry(key: title, value: panel) in cases.entries) {
        expect(reportPanelOf(titled(title)), panel, reason: title);
        expect(reportPanelOf(titled('Lab report', text: 'Synthetic Lab\n$title\nAlbumin 4.0 g/dL')), panel,
            reason: 'printed heading: $title');
      }
      for (final title in [
        'Lab report', 'Report 1', 'Blood test August', 'Glucose', 'Albumin', 'Kidney', 'Liver panel test results 2026',
        'Liver & Kidney Function Test', 'Comment: kidney function is reduced', 'Appa lipid profile',
      ]) {
        expect(reportPanelOf(titled(title)), isNull, reason: title);
      }
      // Two panels printed on one report: no single panel.
      expect(reportPanelOf(titled('Lab report', text: 'LIVER FUNCTION TEST\nAlbumin 4.0\nKIDNEY FUNCTION TEST')), isNull);
      // A sentence in the text never names a panel.
      expect(reportPanelOf(titled('Lab report', text: 'Albumin is part of the liver function test and kidney profile')),
          isNull);
      // Never from biomarker names.
      expect(reportPanelOf(_doc(1, null, shared)), isNull);
    });

    test('KIDNEY FUNCTION SCREEN: its protein, albumin, globulin and A/G are Kidney, never Liver', () {
      final docs = [
        _doc(1, DateTime(2026, 9, 1), [
          const LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          ...shared,
        ], text: kidneyText),
      ];
      expect(groupsOf(docs), {
        'Creatinine': TestGroup.kidney,
        'Protein, Total': TestGroup.kidney,
        'Albumin': TestGroup.kidney,
        'Globulin': TestGroup.kidney,
        'A/G Ratio (Albumin/Globulin Ratio)': TestGroup.kidney,
      });
      // The same from the title alone.
      expect(groupsOf([_doc(1, DateTime(2026, 9, 1), shared, title: 'KIDNEY FUNCTION SCREEN')]).values.toSet(),
          {TestGroup.kidney});
      final v = buildTestResults(docs, now: now);
      expect([for (final g in v.groups) g.group], [TestGroup.kidney]);
    });

    test('no panel named: Other tests, never Liver', () {
      final v = buildTestResults([_doc(1, DateTime(2026, 9, 1), shared)], now: now);
      expect({for (final t in v.tests) t.group}, {TestGroup.other});
      expect([for (final g in v.groups) g.group], [TestGroup.other]);
    });

    test('LIVER FUNCTION TEST: Liver, albumin included; unambiguous tests unchanged', () {
      final docs = [
        _doc(1, DateTime(2026, 9, 1), const [
          LabResult(testName: 'SGPT', value: '30', unit: 'U/L'),
          LabResult(testName: 'Bilirubin Total', value: '0.8', unit: 'mg/dL'),
          LabResult(testName: 'Albumin', value: '4.1', unit: 'g/dL'),
        ], title: 'LIVER FUNCTION TEST'),
        // Kidney tests on a liver report stay Kidney.
        _doc(2, DateTime(2026, 9, 2), const [
          LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL'),
          LabResult(testName: 'Urea', value: '25', unit: 'mg/dL'),
        ], text: 'LIVER FUNCTION TEST'),
      ];
      final groups = groupsOf(docs);
      expect(groups.values.where((g) => g == TestGroup.liver), hasLength(3));
      expect(groups['Albumin'], TestGroup.liver);
      expect(groups['Bilirubin Total'], TestGroup.liver);
      expect(groups['Creatinine'], TestGroup.kidney);
      expect(groups['Urea'], TestGroup.kidney);
    });

    test('one card per test: agreeing panels keep it; conflicting panels are Other tests', () {
      final kidneyJan = _doc(1, DateTime(2026, 1, 5), [shared[1]], title: 'Renal Profile');
      final plainMay = _doc(2, DateTime(2026, 5, 5), [shared[1]]);
      final kidneyAug = _doc(3, DateTime(2026, 8, 5), [shared[1]], text: 'KFT\nAlbumin 4.2 g/dL');
      final liverSep = _doc(4, DateTime(2026, 9, 5), [shared[1]], title: 'Hepatic Function Panel');

      var v = buildTestResults([kidneyJan, plainMay, kidneyAug], now: now);
      expect(v.tests.single.group, TestGroup.kidney, reason: 'every named panel is kidney');
      expect(v.tests.single.results, hasLength(3));

      v = buildTestResults([kidneyJan, plainMay, kidneyAug, liverSep], now: now);
      expect(v.tests.single.group, TestGroup.other, reason: 'kidney and liver reports disagree');
      expect(v.groups.single.group, TestGroup.other);

      v = buildTestResults([liverSep, plainMay], now: now);
      expect(v.tests.single.group, TestGroup.liver);
    });

    test('the group is decided from all reports, whatever the date filter', () {
      final docs = [
        _doc(1, DateTime(2025, 1, 5), [shared[1]], title: 'Liver Function Test'),
        _doc(2, DateTime(2026, 9, 5), [shared[1]], title: 'Renal Function Test'),
      ];
      final v = buildTestResults(docs, now: now, filter: const TestResultsFilter(dates: TestDateFilter.last6Months));
      expect(v.tests.single.results, hasLength(1));
      expect(v.tests.single.group, TestGroup.other);
    });

    test('search by the new group name', () {
      final docs = [
        _doc(1, DateTime(2026, 9, 1), shared),
        _doc(2, DateTime(2026, 9, 1), const [LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL')]),
      ];
      final v =
          buildTestResults(docs, now: now, filter: const TestResultsFilter(query: 'other tests'), groupName: _label);
      expect([for (final t in v.tests) t.name], ['A/G Ratio (Albumin/Globulin Ratio)', 'Albumin', 'Globulin', 'Protein, Total']);
      expect([for (final g in v.groups) g.group], [TestGroup.other]);
    });

    test('a urine albumin is never Kidney: Other tests whatever the panel', () {
      final v = buildTestResults([
        _doc(1, DateTime(2026, 9, 1), const [LabResult(testName: 'Urine Albumin', value: 'Nil')], title: 'KFT'),
      ], now: now);
      expect(testGroupOf('Urine Albumin'), TestGroup.urine);
      expect(v.tests.single.group, TestGroup.other);
    });
  });

  group('one report, many tests: groups are inferred, never stored or a title', () {
    final now = DateTime(2026, 10, 2);
    const kidneyText = 'SYNTHETIC LAB\nKIDNEY FUNCTION TEST\nTest Result Unit Reference';
    final report = _doc(1, DateTime(2026, 9, 1), title: 'KIDNEY FUNCTION TEST', text: kidneyText, const [
      LabResult(testName: 'Urea', value: '48', unit: 'mg/dL', referenceRange: '15 - 40'),
      LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
      LabResult(testName: 'Albumin', value: '4.0', unit: 'g/dL'),
      LabResult(testName: 'Hemoglobin', value: '12.1', unit: 'g/dL'),
      LabResult(testName: 'TSH', value: '2.2', unit: 'uIU/mL'),
      LabResult(testName: 'Synthetic Marker Q', value: '7', unit: 'U/L'),
    ]);

    test('one summary per test, each in its own group; the report is untouched', () {
      final v = buildTestResults([report], now: now);
      expect(v.tests, hasLength(6));
      Map<String, TestGroup> byName() => {for (final t in v.tests) t.name: t.group};
      expect(byName(), {
        'Urea': TestGroup.kidney,
        'Creatinine': TestGroup.kidney,
        'Albumin': TestGroup.kidney,
        'Hemoglobin': TestGroup.bloodCount,
        'TSH (Thyroid Stimulating Hormone)': TestGroup.thyroid,
        'Synthetic Marker Q': TestGroup.other,
      });
      for (final t in v.tests) {
        expect(t.results, hasLength(1), reason: t.name);
        expect(t.results.single.result.testName, isNot(contains('Kidney')));
      }
      expect({for (final t in v.tests) t.results.single.index}, {0, 1, 2, 3, 4, 5},
          reason: 'each result is addressed by its report and position');
      expect(report.title, 'KIDNEY FUNCTION TEST', reason: 'the printed title is never replaced');
      expect(v.groupOf['urea||mg/dl'], TestGroup.kidney);
    });

    test('undated results have a group too', () {
      final v = buildTestResults([_doc(2, null, const [LabResult(testName: 'Globulin', value: '2.5', unit: 'g/dL')])], now: now);
      expect(v.undated, hasLength(1));
      expect(v.groupOf[v.undated.single.key], TestGroup.other);
    });

    test('why a test is in its group', () {
      expect(groupBasisOf('Urea', TestGroup.kidney), GroupBasis.testName);
      expect(groupBasisOf('Albumin', TestGroup.kidney), GroupBasis.reportPanel);
      expect(groupBasisOf('Albumin', TestGroup.bloodChemistry), GroupBasis.sharedTest);
      expect(groupBasisOf('Synthetic Marker Q', TestGroup.other), isNull);
    });

    test('a blank title shows the type name; a printed title is kept', () {
      expect(DocumentType.labReport.displayTitle('  '), DocumentType.labReport.displayLabel);
      expect(DocumentType.labReport.displayTitle('Lab Report'), DocumentType.labReport.displayLabel);
      expect(DocumentType.labReport.displayTitle('BIOCHEMISTRY REPORT'), 'BIOCHEMISTRY REPORT');
    });

    test('legitimate repeats on other dates or specimens stay separate', () {
      final v = buildTestResults([
        report,
        _doc(3, DateTime(2026, 3, 1), const [LabResult(testName: 'Urea', value: '48', unit: 'mg/dL', referenceRange: '15 - 40')]),
        _doc(4, DateTime(2026, 9, 1), const [LabResult(testName: 'Urine Albumin', value: 'Nil')]),
      ], now: now);
      final urea = v.tests.firstWhere((t) => t.name == 'Urea');
      expect(urea.results, hasLength(2));
      expect([for (final r in urea.results) r.result.referenceRange], ['15 - 40', '15 - 40'], reason: 'range kept');
      expect(urea.trend!.points, hasLength(2));
      expect(v.tests.where((t) => t.specimen == 'urine' && t.group == TestGroup.other), hasLength(1));
    });
  });
}
