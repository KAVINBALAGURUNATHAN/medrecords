import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/evidence_box.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/grounding_validator.dart';
import 'package:medrecords/features/processing/domain/hybrid_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/features/processing/domain/section_classifier.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/features/trends/domain/lab_trends.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';

// Synthetic text and values only.

const _fixture = 'test/fixtures/synthetic_text/2026-03-14_lab_report_multipage_chain.txt';
const _fixturePages = [1, 35, 58, 92];
const _header = 'Test Name Result Unit Bio. Ref. Interval Method';

const _ckdRows = [
  'G1 & G2 Normal ≥ 60',
  'G3a Mildly to moderately decreased 45–59',
  'G3b Moderately to severely decreased 30-44',
  'G4 Severely decreased 15-29',
  'G5 Kidney failure < 15',
];

// Line endings normalised: a checkout may give the fixture CRLF endings.
String _read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

ExtractedRecord _rules(String text, {ExtractionContext context = const ExtractionContext()}) =>
    const RuleBasedMedicalExtractor().extractRecord(text, const DocumentClassifier().classify(text), context: context);

List<String> _names(ExtractedRecord r) => [for (final i in r.labResults) i.value.testName];

List<SectionDecision> _classify(String text, {List<int> pages = const [], Set<String> low = const {}, double q = 1}) =>
    const SectionClassifier().classify(text, pageStartLines: pages, lowConfidenceLines: low, ocrQuality: q);

SectionDecision _tableOf(List<SectionDecision> ds) => ds.singleWhere((d) => d.bestGuess == SectionKind.referenceTable);

/// A result table followed directly by the CKD table: no "Comment:" and no
/// table header.
String _noHeadingReport({List<String> after = const []}) => [
      'Testville Diagnostics',
      'Patient Name : Test Person',
      _header,
      'CREATININE 0.72 mg/dL 0.5-1 Jaffe',
      'eGFR 88.10 mL/min/1.73m2 >60 CKD-EPI Formula',
      ..._ckdRows,
      ...after,
    ].join('\n');

void main() {
  group('rules and thresholds', () {
    test('the thresholds are the approved constants', () {
      expect(SectionRules.acceptAt, 0.75);
      expect(SectionRules.reviewAt, 0.45);
      expect(SectionRules.featureCap, 0.35);
      expect(SectionClassifier.acceptAt, SectionRules.acceptAt);
      expect(SectionClassifier.reviewAt, SectionRules.reviewAt);
      // Every feature has a family, and no single weight exceeds the cap.
      for (final w in [
        SectionRules.p1ValueHeader, SectionRules.p3MeasuredWithUnit, SectionRules.t1TableHeader, //
        SectionRules.t2CategoryCodes, SectionRules.t4IntervalOnly, SectionRules.r1RangeLabel,
      ]) {
        expect(w, lessThanOrEqualTo(SectionRules.featureCap));
      }
      expect(SectionRules.families.keys, containsAll(['P1', 'P7', 'T1', 'T8', 'R1', 'R5']));
    });

    test('OCR-tolerant vocabulary: folded letters and one edit', () {
      expect(SectionClassifier.vocabularyGroups('Test Name Resu1t Unit Bio. Ref. lnterval Method'),
          containsAll(['name', 'value', 'unit', 'range', 'method']));
      expect(SectionClassifier.vocabularyGroups('GFR Categ0ry Descriptlon'), contains('table'));
      expect(SectionClassifier.vocabularyGroups('Resutl'), contains('value'), reason: 'transposition');
      expect(SectionClassifier.vocabularyGroups('Haemoglobin'), isEmpty);
    });
  });

  group('1. multi-page fixture (CKD table under Comment:)', () {
    final text = _read(_fixture);
    const context = ExtractionContext(pageStartLines: _fixturePages);

    test('eGFR 88.10 is the only eGFR result; no G rows are results', () {
      final r = _rules(text, context: context);
      final names = _names(r);
      expect(names.where((n) => n.toLowerCase().contains('egfr')), hasLength(1));
      final egfr = r.labResults.firstWhere((i) => i.value.testName.toLowerCase().contains('egfr')).value;
      expect(egfr.value, '88.10');
      expect(egfr.referenceRange, '>60');
      expect(names.where((n) => RegExp(r'^G\d').hasMatch(n)), isEmpty);
    });

    test('the CKD table is one reference section, auto-accepted, kept verbatim on page 3', () {
      final table = _tableOf(_classify(text, pages: _fixturePages));
      expect(table.autoAccepted, isTrue);
      expect(table.confidence, greaterThanOrEqualTo(SectionRules.acceptAt));
      final r = _rules(text, context: context);
      final ref = r.referenceSections.single;
      expect(ref.isUncertain, isFalse);
      expect(ref.value.page, 3);
      expect(ref.value.title, contains('Comment:'));
      for (final row in _ckdRows) {
        expect(ref.value.body, contains(row));
        expect(text, contains(row), reason: 'verbatim');
      }
    });
  });

  group('2. same table without Comment: or header', () {
    test('still auto-accepted, and results after it are still read', () {
      final text = _noHeadingReport(after: ['SODIUM 139 mmol/L 136-145 ISE', 'POTASSIUM 4.2 mmol/L 3.5-5.1 ISE']);
      final table = _tableOf(_classify(text));
      expect(table.autoAccepted, isTrue, reason: '${table.confidence} ${table.evidence}');
      final r = _rules(text);
      final names = _names(r);
      expect(names.where((n) => RegExp(r'^G\d').hasMatch(n)), isEmpty);
      expect(names, containsAll(['SODIUM', 'POTASSIUM']));
      expect(r.referenceSections, hasLength(1));
    });
  });

  group('3. leak regressions', () {
    test('G5 / Kidney failure / A1 / A3 rows are never lab results', () {
      final text = [
        'Testville Diagnostics',
        _header,
        'eGFR 52 mL/min/1.73m2 >60 CKD-EPI',
        'URINE ALBUMIN CREATININE RATIO 45 mg/g <30 Calculated',
        'Interpretation:',
        'GFR Category GFR Range',
        'G1 Normal or high >=90 mL/min/1.73m2',
        'G2 Mildly decreased 60-89 mL/min/1.73m2',
        'G3a Mildly to moderately decreased 45-59 mL/min/1.73m2',
        'G5 <15 mL/min/1.73m2',
        'Kidney failure <15 mL/min/1.73m²',
        '',
        'Albuminuria Category ACR Range',
        'A1 Normal to mildly increased <30 mg/g',
        'A2 Moderately increased 30-300 mg/g',
        'A3 >300 mg/g',
      ].join('\n');
      final names = _names(_rules(text));
      for (final leak in ['G5', 'Kidney failure', 'A1', 'A3', 'G1', 'G2', 'G3a', 'A2']) {
        expect(names.where((n) => n.startsWith(leak)), isEmpty, reason: '$leak in $names');
      }
      expect(names.any((n) => n.startsWith('eGFR')), isTrue);
      expect(names.any((n) => n.startsWith('URINE ALBUMIN')), isTrue);
    });
  });

  group('4. hybrid: an AI-only "G3a 45-59" row', () {
    test('is moved out of the results when the table is sure', () async {
      final text = _noHeadingReport();
      final ai = ExtractedRecord(
        type: const ExtractedField.found(DocumentType.labReport),
        labResults: const [
          ExtractedItem(LabResult(testName: 'G3a', value: '45-59')),
          ExtractedItem(LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL', referenceRange: '0.5-1')),
        ],
      );
      final out = await HybridMedicalExtractor(rules: const RuleBasedMedicalExtractor(), llm: _Fixed(ai)).extract(text);
      expect(_names(out.record).where((n) => n.startsWith('G3a')), isEmpty);
      expect(out.record.referenceSections, isNotEmpty);
      // And directly through the checks.
      final checked = RecordChecks.apply(ai, text);
      expect(_names(checked), ['CREATININE']);
    });

    test('is flagged (kept, uncertain) when the table is only probable', () {
      const text = 'Testville Diagnostics\nG1 >=90\nG3a 45-59';
      const ai = ExtractedRecord(
        type: ExtractedField.found(DocumentType.labReport),
        labResults: [ExtractedItem(LabResult(testName: 'G3a', value: '45-59'))],
      );
      final checked = RecordChecks.apply(ai, text);
      expect(checked.labResults.single.uncertainReason, RecordChecks.maybeReferenceTableReason);
    });
  });

  group('5. mixed report: CBC + eGFR + CKD table with no heading', () {
    test('CBC and eGFR stay; the table is reference information', () {
      final text = [
        'Testville Diagnostics',
        'Test Name Result Unit Bio. Ref. Interval',
        'Haemoglobin 13.2 g/dL 13.0-17.0',
        'WBC 7.5 10^3/µl 4.0-11.0',
        'Platelets 250 10^3/µl 150-410',
        'eGFR 92 mL/min/1.73m2 >60',
        'G1 Normal or high >=90',
        'G2 Mildly decreased 60-89',
        'G3a Mildly to moderately decreased 45-59',
        'G3b Moderately to severely decreased 30-44',
        'G4 Severely decreased 15-29',
        'G5 Kidney failure <15',
      ].join('\n');
      final ds = _classify(text);
      expect(ds.where((d) => d.bestGuess == SectionKind.patientResult && d.autoAccepted), isNotEmpty);
      expect(_tableOf(ds).autoAccepted, isTrue);
      final r = _rules(text);
      final names = _names(r);
      expect(names, containsAll(['Haemoglobin', 'WBC', 'Platelets', 'eGFR']));
      expect(names.where((n) => RegExp(r'^G\d').hasMatch(n)), isEmpty);
      expect(r.referenceSections.single.value.body, contains('G5 Kidney failure <15'));
    });
  });

  group('6. the same table on pages 2 and 4', () {
    test('kept once, at page 2; the repeated eGFR is left to the repeat merge', () {
      final page = [
        _header,
        'eGFR 88.10 mL/min/1.73m2 >60 CKD-EPI Formula',
        'Comment:',
        'GFR Category Description GFR Range',
        ..._ckdRows,
      ];
      final lines = [
        'Testville Diagnostics', 'Patient Name : Test Person', 'Page 1 of 4', // page 1
        ...page, 'Page 2 of 4', // page 2 (line 4)
        'Testville Diagnostics', 'Page 3 of 4', // page 3
        ...page, 'Page 4 of 4', // page 4
      ];
      final text = lines.join('\n');
      final p2 = 4, p3 = 4 + page.length + 1, p4 = p3 + 2;
      final context = ExtractionContext(pageStartLines: [1, p2, p3, p4]);
      final r = _rules(text, context: context);
      expect(r.referenceSections, hasLength(1));
      expect(r.referenceSections.single.value.page, 2);
      final egfr = r.labResults.where((i) => i.value.testName.startsWith('eGFR')).toList();
      expect(egfr, hasLength(1), reason: 'merged by mergeRepeatedLabs (same report)');
      expect(egfr.single.value.page, 2);
    });
  });

  group('7. OCR errors', () {
    test('"Resu1t" / "lnterval" header reads as a result header', () {
      const text = 'Test Name Resu1t Unit Bio. Ref. lnterval Method\nCREATININE 0.72 mg/dL 0.5-1 Jaffe\n'
          'SODIUM 139 mmol/L 136-145 ISE';
      final d = _classify(text).single;
      expect(d.section.headerRow, startsWith('Test Name'));
      expect(d.bestGuess, SectionKind.patientResult);
      expect(d.evidence, contains('P1'));
    });

    test('"GFR Categ0ry Descriptlon" header reads as a table header', () {
      final text = ['GFR Categ0ry Descriptlon', ..._ckdRows].join('\n');
      final d = _tableOf(_classify(text));
      expect(d.evidence, contains('T1'));
      expect(d.autoAccepted, isTrue);
    });

    test('30% or more low-confidence lines: the table is only suggested (review)', () {
      final text = _noHeadingReport();
      final sure = _tableOf(_classify(text));
      expect(sure.autoAccepted, isTrue);
      final low = _tableOf(_classify(text, low: {_ckdRows[0], _ckdRows[1]}));
      expect(low.needsReview, isTrue, reason: '${low.confidence}');
      final poor = _tableOf(_classify(text, q: 0.5));
      expect(poor.needsReview, isTrue);
      // Through the checks: rows in it are flagged, not moved.
      final rows = _rules(text, context: ExtractionContext(lowConfidenceLines: {_ckdRows[0], _ckdRows[1]}));
      expect(rows.referenceSections.single.isUncertain, isTrue);
    });
  });

  group('8. ambiguous', () {
    test('"G1 >=90 / G2 60-89" with no context: review, flagged not moved', () {
      const text = 'G1 >=90\nG2 60-89';
      final d = _tableOf(_classify(text));
      expect(d.needsReview, isTrue, reason: '${d.confidence}');
      const record = ExtractedRecord(
        type: ExtractedField.found(DocumentType.labReport),
        labResults: [ExtractedItem(LabResult(testName: 'G2', value: '60-89'))],
      );
      final checked = RecordChecks.apply(record, text);
      expect(checked.labResults.single.value.testName, 'G2');
      expect(checked.labResults.single.uncertainReason, RecordChecks.maybeReferenceTableReason);
      expect(checked.referenceSections.single.isUncertain, isTrue);
    });

    test('a lone "Normal 13-17" is uncertain', () {
      final d = _classify('Normal 13-17').single;
      expect(d.kind, SectionKind.uncertain);
      expect(d.confidence, lessThan(SectionRules.reviewAt));
    });
  });

  group('9. one keyword is never enough', () {
    for (final (label, text) in [
      ('heading only', 'Interpretation:\nPlease correlate clinically with the history of the patient.'),
      ('table header only', 'GFR Category Description'),
      ('one code row', 'G3a Mildly to moderately decreased'),
      ('one interval', 'Kidney failure < 15'),
      ('one descriptor with a value', 'Desirable 180'),
      ('a range label', 'Reference range: 13-17'),
    ]) {
      test(label, () {
        for (final d in _classify(text)) {
          expect(d.confidence < SectionRules.acceptAt || d.bestGuess == SectionKind.other, isTrue,
              reason: '$label: ${d.bestGuess} ${d.confidence} ${d.evidence}');
        }
      });
    }
  });

  group('10. hard veto', () {
    test('a measured eGFR 52 under the Result header next to G rows is never moved', () {
      final text = [
        _header,
        'eGFR 52 mL/min/1.73m2 >60 CKD-EPI',
        'G1 Normal or high >=90',
        'G2 Mildly decreased 60-89',
        'G3a Mildly to moderately decreased 45-59',
      ].join('\n');
      final r = _rules(text);
      expect(_names(r), contains('eGFR'));
      // Even when an extractor reports the row on a table line, it stays.
      const record = ExtractedRecord(
        type: ExtractedField.found(DocumentType.labReport),
        labResults: [ExtractedItem(LabResult(testName: 'eGFR', value: '52', unit: 'mL/min/1.73m2', referenceRange: '>60'))],
      );
      expect(_names(RecordChecks.apply(record, text)), ['eGFR']);
      final egfrLine = 'G3a measured 40 mL/min/1.73m2';
      final mixed = ['GFR Category Description GFR Range', ..._ckdRows, egfrLine].join('\n');
      const inTable = ExtractedRecord(
        type: ExtractedField.found(DocumentType.labReport),
        labResults: [ExtractedItem(LabResult(testName: 'G3a measured', value: '40', unit: 'mL/min/1.73m2'))],
      );
      final checked = RecordChecks.apply(inTable, mixed);
      expect(checked.labResults, hasLength(1), reason: 'vetoed: a measured value with a known unit');
    });
  });

  group('11. ranges printed below a result', () {
    test('Male / Female lines become the range, uncertain; never picked by sex', () {
      const text = 'Testville Diagnostics\nHaemoglobin 13.2 g/dL\nMale: 13-17\nFemale: 12-15\n\n\nThank you';
      const record = ExtractedRecord(
        type: ExtractedField.found(DocumentType.labReport),
        patientSex: ExtractedField.found('F'),
        labResults: [ExtractedItem(LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL'))],
      );
      final checked = RecordChecks.apply(record, text);
      final row = checked.labResults.single;
      expect(row.value.referenceRange, 'Male: 13-17; Female: 12-15');
      expect(row.uncertainReason, RecordChecks.rangeBelowResultReason);
      expect(checked.referenceSections, isEmpty);
    });

    test('an existing range is never replaced', () {
      const text = 'Haemoglobin 13.2 g/dL\nMale: 13-17\nFemale: 12-15';
      const record = ExtractedRecord(
        type: ExtractedField.found(DocumentType.labReport),
        labResults: [ExtractedItem(LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL', referenceRange: '12-16'))],
      );
      final row = RecordChecks.apply(record, text).labResults.single;
      expect(row.value.referenceRange, '12-16');
      expect(row.isUncertain, isFalse);
    });
  });

  group('12. source and page links', () {
    test('reference sections carry the page and the line they start on', () {
      final text = _read(_fixture);
      final ref = _rules(text, context: const ExtractionContext(pageStartLines: _fixturePages)).referenceSections.single;
      final lines = text.split('\n');
      expect(lines[ref.value.firstLine! - 1], 'Comment:');
      expect(ref.value.page, 3);
    });

    test('labPages is unchanged by the line refactor', () {
      final text = _read(_fixture);
      final locator = PageLocator(text, _fixturePages);
      const rows = [
        LabResult(testName: 'SODIUM', value: '139'),
        LabResult(testName: 'ALBUMIN', value: '4.10'),
        LabResult(testName: 'Not in text', value: '1'),
      ];
      expect(locator.labPages(rows), [2, 4, null]);
      expect(locator.labLines(rows), [37, 95, null]);
      expect(PageLocator(text, const []).labPages(rows), [null, null, null]);
      expect(PageLocator(text, const []).labLines(rows), [37, 95, null]);
    });
  });

  group('14. Health, trends and the doctor summary ignore reference sections', () {
    test('identical with and without them', () {
      final labs = [
        const LabResult(testName: 'eGFR', value: '88.10', unit: 'mL/min/1.73m2', referenceRange: '>60'),
        const LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL', referenceRange: '0.5-1'),
      ];
      MedicalDocument doc(int id, DateTime date, {bool refs = false}) => MedicalDocument(
            id: id,
            type: DocumentType.labReport,
            title: 'Report $id',
            fileRef: 'f$id.pdf',
            fileKind: DocumentFileKind.pdf,
            createdAt: DateTime(2026, 9, 1),
            documentDate: date,
            personId: 1,
            labResults: labs,
            referenceSections: refs ? [ReferenceSection(body: _ckdRows.join('\n'), page: 3)] : const [],
          );
      List<MedicalDocument> docs({required bool refs}) =>
          [doc(1, DateTime(2026, 3, 14), refs: refs), doc(2, DateTime(2026, 8, 1), refs: refs)];
      String trends(List<MedicalDocument> d) =>
          [for (final t in buildLabTrends(d)) '${t.name}|${t.unit}|${t.points.length}'].join(',');
      String tests(List<MedicalDocument> d) => [
            for (final t in buildTestResults(d, now: DateTime(2026, 10, 1)).tests) t.toString(),
          ].join(',');
      String summary(List<MedicalDocument> d) => [
            for (final t in DoctorSummary.build(documents: d, subject: PersonFilter.all, now: DateTime(2026, 10, 1))
                .labTests)
              t.toString(),
          ].join(',');
      expect(trends(docs(refs: true)), trends(docs(refs: false)));
      expect(trends(docs(refs: true)), isNot(contains('G1')));
      expect(buildTestResults(docs(refs: true), now: DateTime(2026, 10, 1)).tests.length,
          buildTestResults(docs(refs: false), now: DateTime(2026, 10, 1)).tests.length);
      expect(tests(docs(refs: true)).length, tests(docs(refs: false)).length);
      expect(summary(docs(refs: true)), summary(docs(refs: false)));
    });
  });

  group('15. idempotence (with the repeat merge)', () {
    test('applying the checks twice gives the same record', () {
      for (final (text, pages) in [
        (_read(_fixture), _fixturePages),
        (_noHeadingReport(after: ['SODIUM 139 mmol/L 136-145 ISE']), const <int>[]),
        ('Haemoglobin 13.2 g/dL\nMale: 13-17\nFemale: 12-15', const <int>[]),
      ]) {
        final context = ExtractionContext(pageStartLines: pages);
        final once = _rules(text, context: context);
        final twice = RecordChecks.apply(once, text, context: context);
        String show(ExtractedRecord r) => [
              for (final i in r.labResults)
                '${i.value.testName}|${i.value.value}|${i.value.unit}|${i.value.referenceRange}|${i.value.page}|${i.uncertainReason}',
              for (final s in r.referenceSections) '${s.value.title}|${s.value.body}|${s.value.page}|${s.uncertainReason}',
            ].join('\n');
        expect(show(twice), show(once));
      }
    });
  });

  group('18. cloud images (no text)', () {
    test('"G3a 45-59" says it may be a reference table; real results keep their reason', () {
      final x = DocumentProcessingService.fromImages(
        {
          'document_type': 'lab_report',
          'lab_results': [
            {'test_name': 'G3a', 'value': '45-59'},
            {'test_name': 'Haemoglobin', 'value': '13.2', 'unit': 'g/dL', 'reference_range': '13-17'},
          ],
        },
        const EvidenceIndex(),
      );
      final labs = x.record.labResults;
      expect(labs.first.uncertainReason, RecordChecks.maybeReferenceTableReason);
      expect(labs.last.uncertainReason, isNot(RecordChecks.maybeReferenceTableReason));
      expect(labs.last.isUncertain, isTrue);
    });

    test('looksLikeReferenceEntry', () {
      expect(SectionClassifier.looksLikeReferenceEntry(const LabResult(testName: 'G3a')), isTrue);
      expect(SectionClassifier.looksLikeReferenceEntry(const LabResult(testName: 'Kidney failure', value: '<15')), isTrue);
      expect(SectionClassifier.looksLikeReferenceEntry(const LabResult(testName: 'Category', value: '45-59')), isTrue);
      expect(SectionClassifier.looksLikeReferenceEntry(const LabResult(testName: 'Haemoglobin', value: '13.2')), isFalse);
      expect(SectionClassifier.looksLikeReferenceEntry(const LabResult(testName: 'CRP', value: '<0.5')), isFalse);
    });
  });

  group('19. no fabrication', () {
    test('every reference line and every attached range is text of the report', () {
      for (final text in [
        _read(_fixture),
        _noHeadingReport(),
        'Haemoglobin 13.2 g/dL\nMale: 13-17\nFemale: 12-15',
      ]) {
        final r = _rules(text);
        final lines = text.split('\n').map((l) => l.trim()).toSet();
        for (final s in r.referenceSections) {
          for (final l in s.value.body.split('\n')) {
            expect(lines, contains(l));
          }
        }
        final g = GroundingValidator(text);
        for (final i in r.labResults) {
          for (final part in (i.value.referenceRange ?? '').split('; ')) {
            if (part.isNotEmpty) expect(g.inSource(part), isTrue, reason: part);
          }
        }
        // Nothing the classifier adds is a result: no new names.
        expect(r.labResults.every((i) => g.inSource(i.value.testName.split(' ').first)), isTrue);
      }
    });

    test('parseReferenceRows shows a table only when every row parses', () {
      final rows = parseReferenceRows(['GFR Category Description GFR Range', ..._ckdRows].join('\n'))!;
      expect(rows, hasLength(5));
      expect(rows.first.code, 'G1 & G2');
      expect(rows.first.description, 'Normal');
      expect(rows.last.interval, '< 15');
      expect(parseReferenceRows('G1 Normal ≥ 60\nPlease correlate clinically'), isNull);
    });
  });
}

class _Fixed implements MedicalInfoExtractor {
  _Fixed(this.record);
  final ExtractedRecord record;
  @override
  String get name => 'fixed';
  @override
  bool get sendsDataOffDevice => false;
  @override
  Future<ExtractorOutput> extract(String text, {ExtractionContext context = const ExtractionContext()}) async =>
      ExtractorOutput(record: record);
}
