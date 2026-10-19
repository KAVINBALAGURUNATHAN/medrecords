import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/widgets/document_card.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/grounding_validator.dart';
import 'package:medrecords/features/processing/domain/hybrid_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/trends/domain/lab_trends.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';

// Phases A-C: dates, duplicate lab rows, page provenance, the hybrid merge
// cases and grounding. All documents are SYNTHETIC (fictional people,
// clinics and places).

/// An extractor returning a hand-built record (no grounding of its own), to
/// test the merge's own checks.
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

class _Canned implements LlmClient {
  _Canned(this.reply, {this.delay});
  final String reply;
  final Duration? delay;
  @override
  bool get isCloud => false;
  @override
  String get displayName => 'canned';
  @override
  int get maxInputChars => 10000;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    if (delay case final d?) await Future<void>.delayed(d);
    return reply;
  }
}

const _rules = RuleBasedMedicalExtractor();

Future<ExtractorOutput> _merge(String text, ExtractedRecord rules, ExtractedRecord llm) =>
    HybridMedicalExtractor(rules: _Fixed(rules), llm: _Fixed(llm)).extract(text);

const _rx = '''
Sunrise Testville Clinic
Prescription
Doctor: Dr. Asha Testdoc
Patient: Test Person
Date: 27/11/2025
Tab Metformin 500 mg 1-0-1 after food x 30 days
Signed: Dr. Omar Specimen''';

ExtractedRecord _rec({
  ExtractedField<String> doctor = const ExtractedField.missing(),
  ExtractedField<String> hospital = const ExtractedField.missing(),
  ExtractedField<DateTime> date = const ExtractedField.missing(),
  List<ExtractedItem<LabResult>> labs = const [],
  List<ExtractedItem<Medicine>> meds = const [],
}) => ExtractedRecord(
  type: const ExtractedField.found(DocumentType.prescription),
  patientName: const ExtractedField.found('Test Person'),
  doctor: doctor,
  hospital: hospital,
  date: date,
  labResults: labs,
  medicines: meds,
);

void main() {
  // ------------------------------------------------------------- Phase A.1
  group('A1 document date is never the import date', () {
    test('rules: no date written -> MISSING (not today)', () async {
      final out = await _rules.extract('Testville Clinic\nPrescription\nDr. A. Testdoc\nTab Cetirizine 10 mg HS');
      expect(out.record.date.isMissing, isTrue);
      expect(out.record.date.value, isNull);
    });

    test('processing service: no date written -> MISSING', () async {
      final s = DocumentProcessingService(
        textExtractor: _Text('Testville Clinic\nPrescription\nTab Cetirizine 10 mg HS'),
        documents: _Repo(),
        fingerprinter: (_) async => 'h',
      );
      final o = await s.analyze('x.pdf', DocumentFileKind.pdf);
      expect(o.record.date.isMissing, isTrue);
    });

    test('hybrid: an AI date not written in the document is dropped', () async {
      final out = await _merge(_rx, _rec(), _rec(date: ExtractedField.found(DateTime(2026, 10, 1))));
      expect(out.record.date.isMissing, isTrue);
      expect(out.decisions['date']!.validation, DecisionValidation.rejected);
    });

    test('ambiguous 03/04/2026 is UNCERTAIN', () async {
      final out = await _rules.extract('Testville Clinic\nPrescription\nDate: 03/04/2026\nTab Cetirizine 10 mg HS');
      expect(out.record.date.isUncertain, isTrue);
      final written = RuleBasedMedicalExtractor.datesWritten('Date: 03/04/2026');
      expect(written[DateTime(2026, 4, 3)], isTrue);
      expect(written[DateTime(2026, 3, 4)], isTrue, reason: 'the swapped reading is also offered, unsure');
    });
  });

  // ------------------------------------------------------------- Phase A.2
  group('A2 duplicate lab tests', () {
    const hb = LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL', referenceRange: '13 - 17', page: 1);

    test('an identical repeat is collapsed into one row with a note; all rows kept', () {
      final rows = [hb, const LabResult(testName: 'HAEMOGLOBIN', value: '13.2', unit: 'g/dL', page: 1)];
      final shown = labRowsForDisplay(rows);
      expect(shown, hasLength(1));
      expect(shown.single.note, 'Printed twice in this report');
      expect(rows, hasLength(2), reason: 'stored rows are never removed');
    });

    test('provenance note names the other page', () {
      final rows = [hb, const LabResult(testName: 'Glucose', value: '98', unit: 'mg/dL', page: 2), hb.withPage(3)];
      final shown = labRowsForDisplay(rows);
      expect(shown.map((d) => d.result.testName), ['Haemoglobin', 'Glucose']);
      expect(shown.first.note, 'Page 1 · Also printed on page 3');
      expect(shown.last.note, 'Page 2');
    });

    test('same name, different value: both shown', () {
      final rows = [hb, const LabResult(testName: 'Haemoglobin', value: '12.1', unit: 'g/dL', page: 1)];
      expect(isSameLabResult(rows[0], rows[1]), isFalse);
      final shown = labRowsForDisplay(rows);
      expect(shown, hasLength(2));
      expect(shown.first.note, 'Another result for this test is listed too');
    });

    test('same name and value, different unit: both shown', () {
      final rows = [
        const LabResult(testName: 'Glucose', value: '5.5', unit: 'mmol/L'),
        const LabResult(testName: 'Glucose', value: '5.5', unit: 'mg/dL'),
      ];
      expect(labRowsForDisplay(rows), hasLength(2));
    });

    test('different specimen or method is a different measurement, with a hint', () {
      final specimens = [
        const LabResult(testName: 'Glucose, Serum', value: 'Nil'),
        const LabResult(testName: 'Glucose, Urine', value: 'Nil'),
      ];
      final shown = labRowsForDisplay(specimens);
      expect(shown, hasLength(2));
      expect(shown.map((d) => d.note), ['Specimen: Serum', 'Specimen: Urine']);
      final methods = [
        const LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', method: 'Jaffe'),
        const LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', method: 'Enzymatic'),
      ];
      expect(labRowsForDisplay(methods).map((d) => d.note), ['Method: Jaffe', 'Method: Enzymatic']);
    });

    test('card summary and trends count an exact repeat once', () {
      MedicalDocument doc(int id, DateTime date, List<LabResult> labs) => MedicalDocument(
        id: id,
        type: DocumentType.labReport,
        title: 'Report $id',
        fileRef: 'f$id.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 9, 1),
        documentDate: date,
        labResults: labs,
      );
      final first = doc(1, DateTime(2026, 1, 1), [hb, hb.withPage(3)]);
      final card = cardLabRows(first);
      expect(card.rows, hasLength(1));
      expect(card.more, 0);
      final trends = buildLabTrends([
        first,
        doc(2, DateTime(2026, 6, 1), [hb]),
      ]);
      expect(trends.single.points, hasLength(2), reason: 'one point per report');
    });
  });

  // ------------------------------------------------------------- Phase A.3
  group('A3 page provenance', () {
    test('joinPages records where each page starts', () {
      final joined = joinPages(['Page one\nHaemoglobin 13.2 g/dL', 'Glucose 98 mg/dL', 'Haemoglobin 13.2 g/dL']);
      expect(joined.text.split('\n')[joined.pageStartLines[1] - 1], 'Glucose 98 mg/dL');
      expect(joined.text.split('\n')[joined.pageStartLines[2] - 1], 'Haemoglobin 13.2 g/dL');
    });

    test('rules: rows get the page they were printed on; a repeat gets its own page', () async {
      final joined = joinPages([
        'Brightpath Testville Diagnostics\nLaboratory Report\nPatient Name: Test Person\nCollected: 12 Aug 2026\n'
            'Haemoglobin 13.2 g/dL 13.0 - 17.0',
        'Fasting Blood Sugar 110 mg/dL 70 - 100',
        'Haemoglobin 13.2 g/dL 13.0 - 17.0',
      ]);
      final out = await _rules.extract(joined.text, context: ExtractionContext(pageStartLines: joined.pageStartLines));
      final labs = out.record.labResults.map((i) => i.value).toList();
      expect(labs.map((t) => (t.testName, t.page)), [
        ('Haemoglobin', 1),
        ('Fasting Blood Sugar', 2),
        ('Haemoglobin', 3),
      ]);
      expect(labRowsForDisplay(labs).first.note, 'Page 1 · Also printed on page 3');
    });

    test('rules: a value printed in several panels gives one row per printing, never more', () async {
      // Synthetic, shaped like a real kidney report: BUN in two panels,
      // creatinine in three, eGFR with its name wrapped over two lines.
      const header = 'Test Name Result Unit Bio. Ref. Interval Method';
      String page(List<String> lines) => lines.join('\n');
      final joined = joinPages([
        page([
          'Testville Diagnostics', 'Laboratory Report', 'Patient Name: Test Person', 'Collected: 12 Aug 2026',
          header, 'UREA. , SERUM 30.00 mg/dL 17-49 Calculated',
          'BLOOD UREA NITROGEN , SERUM 14.0 mg/dL 8.0 - 23.0 Calculated',
          header, 'BUN/CREATININE RATIO , SERUM',
          'BLOOD UREA NITROGEN 14.0 mg/dL 8.0 - 23.0 Calculated',
          'CREATININE 0.80 mg/dL 0.5-1 Jaffe',
          '.eGFR - ESTIMATED GLOMERULAR', 'FILTRATION RATE', '88.10 mL/min/1.73m² >60 CKD-EPI Formula 2021',
          header, 'CREATININE , SERUM 0.80 mg/dL 0.5-1 Jaffe',
        ]),
        page([header, 'SODIUM 140 mmol/L 136-145 ISE (Indirect)']),
        page([
          header, 'ESTIMATED GLOMERULAR FILTRATION RATE (EGFR) WITH CREATININE , SERUM',
          'CREATININE 0.80 mg/dL 0.5-1 Jaffe',
          'eGFR - ESTIMATED GLOMERULAR', 'FILTRATION RATE', '88.10 mL/min/1.73m² >60 CKD-EPI Formula 2021',
        ]),
      ]);
      final out = await _rules.extract(joined.text, context: ExtractionContext(pageStartLines: joined.pageStartLines));
      final labs = out.record.labResults.map((i) => i.value).toList();
      int printed(String key) => labs.where((t) => normalizeTestName(t.testName) == key).length;
      expect(printed(normalizeTestName('Blood Urea Nitrogen')), 2);
      expect(printed(normalizeTestName('Creatinine')), 3);
      expect(printed(normalizeTestName('eGFR - ESTIMATED GLOMERULAR FILTRATION RATE')), 2);
      // Every row knows its page, wrapped names included.
      expect(labs.where((t) => t.page == null), isEmpty);
      expect([for (final t in labs) if (normalizeTestName(t.testName) == normalizeTestName('Creatinine')) t.page], [1, 1, 3]);
      // Shown once each, with the transparent note.
      final shown = labRowsForDisplay(labs);
      final creatinine = shown.where((d) => normalizeTestName(d.result.testName) == normalizeTestName('Creatinine')).single;
      expect(creatinine.note, 'Page 1 · Also printed on page 3');
      final bun = shown.where((d) => normalizeTestName(d.result.testName) == normalizeTestName('Blood Urea Nitrogen')).single;
      expect(bun.note, 'Page 1 · Printed twice in this report');
      final egfr = shown.where((d) => d.result.testName.contains('eGFR')).single;
      expect(egfr.note, 'Page 1 · Also printed on page 3');
    });

    test('LLM rows get the page of the line their value is on', () {
      final joined = joinPages(['Lab Report\nCollected: 12 Aug 2026', 'Serum Creatinine 0.9 mg/dL 0.6 - 1.2']);
      final x = LlmMedicalExtractor.ground(
        {
          'lab_results': [
            {'test_name': 'Serum Creatinine', 'value': '0.9', 'unit': 'mg/dL', 'reference_range': '0.6 - 1.2'},
          ],
        },
        joined.text,
        context: ExtractionContext(pageStartLines: joined.pageStartLines),
      );
      expect(x.record.labResults.single.value.page, 2);
    });

    test('pages unknown -> null, never guessed', () async {
      final out = await _rules.extract('Lab Report\nHaemoglobin 13.2 g/dL 13.0 - 17.0');
      expect(out.record.labResults.single.value.page, isNull);
    });
  });

  // --------------------------------------------------------------- Phase B
  group('B hybrid merge cases', () {
    test('case 1: both equal (after normalisation) -> FOUND', () async {
      final out = await _merge(
        _rx,
        _rec(doctor: const ExtractedField.found('Dr. Asha Testdoc')),
        _rec(doctor: const ExtractedField.found('DR ASHA TESTDOC')),
      );
      expect(out.record.doctor.isFound, isTrue);
      expect(out.decisions['doctor']!.source, DecisionSource.both);
    });

    test('case 2: rules only, written -> kept FOUND; not written -> UNCERTAIN', () async {
      final ok = await _merge(_rx, _rec(doctor: const ExtractedField.found('Dr. Asha Testdoc')), _rec());
      expect(ok.record.doctor.isFound, isTrue);
      final odd = await _merge(_rx, _rec(doctor: const ExtractedField.found('Dr. Joined Acrosslines')), _rec());
      expect(odd.record.doctor.isUncertain, isTrue);
    });

    test('case 3: AI only, written -> kept; not written -> MISSING, never shown', () async {
      final kept = await _merge(_rx, _rec(), _rec(hospital: const ExtractedField.found('Sunrise Testville Clinic')));
      expect(kept.record.hospital.value, 'Sunrise Testville Clinic');
      final dropped = await _merge(_rx, _rec(), _rec(hospital: const ExtractedField.found('Apollo Hospital')));
      expect(dropped.record.hospital.isMissing, isTrue);
      expect(dropped.rejectedValues, greaterThanOrEqualTo(1));
    });

    test('case 3 for list items: an unwritten AI lab row / medicine / dosage is dropped', () async {
      final out = await _merge(
        _rx,
        _rec(meds: const [ExtractedItem(Medicine(name: 'Metformin'))]),
        _rec(
          meds: const [
            ExtractedItem(Medicine(name: 'Metformin', dosage: '850 mg')),
            ExtractedItem(Medicine(name: 'Tab Glimepiride 2 mg')),
          ],
          labs: const [ExtractedItem(LabResult(testName: 'HbA1c', value: '7.2', unit: '%'))],
        ),
      );
      expect(out.record.medicines.map((m) => m.value.name), ['Metformin']);
      expect(out.record.medicines.single.value.dosage, isNull, reason: '"850 mg" is not in the document');
      expect(out.record.labResults, isEmpty);
    });

    test('case 4: only one candidate written -> that one, disagreement recorded', () async {
      final out = await _merge(
        _rx,
        _rec(doctor: const ExtractedField.found('Dr. Someone Else')),
        _rec(doctor: const ExtractedField.found('Dr. Asha Testdoc')),
      );
      expect(out.record.doctor.value, 'Dr. Asha Testdoc');
      expect(out.decisions['doctor']!.source, DecisionSource.llm);
      expect(out.decisions['doctor']!.note, contains('conflict'));
    });

    test('case 4: both written -> UNCERTAIN, rules value kept, the AI one named in the reason', () async {
      final out = await _merge(
        _rx,
        _rec(doctor: const ExtractedField.found('Dr. Asha Testdoc')),
        _rec(doctor: const ExtractedField.found('Dr. Omar Specimen')),
      );
      expect(out.record.doctor.isUncertain, isTrue);
      expect(out.record.doctor.value, 'Dr. Asha Testdoc');
      expect(out.record.doctor.reason, contains('Dr. Omar Specimen'));
    });

    test('case 4: neither written -> UNCERTAIN rules value, the unwritten AI value never shown', () async {
      final out = await _merge(
        _rx,
        _rec(doctor: const ExtractedField.found('Dr. Rule Reading')),
        _rec(doctor: const ExtractedField.found('Dr. Invented Name')),
      );
      expect(out.record.doctor.isUncertain, isTrue);
      expect(out.record.doctor.value, 'Dr. Rule Reading');
      expect(out.record.doctor.reason, isNot(contains('Invented')));
    });

    test('case 4 for dates: written vs unwritten -> the written date', () async {
      final out = await _merge(
        _rx,
        _rec(date: ExtractedField.found(DateTime(2025, 11, 27))),
        _rec(date: ExtractedField.found(DateTime(2026, 1, 10))),
      );
      expect(out.record.date.value, DateTime(2025, 11, 27));
      expect(out.decisions['date']!.note, contains('only one date'));
    });

    test('lab rows are matched by normalised name, per-row merge; never by "more fields"', () async {
      const text = 'Lab Report\nHaemoglobin 13.2 g/dL 13.0 - 17.0\nHbA1c 6.1 %\nHaemoglobin 12.9 g/dL (repeat)';
      final out = await _merge(
        text,
        _rec(
          labs: const [ExtractedItem(LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL'))],
        ),
        _rec(
          labs: const [
            ExtractedItem(
              LabResult(testName: 'Haemoglobin', value: '12.9', unit: 'g/dL', referenceRange: '13.0 - 17.0'),
            ),
            ExtractedItem(LabResult(testName: 'HbA1c', value: '6.1', unit: '%')),
          ],
        ),
      );
      final labs = out.record.labResults;
      expect(labs.map((t) => t.value.testName), ['Haemoglobin', 'HbA1c']);
      // Both 13.2 and 12.9 are written: the row is UNCERTAIN with the other reading named.
      expect(labs.first.value.value, '13.2');
      expect(labs.first.uncertainReason, contains('12.9'));
      expect(labs.first.value.referenceRange, '13.0 - 17.0', reason: 'a written AI sub-value fills a gap');
      expect(labs.last.isUncertain, isFalse);
    });

    test('malformed LLM output: rules only, flagged as malformed', () async {
      final out = await HybridMedicalExtractor(
        rules: _rules,
        llm: StructuredLlmMedicalExtractor(_Canned('{"doctor": {"value": "Dr. A'), name: 'LLM'),
      ).extract(_rx);
      expect(out.llmFailure, LlmFailure.malformed);
      expect(out.fallbackReason, isNotNull);
      expect(out.record.medicines, isNotEmpty);
    });

    test('LLM timeout: rules only, flagged as timeout, no crash', () async {
      final out = await HybridMedicalExtractor(
        rules: _rules,
        llm: StructuredLlmMedicalExtractor(_Canned('{}', delay: const Duration(seconds: 2)), name: 'LLM'),
        llmTimeout: const Duration(milliseconds: 20),
      ).extract(_rx);
      expect(out.llmFailure, LlmFailure.timeout);
      expect(out.record.doctor.value, isNotNull);
    });

    test(
      'production cloud reading is merged with the rules (rules values kept, invented hospital never shown)',
      () async {
        final s = DocumentProcessingService(
          textExtractor: _Text(_rx),
          documents: _Repo(),
          fingerprinter: (_) async => 'h',
          cloudReader: _Reader(),
        );
        final first = await s.analyze('x.pdf', DocumentFileKind.pdf);
        final o = await s.analyzeWithCloud(first, path: 'x.pdf', kind: DocumentFileKind.pdf);
        expect(o.record.doctor.value, 'Dr. Asha Testdoc');
        expect(o.record.hospital.value, isNot(contains('Apollo')));
        expect(o.record.medicines.map((m) => m.value.name).join(), contains('Metformin'));
        expect(o.rejectedAiValues, greaterThanOrEqualTo(1));
      },
    );
  });

  // --------------------------------------------------------------- Phase C
  group('C grounding', () {
    final v = GroundingValidator(_rx);

    test("user's examples", () {
      expect(v.inSource('Metformin 500 mg'), isTrue);
      expect(v.inSource('Apollo Hospital'), isFalse);
      final dates = RuleBasedMedicalExtractor.datesWritten(_rx);
      expect(dates[DateTime(2025, 11, 27)], isFalse, reason: '27/11/2025 is written (and not ambiguous)');
      expect(dates.containsKey(DateTime(2026, 10, 1)), isFalse, reason: '01/10/2026 is not written');
      // 27-Nov-2025 and 27/11/2025 are the same calendar date.
      expect(RuleBasedMedicalExtractor.datesWritten('Date: 27-Nov-2025').keys, contains(DateTime(2025, 11, 27)));
    });

    test('numbers match as whole numbers ("5" never matches "500")', () {
      expect(v.inSource('5 mg'), isFalse);
      expect(v.inSource('50 mg'), isFalse);
      expect(v.inSource('500 mg'), isTrue);
    });

    test('OCR digit look-alikes (O/0, l/1) are an OCR variant, never exact', () {
      final ocr = GroundingValidator('Tab Metformin 5O0 mg l-0-1');
      expect(ocr.check('Metformin 500 mg'), GroundingMatch.ocrVariant);
      expect(ocr.check('1-0-1'), GroundingMatch.ocrVariant);
      expect(ocr.check('Metformin 50 mg'), GroundingMatch.none);
    });

    test('an LLM value matching only through look-alikes is UNCERTAIN', () {
      final x = LlmMedicalExtractor.ground(
        {
          'medicines': [
            {'name': 'Metformin', 'dosage': '500 mg'},
          ],
          'lab_results': [
            {'test_name': 'Glucose', 'value': '100', 'unit': 'mg/dL'},
          ],
        },
        'Tab Metformin 5O0 mg\nGlucose 1OO mg/dL',
        context: const ExtractionContext(fromOcr: true),
      );
      expect(x.record.medicines.single.value.dosage, '500 mg');
      expect(x.record.medicines.single.isUncertain, isTrue);
      expect(x.record.labResults.single.isUncertain, isTrue);
    });

    test('LLM hallucinated name is rejected', () {
      final x = LlmMedicalExtractor.ground({
        'doctor': {'value': 'Dr. Not Written', 'evidence': 'Dr. Not Written'},
      }, _rx);
      expect(x.record.doctor.isMissing, isTrue);
      expect(x.rejectedValues, 1);
    });

    test('deterministic checks: future date, follow-up before the date', () {
      final now = DateTime(2026, 10, 6);
      final r = RecordChecks.apply(
        ExtractedRecord(
          type: const ExtractedField.found(DocumentType.prescription),
          date: ExtractedField.found(DateTime(2027, 6, 1)),
          followUpDate: ExtractedField.found(DateTime(2027, 5, 1)),
        ),
        '',
        now: now,
      );
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, RecordChecks.futureDateReason);
      expect(r.followUpDate.isUncertain, isTrue);
      expect(r.followUpDate.reason, RecordChecks.followUpBeforeReason);
      // An appointment slip's date is the (future) appointment: no flag.
      final slip = RecordChecks.apply(
        ExtractedRecord(
          type: const ExtractedField.found(DocumentType.appointment),
          date: ExtractedField.found(DateTime(2027, 6, 1)),
        ),
        '',
        now: now,
      );
      expect(slip.date.isFound, isTrue);
    });

    test('deterministic checks: lab value, unit and range', () {
      final src = GroundingValidator('Glucose High mg/dL 70 - 100\nUrea 30 qq/zz 15 40');
      expect(
        RecordChecks.labRowProblem(
          const LabResult(testName: 'Glucose', value: 'High', unit: 'mg/dL', referenceRange: '70 - 100'),
          src,
        ),
        RecordChecks.notANumberReason,
      );
      expect(
        RecordChecks.labRowProblem(const LabResult(testName: 'Urea', value: '30', unit: 'mmol/xx'), src),
        RecordChecks.unknownUnitReason,
      );
      expect(
        RecordChecks.labRowProblem(const LabResult(testName: 'Urea', value: '30', referenceRange: '15 40'), src),
        RecordChecks.oddRangeReason,
      );
      expect(
        RecordChecks.labRowProblem(
          const LabResult(testName: 'HBsAg', value: 'Non Reactive', referenceRange: 'Non Reactive'),
          src,
        ),
        isNull,
      );
      expect(
        RecordChecks.labRowProblem(
          const LabResult(testName: 'Glucose', value: '98', unit: 'mg/dL', referenceRange: '70 - 100'),
          src,
        ),
        isNull,
      );
    });
  });
}

// ---------------------------------------------------------------- fakes

class _Text implements DocumentTextExtractor {
  _Text(this.text);
  final String text;
  @override
  Future<TextExtractionResult> extract(
    String path,
    DocumentFileKind kind, {
    void Function(String status)? onProgress,
  }) async =>
      TextExtractionResult(text: text, method: ExtractionMethod.pdfText, pageCount: 1, pageStartLines: const [1]);
}

class _Repo implements DocumentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Cloud reply: the doctor as written, an invented hospital, no medicines.
class _Reader implements CloudDocumentReader {
  @override
  Future<CloudReadResult> readText(String text) async => CloudReadResult(
    provider: 'gemini',
    model: 'test-model',
    reply: jsonDecode(
      jsonEncode({
        'document_type': {'status': 'FOUND', 'value': 'prescription'},
        'doctor': {'status': 'FOUND', 'value': 'Dr. Asha Testdoc', 'evidence': 'Doctor: Dr. Asha Testdoc'},
        'hospital': {'status': 'FOUND', 'value': 'Apollo Hospital', 'evidence': 'Apollo Hospital'},
      }),
    ) as Map<String, Object?>,
  );

  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) => throw UnimplementedError();

  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) => throw UnimplementedError();

  @override
  Future<String?> providerName() async => null;
}
