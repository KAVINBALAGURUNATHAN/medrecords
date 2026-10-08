import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/grounding_validator.dart';
import 'package:medrecords/features/processing/domain/hybrid_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';

// All documents below are SYNTHETIC: fictional people, clinics and places.

// ------------------------------------------------------------------ helpers

/// One field of the structured reply: {"status","value","evidence"}.
Map<String, Object?> _f(String? v, [String? ev, String status = 'FOUND']) => v == null
    ? {'status': 'MISSING', 'value': null, 'evidence': null}
    : {'status': status, 'value': v, 'evidence': ev ?? v};

Map<String, Object?> _med(
  String name, {
  String? strength,
  String? frequency,
  String? duration,
  String? instructions,
  String? evidence,
  String status = 'FOUND',
}) => {
  'name': name,
  'strength': strength,
  'dosage': null,
  'frequency': frequency,
  'duration': duration,
  'instructions': instructions,
  'evidence': evidence ?? name,
  'status': status,
};

Map<String, Object?> _lab(String name, String? value, {String? unit, String? range, String status = 'FOUND'}) => {
  'test_name': name,
  'value': value,
  'unit': unit,
  'reference_range': range,
  'evidence': '$name ${value ?? ''}',
  'status': status,
};

/// A complete reply in the structured schema; every field MISSING unless
/// given.
Map<String, Object?> _reply({
  String type = 'prescription',
  String typeStatus = 'FOUND',
  Map<String, Object?>? doctor,
  Map<String, Object?>? patient,
  Map<String, Object?>? hospital,
  Map<String, Object?>? date,
  Map<String, Object?>? followUpDate,
  Map<String, Object?>? followUpInterval,
  Map<String, Object?>? diagnosis,
  Map<String, Object?>? advice,
  List<Object> medicines = const [],
  List<Object> labs = const [],
  Map<String, Object?>? imaging,
}) => {
  'document_type': {'status': typeStatus, 'value': type},
  'doctor': doctor ?? _f(null),
  'patient': patient ?? _f(null),
  'hospital': hospital ?? _f(null),
  'document_date': date ?? _f(null),
  'follow_up_date': followUpDate ?? _f(null),
  'follow_up_interval': followUpInterval ?? _f(null),
  'diagnosis': diagnosis ?? _f(null),
  'advice': advice ?? _f(null),
  'medicines': medicines,
  'lab_results': labs,
  'imaging': imaging,
};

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

/// An extractor returning a hand-built record (simulates an extractor whose
/// output did not go through grounding, to test the merge's own checks).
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

class _Throwing implements MedicalInfoExtractor {
  @override
  String get name => 'throwing';
  @override
  bool get sendsDataOffDevice => false;
  @override
  Future<ExtractorOutput> extract(String text, {ExtractionContext context = const ExtractionContext()}) =>
      throw StateError('rules crashed');
}

/// An LLM that never answers (a hung model).
class _Never implements MedicalInfoExtractor {
  @override
  String get name => 'never';
  @override
  bool get sendsDataOffDevice => false;
  @override
  Future<ExtractorOutput> extract(String text, {ExtractionContext context = const ExtractionContext()}) =>
      Completer<ExtractorOutput>().future;
}

const _rules = RuleBasedMedicalExtractor();

HybridMedicalExtractor _hybrid(String reply, {Duration? delay, Duration? timeout, MedicalInfoExtractor? rules}) =>
    HybridMedicalExtractor(
      rules: rules ?? _rules,
      llm: StructuredLlmMedicalExtractor(_Canned(reply, delay: delay), name: 'LLM'),
      llmTimeout: timeout,
    );

Future<ExtractorOutput> _run(
  String text,
  Map<String, Object?> reply, {
  ExtractionContext context = const ExtractionContext(),
  MedicalInfoExtractor? rules,
}) => _hybrid(jsonEncode(reply), rules: rules).extract(text, context: context);

bool _today(DateTime? d) {
  final n = appNow();
  return d != null && d.year == n.year && d.month == n.month && d.day == n.day;
}

ExtractedItem<Medicine>? _medNamed(ExtractedRecord r, String key) =>
    r.medicines.where((m) => m.value.name.toLowerCase().contains(key.toLowerCase())).firstOrNull;

// ---------------------------------------------------------------- documents

const _cleanRx = '''
Sunrise Testville Clinic
Prescription
Doctor: Dr. Asha Testdoc
Patient: Test Person
Date: 15 Sep 2026
Diagnosis: Type 2 diabetes mellitus
Rx
Tab Metformin 500 mg 1-0-1 after food x 30 days
Tab Amlodipine 5 mg OD x 30 days
Review on 15 Oct 2026''';

Map<String, Object?> _cleanRxReply() => _reply(
  doctor: _f('Dr. Asha Testdoc', 'Doctor: Dr. Asha Testdoc'),
  patient: _f('Test Person', 'Patient: Test Person'),
  hospital: _f('Sunrise Testville Clinic'),
  date: _f('2026-09-15', 'Date: 15 Sep 2026'),
  followUpDate: _f('2026-10-15', 'Review on 15 Oct 2026'),
  diagnosis: _f('Type 2 diabetes mellitus', 'Diagnosis: Type 2 diabetes mellitus'),
  medicines: [
    _med('Metformin', strength: '500 mg', frequency: '1-0-1', duration: 'x 30 days', instructions: 'after food'),
    _med('Amlodipine', strength: '5 mg', frequency: 'OD', duration: 'x 30 days'),
  ],
);

const _messyRx = '''
TESTVILLE  CARE CLINIC , Sampletown
Dr . R . Samplename  MBBS MD
Pt : Test Person   34/M
C/O fever x 3 days
Rx
1) Tab Paracetamol 650  1-0-1  x 3d
2) Syp Ascoril 5ml  TDS
Adv : plenty of fluids
Review after 5 days''';

const _labReport = '''
Brightpath Testville Diagnostics
Laboratory Report
Patient Name: Test Person
Ref. by: Dr. Neel Fictional
Collected: 12 Aug 2026
Test Name Result Unit Reference Range
Haemoglobin 12.8 g/dL 13.0 - 17.0
Fasting Blood Sugar 110 mg/dL 70 - 100
Serum Creatinine 0.9 mg/dL 0.6 - 1.2''';

const _imagingReport = '''
Clearview Testville Imaging Centre
Radiology Report
Patient Name: Test Person
Date: 03 Jul 2026
X-Ray Chest PA view
Findings:
Lung fields are clear. Heart size is normal.
Impression:
Normal chest radiograph.
Radiologist: Dr. Tara Placeholder''';

// -------------------------------------------------------------------- tests

void main() {
  group('HybridMedicalExtractor', () {
    test('1 clean prescription: rules and LLM agree, everything FOUND', () async {
      final out = await _run(_cleanRx, _cleanRxReply());
      final r = out.record;
      expect(r.type.value, DocumentType.prescription);
      expect(r.type.isFound, isTrue);
      expect(r.doctor.value, 'Dr. Asha Testdoc');
      expect(r.doctor.isFound, isTrue);
      expect(r.patientName.value, 'Test Person');
      expect(r.hospital.value, 'Sunrise Testville Clinic');
      expect(r.date.value, DateTime(2026, 9, 15));
      expect(r.date.isFound, isTrue);
      expect(r.followUpDate.value, DateTime(2026, 10, 15));
      expect(r.diagnosis.value, 'Type 2 diabetes mellitus');
      expect(r.diagnosis.isFound, isTrue);
      expect(r.medicines, hasLength(2), reason: 'agreeing medicines are merged, not duplicated');
      expect(_medNamed(r, 'Metformin'), isNotNull);
      expect(_medNamed(r, 'Amlodipine'), isNotNull);
      expect(out.fallbackReason, isNull);
      expect(out.decisions['doctor']!.source, DecisionSource.both);
      expect(out.decisions['date']!.source, DecisionSource.both);
      expect(out.decisions['medicines']!.source, DecisionSource.both);
    });

    test('2 messy prescription: shorthand and spacing handled, nothing invented', () async {
      final out = await _run(
        _messyRx,
        _reply(
          doctor: _f('Dr . R . Samplename'),
          patient: _f('Test Person', 'Pt : Test Person'),
          // C/O is a symptom, not a diagnosis.
          diagnosis: _f('fever', 'C/O fever x 3 days'),
          advice: _f('plenty of fluids', 'Adv : plenty of fluids'),
          followUpInterval: _f('5 days', 'Review after 5 days'),
          medicines: [
            _med('Paracetamol', strength: '650', frequency: '1-0-1', duration: 'x 3d'),
            _med('Ascoril', strength: '5ml', frequency: 'TDS'),
          ],
        ),
      );
      final r = out.record;
      expect(r.type.value, DocumentType.prescription);
      expect(r.doctor.value, contains('Samplename'));
      expect(r.patientName.value, 'Test Person');
      expect(r.diagnosis.isMissing, isTrue, reason: 'symptoms are never a diagnosis');
      expect(r.date.isMissing, isTrue, reason: 'no date is written');
      expect(r.medicines, hasLength(2));
      expect(_medNamed(r, 'Paracetamol')!.value.dosage, contains('650'));
      expect(_medNamed(r, 'Ascoril'), isNotNull);
    });

    group('3 prescription without a "Prescription" heading', () {
      test('type FOUND when the document has keyword support', () async {
        // One "Tab" line: some prescription evidence, not enough for the rules
        // classifier to be confident on its own.
        const text = 'Patient: Test Person\nTab Pantoprazole 40 mg';
        final out = await _run(
          text,
          _reply(
            patient: _f('Test Person'),
            medicines: [_med('Pantoprazole', strength: '40 mg')],
          ),
        );
        expect(out.record.type.value, DocumentType.prescription);
        expect(out.record.type.isFound, isTrue);
        expect(out.decisions['type']!.source, DecisionSource.llm);
        expect(out.decisions['type']!.note, 'keyword support');
      });

      test('type UNCERTAIN when nothing in the text supports it', () async {
        const text = 'Patient: Test Person\nPantoprazole 40 mg';
        final out = await _run(text, _reply(patient: _f('Test Person')));
        expect(out.record.type.isUncertain, isTrue);
        expect(out.record.type.value, DocumentType.prescription, reason: 'offered as a suggestion only');
        expect(out.decisions['type']!.validation, DecisionValidation.uncertain);
      });
    });

    test('4 lab report: rows merged, values kept as written', () async {
      final out = await _run(
        _labReport,
        _reply(
          type: 'lab_report',
          patient: _f('Test Person'),
          doctor: _f('Dr. Neel Fictional'),
          hospital: _f('Brightpath Testville Diagnostics'),
          date: _f('2026-08-12', 'Collected: 12 Aug 2026'),
          labs: [
            _lab('Haemoglobin', '12.8', unit: 'g/dL', range: '13.0 - 17.0'),
            _lab('Fasting Blood Sugar', '110', unit: 'mg/dL', range: '70 - 100'),
            _lab('Serum Creatinine', '0.9', unit: 'mg/dL', range: '0.6 - 1.2'),
          ],
        ),
      );
      final r = out.record;
      expect(r.type.value, DocumentType.labReport);
      expect(r.type.isFound, isTrue);
      expect(r.date.value, DateTime(2026, 8, 12));
      expect(r.labResults, hasLength(3), reason: 'agreeing rows are not duplicated');
      final hb = r.labResults.firstWhere((t) => t.value.testName.contains('Haemoglobin')).value;
      expect(hb.value, '12.8');
      expect(hb.unit, 'g/dL');
      expect(r.medicines, isEmpty, reason: 'mg/dL lab rows are not medicines');
      expect(out.decisions['labResults']!.source, DecisionSource.both);
    });

    test('5 imaging report', () async {
      final out = await _run(
        _imagingReport,
        _reply(
          type: 'imaging',
          patient: _f('Test Person'),
          doctor: _f('Dr. Tara Placeholder'),
          date: _f('2026-07-03', 'Date: 03 Jul 2026'),
          imaging: {
            'scan_type': 'X-Ray',
            'body_part': 'Chest',
            'findings': 'Lung fields are clear. Heart size is normal.',
            'impression': 'Normal chest radiograph.',
            'status': 'FOUND',
          },
        ),
      );
      final r = out.record;
      expect(r.type.value, DocumentType.scan);
      expect(r.imaging.value, isNotNull);
      expect(r.imaging.value!.impression, contains('Normal chest radiograph'));
      expect(r.date.value, DateTime(2026, 7, 3));
      expect(r.diagnosis.isFound, isFalse, reason: 'a normal impression is not a diagnosis');
      expect(out.decisions['imaging']!.validation, isNot(DecisionValidation.rejected));
    });

    test('6 missing doctor: MISSING, never invented', () async {
      const text = 'Testville Health Clinic\nPatient: Test Person\nDate: 01 Sep 2026\nTab Cetirizine 10 mg HS x 5 days';
      final out = await _run(
        text,
        _reply(
          patient: _f('Test Person'),
          doctor: _f('Dr. Invented Name'), // not in the text
          medicines: [_med('Cetirizine', strength: '10 mg', frequency: 'HS')],
        ),
      );
      expect(out.record.doctor.isMissing, isTrue);
      expect(out.record.doctor.value, isNull);
      expect(out.decisions['doctor']!.validation, DecisionValidation.missing);
    });

    test('7 missing date: document date null, never today', () async {
      const text = 'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS';
      final now = appNow();
      final todayWritten = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
      final out = await _run(
        text,
        _reply(
          doctor: _f('Dr. Lena Mockwell'),
          date: _f(
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
            todayWritten,
          ),
        ),
      );
      expect(out.record.date.value, isNull);
      expect(out.record.date.isMissing, isTrue);
      expect(_today(out.record.date.value), isFalse);
      expect(out.record.doctor.value, 'Dr. Lena Mockwell');
    });

    test('8 ambiguous date 05/06/2026 is UNCERTAIN', () async {
      const text =
          'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nDate: 05/06/2026\nTab Cetirizine 10 mg HS';
      final out = await _run(text, _reply(doctor: _f('Dr. Lena Mockwell'), date: _f('2026-06-05', 'Date: 05/06/2026')));
      expect(out.record.date.isUncertain, isTrue);
      expect(out.record.date.isFound, isFalse);
    });

    test('9 LLM hallucinated doctor is not shown', () async {
      // The text has no doctor at all; rules find none.
      const text = 'Testville Health Clinic\nPatient: Test Person\nDate: 01 Sep 2026\nTab Cetirizine 10 mg HS';
      final out = await _run(
        text,
        _reply(patient: _f('Test Person'), doctor: _f('Dr. Phantom Doctorname', 'Dr. Phantom Doctorname')),
      );
      expect(out.record.doctor.value, isNull);
      expect(out.rejectedValues, greaterThanOrEqualTo(1));
      // Also when an ungrounded LLM value reaches the merge directly.
      final out2 = await HybridMedicalExtractor(
        rules: _rules,
        llm: _Fixed(
          const ExtractedRecord(
            type: ExtractedField.found(DocumentType.prescription),
            patientName: ExtractedField.found('Test Person'),
            doctor: ExtractedField.found('Dr. Phantom Doctorname'),
          ),
        ),
      ).extract(text);
      expect(out2.record.doctor.value, isNull);
      expect(out2.decisions['doctor']!.validation, DecisionValidation.rejected);
    });

    test('10 LLM hallucinated date is not shown', () async {
      const text = 'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS';
      final out = await _run(text, _reply(doctor: _f('Dr. Lena Mockwell'), date: _f('2026-03-14', 'Date: 14/03/2026')));
      expect(out.record.date.value, isNull);
      expect(out.record.date.isMissing, isTrue);
    });

    group('11 LLM hallucinated diagnosis', () {
      test('unlabelled text is not a diagnosis', () async {
        const text =
            'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nC/O cough and fever\nTab Cetirizine 10 mg HS';
        final out = await _run(
          text,
          _reply(doctor: _f('Dr. Lena Mockwell'), diagnosis: _f('cough and fever', 'C/O cough and fever')),
        );
        expect(out.record.diagnosis.isMissing, isTrue);
      });

      test('a diagnosis not in the text is not shown', () async {
        const text =
            'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS';
        final out = await _run(
          text,
          _reply(doctor: _f('Dr. Lena Mockwell'), diagnosis: _f('Allergic rhinitis', 'Diagnosis: Allergic rhinitis')),
        );
        expect(out.record.diagnosis.isMissing, isTrue);
        expect(out.decisions['diagnosis']!.validation, DecisionValidation.missing);
      });
    });

    test('12 rules and LLM agree: source both', () async {
      final out = await _run(_cleanRx, _cleanRxReply());
      for (final f in ['doctor', 'patient', 'hospital', 'date', 'diagnosis']) {
        expect(out.decisions[f]!.source, DecisionSource.both, reason: f);
        expect(out.decisions[f]!.validation, DecisionValidation.grounded, reason: f);
      }
    });

    test('13 rules find a value the LLM misses: kept, source rules', () async {
      final reply = _cleanRxReply()..['patient'] = _f(null);
      final out = await _run(_cleanRx, reply);
      expect(out.record.patientName.value, 'Test Person');
      expect(out.record.patientName.isFound, isTrue);
      expect(out.decisions['patient']!.source, DecisionSource.rules);
    });

    group('14 LLM finds a value the rules miss', () {
      final rulesWithoutDoctor = _Fixed(
        const ExtractedRecord(
          type: ExtractedField.found(DocumentType.prescription),
          patientName: ExtractedField.found('Test Person'),
        ),
      );

      test('kept when written in the document, source llm', () async {
        final out = await _run(_cleanRx, _cleanRxReply(), rules: rulesWithoutDoctor);
        expect(out.record.doctor.value, 'Dr. Asha Testdoc');
        expect(out.decisions['doctor']!.source, DecisionSource.llm);
        expect(out.decisions['doctor']!.validation, DecisionValidation.grounded);
      });

      test('dropped when not in the document', () async {
        final out = await HybridMedicalExtractor(
          rules: rulesWithoutDoctor,
          llm: _Fixed(
            const ExtractedRecord(
              type: ExtractedField.found(DocumentType.prescription),
              doctor: ExtractedField.found('Dr. Nowhere Unwritten'),
              patientName: ExtractedField.found('Test Person'),
            ),
          ),
        ).extract(_cleanRx);
        expect(out.record.doctor.isMissing, isTrue);
        expect(out.decisions['doctor']!.validation, DecisionValidation.rejected);
      });
    });

    group('15 rules and LLM disagree', () {
      test('both written in the document: UNCERTAIN', () async {
        // Two doctors on the page: the treating one and the one who signed.
        const text =
            'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nDate: 01 Sep 2026\n'
            'Tab Cetirizine 10 mg HS\nSigned: Dr. Omar Specimen';
        final out = await _run(text, _reply(doctor: _f('Dr. Omar Specimen'), patient: _f('Test Person')));
        expect(out.record.doctor.isUncertain, isTrue);
        expect(out.record.doctor.isFound, isFalse);
        expect(out.decisions['doctor']!.source, DecisionSource.both);
      });

      test('only one written in the document: that one wins', () async {
        final out = await HybridMedicalExtractor(
          rules: _rules,
          llm: _Fixed(
            const ExtractedRecord(
              type: ExtractedField.found(DocumentType.prescription),
              doctor: ExtractedField.found('Dr. Someone Else'),
              patientName: ExtractedField.found('Test Person'),
            ),
          ),
        ).extract(_cleanRx);
        expect(out.record.doctor.value, 'Dr. Asha Testdoc');
        expect(out.record.doctor.isFound, isTrue);
        expect(out.decisions['doctor']!.source, DecisionSource.rules);
      });
    });

    test('16 both miss a field: MISSING, source none', () async {
      final out = await _run(_cleanRx, _cleanRxReply());
      expect(out.record.department.isMissing, isTrue);
      expect(out.decisions['department']!.source, DecisionSource.none);
      expect(out.decisions['department']!.validation, DecisionValidation.missing);
      expect(out.record.imaging.isMissing, isTrue);
      expect(out.decisions['imaging']!.source, DecisionSource.none);
    });

    test('the user skips a slow AI: rules result straight away', () async {
      final skip = Completer<void>();
      final pending = HybridMedicalExtractor(rules: _rules, llm: _Never(), skipLlm: skip.future).extract(_cleanRx);
      skip.complete();
      final out = await pending.timeout(const Duration(seconds: 5));
      expect(out.fallbackReason, contains('chose not to wait'));
      expect(out.record.medicines, isNotEmpty);
    });

    group('fallback to the rules', () {
      Future<void> expectRulesFallback(ExtractorOutput out) async {
        final rulesOnly = (await _rules.extract(_cleanRx)).record;
        expect(out.fallbackReason, isNotNull);
        expect(out.record.doctor.value, rulesOnly.doctor.value);
        expect(out.record.date.value, rulesOnly.date.value);
        expect(out.record.medicines.length, rulesOnly.medicines.length);
        expect(out.decisions['doctor']!.source, DecisionSource.rules);
        // Missing in the rules record -> recorded as missing, not grounded.
        expect(out.record.department.isMissing, isTrue);
        expect(out.decisions['department']!.validation, DecisionValidation.missing);
      }

      test('17 malformed JSON falls back without throwing', () async {
        final out = await _hybrid('{"doctor": {"status": "FOUND", "value": "Dr. Asha').extract(_cleanRx);
        await expectRulesFallback(out);
        expect(out.fallbackReason, contains('could not read'));
      });

      test('18 timeout falls back', () async {
        final out = await _hybrid(
          jsonEncode(_cleanRxReply()),
          delay: const Duration(seconds: 2),
          timeout: const Duration(milliseconds: 50),
        ).extract(_cleanRx);
        await expectRulesFallback(out);
        expect(out.fallbackReason, contains('too long'));
      });

      test('19 empty response falls back', () async {
        final empty = await _hybrid('').extract(_cleanRx);
        await expectRulesFallback(empty);
        final emptyObject = await _hybrid('{}').extract(_cleanRx);
        await expectRulesFallback(emptyObject);
        expect(emptyObject.fallbackReason, contains('nothing usable'));
      });

      test('rules throwing still gives a valid result', () async {
        final out = await _run(_cleanRx, _cleanRxReply(), rules: _Throwing());
        expect(out.fallbackReason, isNotNull);
        expect(out.record.doctor.value, 'Dr. Asha Testdoc', reason: 'grounded AI values remain');
        expect(out.record.date.value, DateTime(2026, 9, 15));
      });

      test('rules and LLM both failing still give a valid empty result', () async {
        final out = await _hybrid('not json', rules: _Throwing()).extract(_cleanRx);
        expect(out.fallbackReason, isNotNull);
        expect(out.record.fieldCount, 0);
        expect(out.record.type.isUncertain, isTrue);
      });
    });

    group('20 OCR typo', () {
      const ocrText =
          'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nRx\nTab Metforrnin 500 mg 1-0-1';
      const ocr = ExtractionContext(fromOcr: true);

      test('LLM correction is UNCERTAIN and keeps the document spelling', () async {
        final out = await _run(
          ocrText,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            medicines: [_med('Metformin', strength: '500 mg', frequency: '1-0-1', evidence: 'Tab Metformin 500 mg')],
          ),
          context: ocr,
        );
        final meds = out.record.medicines;
        expect(meds.any((m) => m.value.name == 'Metformin'), isFalse, reason: 'never shows the corrected spelling');
        final m = _medNamed(out.record, 'Metforrnin');
        expect(m, isNotNull);
        expect(m!.isUncertain, isTrue);
        expect(meds, hasLength(1), reason: 'the corrected and written names are the same medicine');
      });

      test('LLM correction alone (rules miss it) is still UNCERTAIN, never FOUND', () async {
        final out = await _run(
          ocrText,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            medicines: [_med('Metformin', strength: '500 mg')],
          ),
          context: ocr,
          rules: _Fixed(const ExtractedRecord(type: ExtractedField.found(DocumentType.prescription))),
        );
        final m = out.record.medicines.single;
        expect(m.value.name, 'Metforrnin');
        expect(m.isUncertain, isTrue);
      });

      test('different digits never match ("50 mg" vs "500 mg")', () async {
        final v = GroundingValidator(ocrText, fromOcr: true);
        expect(v.check('Metforrnin 50 mg'), GroundingMatch.none);
        expect(v.check('Metformin 50 mg'), GroundingMatch.none);
        expect(v.inSource('50 mg'), isFalse);
        final out = await _run(
          ocrText,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            medicines: [_med('Metformin', strength: '50 mg')],
          ),
          context: ocr,
        );
        for (final m in out.record.medicines) {
          expect(m.value.dosage, isNot('50 mg'));
        }
      });
    });

    test('"Tab. X" (rules) and "X" (LLM) are one medicine, never duplicated', () async {
      const text = 'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nRx\n'
          '1) Tab. Telmisartan 40 mg   1-0-0   x 30 days\n2) Cap. Omeprazole 20 mg   1-0-0   x 30 days';
      final out = await _run(
        text,
        _reply(
          doctor: _f('Dr. Lena Mockwell'),
          medicines: [
            _med('Telmisartan', strength: '40 mg', frequency: '1-0-0'),
            _med('Omeprazole', strength: '20 mg', frequency: '1-0-0'),
          ],
        ),
      );
      expect(out.record.medicines, hasLength(2));
    });

    group('21 medicine / lab confusion', () {
      const text = '''
Testville Health Clinic
Doctor: Dr. Lena Mockwell
Patient: Test Person
Fasting Blood Sugar 110 mg/dL 70 - 100
Rx
Tab Metformin 500 mg 1-0-1''';

      test('a lab test put into medicines is rejected', () async {
        final out = await _run(
          text,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            medicines: [
              _med('Metformin', strength: '500 mg', frequency: '1-0-1'),
              _med('Fasting Blood Sugar', strength: '110 mg/dL'),
            ],
          ),
        );
        expect(_medNamed(out.record, 'Blood Sugar'), isNull);
        expect(_medNamed(out.record, 'Metformin'), isNotNull);
      });

      test('a medicine put into lab results is rejected, not duplicated', () async {
        final out = await _run(
          text,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            medicines: [_med('Metformin', strength: '500 mg', frequency: '1-0-1')],
            labs: [_lab('Metformin', '500', unit: 'mg')],
          ),
        );
        expect(out.record.labResults.where((t) => t.value.testName.contains('Metformin')), isEmpty);
        expect(out.record.medicines.where((m) => m.value.name.contains('Metformin')), hasLength(1));
      });
    });

    group('22 hospital / pharmacy confusion', () {
      test('a pharmacy name is never a FOUND hospital', () async {
        const text =
            'Greenleaf Testville Pharmacy\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS';
        final out = await _run(
          text,
          _reply(doctor: _f('Dr. Lena Mockwell'), hospital: _f('Greenleaf Testville Pharmacy')),
        );
        expect(out.record.hospital.isFound, isFalse);
        expect(out.record.hospital.isUncertain, isTrue);
      });

      test('LLM picks the pharmacy over the clinic: UNCERTAIN', () async {
        const text =
            'Riverbend Testville Hospital\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS\n'
            'Dispensed at Greenleaf Testville Pharmacy';
        final out = await _run(
          text,
          _reply(doctor: _f('Dr. Lena Mockwell'), hospital: _f('Greenleaf Testville Pharmacy')),
        );
        expect(out.record.hospital.isFound, isFalse);
      });

      test('on a lab report the lab company is the facility, not a confusion', () async {
        const text =
            'Testville Diagnostics Ltd\nLABORATORY REPORT\nPatient Name: Test Person\nDate: 12 Oct 2026\n'
            'Test Name Result Unit Reference Range\nHaemoglobin 13.5 g/dL 12.0 - 15.0\nTSH 2.1 uIU/mL 0.4 - 4.0';
        final out = await _run(text, _reply(type: 'lab_report', hospital: _f('Testville Diagnostics Ltd')));
        expect(out.record.type.value, DocumentType.labReport);
        expect(out.record.hospital.value, 'Testville Diagnostics Ltd');
        expect(out.record.hospital.reason ?? '', isNot(contains('pharmacy')));
      });
    });

    group('23 follow-up date vs document date', () {
      test('document date written: the LLM follow-up date is not used', () async {
        const text =
            'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nDate: 12 Oct 2026\n'
            'Tab Cetirizine 10 mg HS\nReview on 26 Oct 2026';
        final out = await _run(
          text,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            date: _f('2026-10-26', 'Review on 26 Oct 2026'),
            followUpDate: _f('2026-10-26', 'Review on 26 Oct 2026'),
          ),
        );
        expect(out.record.date.value, DateTime(2026, 10, 12));
        expect(out.record.followUpDate.value, DateTime(2026, 10, 26));
        expect(out.decisions['date']!.source, DecisionSource.rules);
      });

      test('no document date: the follow-up date is not accepted as one', () async {
        const text =
            'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS\n'
            'Sample collected 01 Oct 2026\nNext visit: 26 Oct 2026';
        final out = await _run(
          text,
          _reply(doctor: _f('Dr. Lena Mockwell'), date: _f('2026-10-26', 'Next visit: 26 Oct 2026')),
        );
        expect(out.record.date.value, isNot(DateTime(2026, 10, 26)));
        expect(out.record.followUpDate.value, DateTime(2026, 10, 26));
      });

      test('only the follow-up date is written: never FOUND as the document date', () async {
        const text =
            'Testville Health Clinic\nDoctor: Dr. Lena Mockwell\nPatient: Test Person\nTab Cetirizine 10 mg HS\n'
            'Review on 26 Oct 2026';
        final out = await _run(
          text,
          _reply(
            doctor: _f('Dr. Lena Mockwell'),
            date: _f('2026-10-26', 'Review on 26 Oct 2026'),
            followUpDate: _f('2026-10-26', 'Review on 26 Oct 2026'),
          ),
        );
        expect(out.record.date.isFound, isFalse);
      });
    });

    test('24 mixed PDF (text + OCR): low-confidence lines are UNCERTAIN', () async {
      const text = '''
Testville Health Clinic
Doctor: Dr. Lena Mockwell
Patient: Test Person
Date: 01 Sep 2026
Rx
Tab Cetirizine 10 mg HS x 5 days
Tab Montelukast 10 mg OD x 5 days''';
      const ctx = ExtractionContext(
        fromOcr: true,
        lowConfidenceLines: {'Tab Montelukast 10 mg OD x 5 days', 'Doctor: Dr. Lena Mockwell'},
      );
      final out = await _run(
        text,
        _reply(
          doctor: _f('Dr. Lena Mockwell'),
          patient: _f('Test Person'),
          date: _f('2026-09-01', 'Date: 01 Sep 2026'),
          medicines: [
            _med('Cetirizine', strength: '10 mg', frequency: 'HS', evidence: 'Tab Cetirizine 10 mg HS x 5 days'),
            _med('Montelukast', strength: '10 mg', frequency: 'OD', evidence: 'Tab Montelukast 10 mg OD x 5 days'),
          ],
        ),
        context: ctx,
      );
      final r = out.record;
      expect(_medNamed(r, 'Montelukast')!.isUncertain, isTrue);
      expect(_medNamed(r, 'Cetirizine')!.isUncertain, isFalse);
      expect(r.doctor.isUncertain, isTrue);
      expect(r.patientName.isFound, isTrue);
      expect(r.date.isFound, isTrue);
    });
  });

  group('GroundingValidator', () {
    test('exact and normalised matches are accepted', () {
      final v = GroundingValidator('Tab Metformin 500mg 1-0-1\nDr . A . Mockwell');
      expect(v.check('Tab Metformin 500mg'), GroundingMatch.exact);
      expect(v.check('500 mg'), GroundingMatch.exact, reason: 'OCR spacing is harmless');
      expect(v.check('TAB METFORMIN'), GroundingMatch.exact);
      expect(v.check('Dr. A. Mockwell'), GroundingMatch.exact);
    });

    test('a contradicting value is rejected', () {
      final v = GroundingValidator('Allergies: No known allergies');
      expect(v.check('Penicillin allergy'), GroundingMatch.none);
      expect(v.inSource('Penicillin allergy'), isFalse);
    });

    test('numbers must match exactly', () {
      final v = GroundingValidator('Tab Amlodipine 150 mg\nTab Atenolol 500 mg', fromOcr: true);
      expect(v.inSource('50 mg'), isFalse);
      expect(v.inSource('Atenolol 50 mg'), isFalse);
      expect(v.inSource('150 mg'), isTrue);
    });

    test('spelling tolerance only for OCR text', () {
      const src = 'Tab Metforrnin 500 mg';
      expect(GroundingValidator(src).check('Metformin'), GroundingMatch.none);
      expect(GroundingValidator(src, fromOcr: true).check('Metformin'), GroundingMatch.ocrVariant);
      expect(GroundingValidator(src, fromOcr: true).inSource('Metformin'), isFalse);
    });
  });

  group('appointment visit time', () {
    const slip = '''
Sampletown Clinic
Appointment Confirmation
Patient: Test Person
Doctor: Dr. Asha Testdoc
Appointment date: 25/10/2026
Time: 10:30 AM
Token No: 17''';

    Map<String, Object?> reply(Map<String, Object?> time) => {
          ..._reply(
            type: 'appointment',
            date: _f('2026-10-25', 'Appointment date: 25/10/2026'),
            followUpDate: _f('2026-10-25', 'Appointment date: 25/10/2026'),
          ),
          'follow_up_time': time,
        };

    test('date is both the document date and the visit; agreed time is found', () async {
      final out = await _run(slip, reply(_f('10:30', 'Time: 10:30 AM')));
      expect(out.record.date.value, DateTime(2026, 10, 25));
      expect(out.record.date.isFound, isTrue, reason: 'not flagged as "may be the follow-up date" on a slip');
      expect(out.record.followUpDate.value, DateTime(2026, 10, 25));
      expect(out.record.followUpTime.value, '10:30');
      expect(out.record.followUpTime.isFound, isTrue);
    });

    test('rules and AI disagree on the time: uncertain', () async {
      final text = slip.replaceFirst('Token No: 17', 'Reporting time: 10:00 AM');
      final out = await _run(text, reply(_f('10:00', 'Reporting time: 10:00 AM')));
      expect(out.record.followUpTime.value, '10:30');
      expect(out.record.followUpTime.isUncertain, isTrue);
    });
  });
}
