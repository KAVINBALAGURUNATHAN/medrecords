import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';
import 'package:medrecords/features/trends/domain/test_groups.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

// Synthetic text and values only.

const _header = 'Test Name Result Unit Bio. Ref. Interval Method';

List<LabResult> _labs(String text, {List<int>? pageStartLines}) {
  final c = const DocumentClassifier().classify(text);
  final r = const RuleBasedMedicalExtractor().extractRecord(
    text,
    c,
    context: ExtractionContext(pageStartLines: pageStartLines ?? const []),
  );
  return [for (final i in r.labResults) i.value];
}

String _report(List<String> rows) => [
      'Testville Diagnostics',
      'Laboratory Report',
      'Patient Name: Test Person',
      'Collected: 12 Aug 2026',
      _header,
      ...rows,
    ].join('\n');

List<String> _names(List<LabResult> labs) => [for (final l in labs) l.testName];

ExtractedItem<LabResult> _item(String name, String value,
        {String? unit = 'mg/dL', String? range, String? method, int? page, String? uncertain}) =>
    ExtractedItem(
      LabResult(testName: name, value: value, unit: unit, referenceRange: range, method: method, page: page),
      uncertainReason: uncertain,
    );

MedicalDocument _doc(int id, DateTime date, List<LabResult> labs, {int personId = 1}) => MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: 'Report $id',
      fileRef: 'f$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 1),
      documentDate: date,
      personId: personId,
      labResults: labs,
    );

void main() {
  group('wrapped test name (name and result on one row, the rest of the name below)', () {
    test('the wrapped eGFR name is joined; value, unit, range and method kept', () {
      final labs = _labs(_report([
        'CREATININE 0.80 mg/dL 0.5-1 Jaffe',
        'eGFR - ESTIMATED GLOMERULAR 92.40 mL/min/1.73m² >60 CKD-EPI Formula',
        'FILTRATION RATE',
        'SODIUM 140 mmol/L 136-145 ISE (Indirect)',
      ]));
      expect(_names(labs), ['CREATININE', 'eGFR - ESTIMATED GLOMERULAR FILTRATION RATE', 'SODIUM']);
      final egfr = labs[1];
      expect((egfr.value, egfr.unit, egfr.referenceRange, egfr.method),
          ('92.40', 'mL/min/1.73m²', '>60', 'CKD-EPI Formula'));
      expect(displayTestName(egfr.testName), 'eGFR (Estimated Glomerular Filtration Rate)');
    });

    test('mixed case and a trailing specimen are joined too', () {
      final labs = _labs(_report([
        'eGFR - Estimated Glomerular 92.4 mL/min/1.73m² >60',
        'Filtration Rate, Serum',
        'Creatinine 0.8 mg/dL 0.5-1',
      ]));
      expect(_names(labs), ['eGFR - Estimated Glomerular Filtration Rate, Serum', 'Creatinine']);
    });

    test('the row keeps its page when its name is joined', () {
      final joined = joinPages([
        _report(['UREA 30 mg/dL 17-49']),
        [_header, 'eGFR - ESTIMATED GLOMERULAR 92.40 mL/min/1.73m² >60', 'FILTRATION RATE'].join('\n'),
      ]);
      final labs = _labs(joined.text, pageStartLines: joined.pageStartLines);
      expect([for (final l in labs) (l.testName, l.page)], [
        ('UREA', 1),
        ('eGFR - ESTIMATED GLOMERULAR FILTRATION RATE', 2),
      ]);
    });

    test('a method line, a panel heading or interpretation text is not joined', () {
      for (final next in [
        'Calculated',
        'CKD EPI',
        'KIDNEY FUNCTION TEST',
        'LIPID PROFILE',
        'Please correlate clinically',
        'Interpretation',
        'Method',
        'Page',
        'Sample',
      ]) {
        final labs = _labs(_report([
          'UREA 30 mg/dL 17-49',
          'eGFR - ESTIMATED GLOMERULAR 92.40 mL/min/1.73m² >60',
          next,
          'SODIUM 140 mmol/L 136-145',
        ]));
        expect(labs.map((l) => l.testName), contains('eGFR - ESTIMATED GLOMERULAR'), reason: next);
        expect(labs.map((l) => l.testName).where((n) => n.contains(next)), isEmpty, reason: next);
      }
    });

    test('the next test is not joined: a known test, or a name with its result below', () {
      final known = _labs(_report([
        'UREA 30 mg/dL 17-49',
        'SODIUM',
        'POTASSIUM 4.2 mmol/L 3.5-5.1',
      ]));
      expect(_names(known), ['UREA', 'POTASSIUM']);
      final nameAbove = _labs(_report([
        'UREA 30 mg/dL 17-49',
        'GAMMA TEST MARKER',
        '12.0 U/L 5-40',
      ]));
      expect(_names(nameAbove), ['UREA', 'GAMMA TEST MARKER']);
      // A written result on the next line is its own row.
      final urine = _labs(_report(['pH 6.0 4.6 - 8.0', 'Albumin Nil']));
      expect(_names(urine).first, 'pH');
    });

    test('lower-case text under an upper-case name is not joined', () {
      final labs = _labs(_report([
        'UREA 30 mg/dL 17-49',
        'Values rechecked',
      ]));
      expect(_names(labs), ['UREA']);
    });
  });

  group('readable names: abbreviation with its full form once', () {
    const egfr = 'eGFR (Estimated Glomerular Filtration Rate)';

    test('eGFR: abbreviation, full form, cut-off and reversed forms are one test', () {
      for (final printed in [
        'eGFR',
        'eGFR - ESTIMATED GLOMERULAR',
        '.eGFR - ESTIMATED GLOMERULAR',
        'eGFR - Estimated Glomerular Filtration Rate',
        'eGFR - ESTIMATED GLOMERULAR FILTRATION RATE , SERUM',
        'Estimated Glomerular Filtration Rate',
        'ESTIMATED GLOMERULAR FILTRATION RATE (EGFR)',
      ]) {
        expect(displayTestName(printed), egfr, reason: printed);
        expect(normalizeTestName(printed), normalizeTestName('eGFR'), reason: printed);
        expect(testGroupOf(printed), TestGroup.kidney, reason: printed);
      }
      // A panel heading naming eGFR "with creatinine" is not the eGFR row.
      expect(normalizeTestName('ESTIMATED GLOMERULAR FILTRATION RATE (EGFR) WITH CREATININE , SERUM'),
          isNot(normalizeTestName('eGFR')));
      // Too short a fragment to be sure.
      expect(normalizeTestName('eGFR - EST'), isNot(normalizeTestName('eGFR')));
    });

    test('common abbreviations', () {
      expect(displayTestName('BUN'), 'BUN (Blood Urea Nitrogen)');
      expect(displayTestName('HBA1C'), 'HbA1c (Glycated Haemoglobin)');
      expect(displayTestName('Glycated Haemoglobin'), 'HbA1c (Glycated Haemoglobin)');
      expect(displayTestName('TSH'), 'TSH (Thyroid Stimulating Hormone)');
      expect(displayTestName('SGPT (ALT)'), 'SGPT / ALT (Alanine Aminotransferase)');
      expect(normalizeTestName('ALT'), normalizeTestName('SGPT'));
      expect(normalizeTestName('Alanine Aminotransferase'), normalizeTestName('SGPT'));
      expect(displayTestName('SGOT'), 'SGOT / AST (Aspartate Aminotransferase)');
      expect(displayTestName('ALP'), 'ALP (Alkaline Phosphatase)');
      expect(displayTestName('GGTP'), 'GGT (Gamma Glutamyl Transferase)');
      expect(displayTestName('LDL Cholesterol'), 'LDL (Low-Density Lipoprotein) Cholesterol');
      expect(displayTestName('HDL'), 'HDL (High-Density Lipoprotein) Cholesterol');
      expect(displayTestName('VLDL'), 'VLDL (Very Low-Density Lipoprotein) Cholesterol');
      expect(displayTestName('MCHC'), 'MCHC (Mean Corpuscular Haemoglobin Concentration)');
      expect(displayTestName('MCH'), 'MCH (Mean Corpuscular Haemoglobin)');
      expect(displayTestName('MCV'), 'MCV (Mean Corpuscular Volume)');
      expect(displayTestName('PCV'), 'PCV (Packed Cell Volume)');
      expect(displayTestName('RBC Count'), 'RBC (Red Blood Cell) Count');
      expect(displayTestName('Total WBC Count'), 'WBC (White Blood Cell) Count');
      expect(displayTestName('ESR'), 'ESR (Erythrocyte Sedimentation Rate)');
      expect(displayTestName('FBS'), 'FBS (Fasting Blood Sugar)');
      expect(displayTestName('PPBS'), 'PPBS (Post Prandial Blood Sugar)');
      // Groups unchanged.
      expect(testGroupOf('Alanine Aminotransferase'), TestGroup.liver);
      expect(testGroupOf('Glycated Haemoglobin'), TestGroup.sugar);
      expect(testGroupOf('Total WBC Count'), TestGroup.bloodCount);
    });

    test('related but different tests stay apart', () {
      expect(normalizeTestName('Urea'), isNot(normalizeTestName('BUN')));
      expect(normalizeTestName('BUN / Creatinine Ratio'), isNot(normalizeTestName('BUN')));
      expect(normalizeTestName('Haematocrit'), isNot(normalizeTestName('PCV')));
      expect(normalizeTestName('LDL Cholesterol Direct'), isNot(normalizeTestName('LDL')));
      expect(normalizeTestName('TLC'), isNot(normalizeTestName('WBC')));
      expect(displayTestName('Urea'), 'Urea');
      expect(displayTestName('Haemoglobin'), 'Haemoglobin');
    });

    test('Health: eGFR name variants are one Kidney test; the stored names are unchanged', () {
      final docs = [
        _doc(1, DateTime(2026, 1, 1), const [
          LabResult(testName: 'eGFR', value: '90', unit: 'mL/min/1.73m²', referenceRange: '>60'),
        ]),
        _doc(2, DateTime(2026, 3, 1), const [
          LabResult(testName: 'eGFR - ESTIMATED GLOMERULAR', value: '88', unit: 'mL/min/1.73m²', referenceRange: '>60'),
        ]),
        _doc(3, DateTime(2026, 6, 1), const [
          LabResult(
              testName: 'eGFR - Estimated Glomerular Filtration Rate', value: '86', unit: 'mL/min/1.73m²', referenceRange: '>60'),
        ]),
      ];
      final v = buildTestResults(docs, now: DateTime(2026, 10, 1));
      expect(v.tests, hasLength(1));
      final t = v.tests.single;
      expect(t.name, 'eGFR (Estimated Glomerular Filtration Rate)');
      expect(t.group, TestGroup.kidney);
      expect(t.results, hasLength(3));
      expect(v.groups.single.group, TestGroup.kidney);
      expect(docs[1].labResults.single.testName, 'eGFR - ESTIMATED GLOMERULAR', reason: 'display only');
    });
  });

  group('repeats of one result in one report are merged at extraction', () {
    test('creatinine x3, BUN x2, eGFR x3 (method with and without a year) give one row each', () {
      final labs = _labs(_report([
        'UREA , SERUM 30.00 mg/dL 17-49 Calculated',
        'BLOOD UREA NITROGEN , SERUM 14.0 mg/dL 8.0 - 23.0 Calculated',
        'CREATININE 0.66 mg/dL 0.5-1 Jaffe',
        'eGFR - ESTIMATED GLOMERULAR 94.96 mL/min/1.73m² >60 CKD-EPI Formula 2021',
        'FILTRATION RATE',
        _header,
        'BUN 14.0 mg/dL 8.0 - 23.0 Calculated',
        'BUN / CREATININE RATIO 21.2 Calculated',
        'CREATININE , SERUM 0.66 mg/dL 0.5-1 Jaffe',
        'eGFR 94.96 mL/min/1.73m² >60 CKD-EPI Formula',
        _header,
        'CREATININE 0.660 mg/dL 0.5 - 1.0 Jaffe',
        'eGFR - Estimated Glomerular Filtration Rate 94.96 ml/min/1.73m2 >60 CKD-EPI Formula 2021',
      ]));
      int count(String name) => labs.where((l) => normalizeTestName(l.testName) == normalizeTestName(name)).length;
      expect(count('Creatinine'), 1);
      expect(count('BUN'), 1);
      expect(count('eGFR'), 1);
      expect(count('Urea'), 1, reason: 'urea is not BUN');
      expect(count('BUN / Creatinine Ratio'), 1, reason: 'the ratio is not creatinine');
      expect(_names(labs).first, 'UREA , SERUM');
    });

    test('the first printing keeps its page; a range or method only the repeat printed fills the gap', () {
      final merged = RecordChecks.mergeRepeatedLabs([
        _item('Creatinine', '0.66', page: 1),
        _item('Glucose', '98', page: 1),
        _item('CREATININE , SERUM', '0.66', range: '0.5-1', method: 'Jaffe', page: 3),
      ]);
      expect(merged, hasLength(2));
      final c = merged.first.value;
      expect((c.testName, c.page, c.referenceRange, c.method), ('Creatinine', 1, '0.5-1', 'Jaffe'));
    });

    test('different results, tests, specimens, units, ranges or methods stay separate', () {
      List<String> kept(List<ExtractedItem<LabResult>> rows) =>
          [for (final r in RecordChecks.mergeRepeatedLabs(rows)) '${r.value.testName}=${r.value.value} ${r.value.unit}'];
      expect(kept([_item('Creatinine', '0.66'), _item('Creatinine', '0.91')]), hasLength(2));
      expect(kept([_item('Urea', '14'), _item('BUN', '14')]), hasLength(2));
      expect(kept([_item('BUN / Creatinine Ratio', '0.8', unit: null), _item('Creatinine', '0.8', unit: null)]),
          hasLength(2));
      expect(kept([_item('Creatinine, Serum', '0.66'), _item('Creatinine, Urine', '0.66')]), hasLength(2));
      expect(kept([_item('Creatinine', '0.66'), _item('Creatinine, Urine', '0.66')]), hasLength(2));
      expect(kept([_item('Glucose', '5.5', unit: 'mmol/L'), _item('Glucose', '5.5', unit: 'mg/dL')]), hasLength(2));
      expect(kept([_item('Creatinine', '0.66', range: '0.5-1'), _item('Creatinine', '0.66', range: '0.6-1.2')]),
          hasLength(2));
      expect(kept([_item('Creatinine', '0.66', method: 'Jaffe'), _item('Creatinine', '0.66', method: 'Enzymatic')]),
          hasLength(2));
      // Equivalent spellings of the same unit, and serum / plasma, are one.
      expect(
          kept([_item('eGFR', '94', unit: 'mL/min/1.73m²'), _item('eGFR', '94.0', unit: 'ml/min/1.73 m2')]), hasLength(1));
      expect(kept([_item('TSH', '2.1', unit: 'µIU/mL'), _item('TSH', '2.1', unit: 'uIU/mL')]), hasLength(1));
      expect(kept([_item('Glucose, Serum', '98'), _item('Glucose, Plasma', '98')]), hasLength(1));
      // A row read unclearly is never merged.
      expect(kept([_item('Creatinine', '0.66'), _item('Creatinine', '0.66', uncertain: 'unclear')]), hasLength(2));
    });

    test('a file that looks like several reports is never merged across them', () {
      final text = [
        'Testville Diagnostics', 'Laboratory Report', 'Date: 12/08/2026', _header, 'CREATININE 0.80 mg/dL 0.5-1',
        'Testville Diagnostics', 'Laboratory Report', 'Date: 12/09/2026', _header, 'CREATININE 0.80 mg/dL 0.5-1',
      ].join('\n');
      expect(_labs(text).where((l) => l.testName == 'CREATININE'), hasLength(2));
    });

    test('identical results in two separate reports are both kept, per person', () {
      const row = LabResult(testName: 'CREATININE', value: '0.8', unit: 'mg/dL', referenceRange: '0.5-1');
      final amma = [_doc(1, DateTime(2026, 1, 1), const [row]), _doc(2, DateTime(2026, 6, 1), const [row])];
      final appa = [_doc(3, DateTime(2026, 6, 1), const [row], personId: 2)];
      final v = buildTestResults(amma, now: DateTime(2026, 10, 1));
      expect(v.tests.single.results, hasLength(2));
      expect(v.tests.single.results.map((e) => e.document.personId).toSet(), {1});
      expect(buildTestResults(appa, now: DateTime(2026, 10, 1)).tests.single.results, hasLength(1));
    });

    test('saved duplicate rows are shown once, without a note, and never deleted', () {
      final saved = _doc(1, DateTime(2026, 6, 1), const [
        LabResult(testName: 'CREATININE', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1', page: 1),
        LabResult(testName: 'eGFR - ESTIMATED GLOMERULAR', value: '94.96', unit: 'mL/min/1.73m²', method: 'CKD-EPI Formula 2021', page: 1),
        LabResult(testName: 'CREATININE , SERUM', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1', page: 1),
        LabResult(testName: 'eGFR', value: '94.96', unit: 'mL/min/1.73m²', method: 'CKD-EPI Formula', page: 1),
        LabResult(testName: 'CREATININE', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1', page: 1),
      ]);
      final shown = labRowsForDisplay(saved.labResults);
      expect(shown.map((d) => (d.index, d.note)), [(0, null), (1, null)]);
      expect(saved.labResults, hasLength(5));
      final v = buildTestResults([saved], now: DateTime(2026, 10, 1));
      expect(v.tests.map((t) => t.results.length), [1, 1]);
    });
  });
}
