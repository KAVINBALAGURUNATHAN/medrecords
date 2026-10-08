import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';

/// Returns a canned reply, records the prompt. Synthetic data only.
class FakeLlm implements LlmClient {
  FakeLlm(this.reply, {this.maxInputChars = 100000});

  final String reply;
  String? lastPrompt;

  @override
  final int maxInputChars;
  @override
  String get displayName => 'Fake';
  @override
  bool get isCloud => false;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    lastPrompt = prompt;
    return reply;
  }
}

Map<String, Object?> f(String? value, {String? evidence, bool unclear = false}) =>
    {'value': value, 'evidence': evidence ?? value, 'unclear': unclear};

const _rx = '''
Dr. S. Kumar MBBS MD
Sri Lakshmi Clinic, Erode
Pt: Kavin   Age/Sex: 34/M
Date: 15/09/26
Rx
Tab Metformin 500
1-0-1 after food x 30d
Tab Atorva 10mg
0-0-1 x 3 months
Review after 4 wks''';

Future<LlmExtraction> run(String doc, Map<String, Object?> reply,
        {ExtractionContext context = const ExtractionContext()}) =>
    const LlmMedicalExtractor().extract(doc, FakeLlm(jsonEncode(reply)), context: context);

void main() {
  test('grounded values are kept as FOUND', () async {
    final r = (await run(_rx, {
      'document_type': 'prescription',
      'doctor': f('Dr. S. Kumar'),
      'hospital': f('Sri Lakshmi Clinic'),
      'patient_name': f('Kavin'),
      'date': f('2026-09-15', evidence: '15/09/26'),
      'follow_up_instructions': f('Review after 4 wks'),
      'medicines': [
        {'name': 'Tab Metformin 500', 'dosage': '500', 'frequency': '1-0-1', 'duration': 'x 30d',
         'instructions': 'after food', 'evidence': 'Tab Metformin 500 1-0-1 after food x 30d', 'unclear': false},
      ],
    }))
        .record;
    expect(r.type.value, DocumentType.prescription);
    expect(r.type.isFound, isTrue);
    expect(r.doctor.value, 'Dr. S. Kumar');
    expect(r.doctor.isFound, isTrue);
    expect(r.patientName.value, 'Kavin');
    expect(r.date.value, DateTime(2026, 9, 15));
    expect(r.date.isFound, isTrue);
    final med = r.medicines.single;
    expect(med.value.frequency, '1-0-1');
    expect(med.value.duration, 'x 30d');
    expect(med.value.instructions, 'after food');
    expect(med.isUncertain, isFalse);
  });

  test('hallucinated values not in the document are discarded', () async {
    final x = await run(_rx, {
      'document_type': 'prescription',
      'doctor': f('Dr. Arun Prakash'), // not in the text
      'hospital': f('Apollo Hospital'), // not in the text
      'diagnosis': f('Type 2 diabetes mellitus'), // inferred from Metformin
      'medicines': [
        {'name': 'Tab Metformin 500', 'dosage': '1000 mg', 'frequency': 'BD', 'evidence': 'Tab Metformin 500'},
        {'name': 'Tab Glimepiride 1mg', 'evidence': 'Tab Glimepiride 1mg'}, // invented medicine
      ],
    });
    final r = x.record;
    expect(r.doctor.isMissing, isTrue);
    expect(r.hospital.isMissing, isTrue);
    expect(r.diagnosis.isMissing, isTrue);
    expect(r.medicines, hasLength(1));
    expect(r.medicines.single.value.dosage, isNull, reason: '"1000 mg" is not written');
    expect(r.medicines.single.value.frequency, isNull, reason: '"BD" is not written');
    expect(x.rejectedValues, greaterThanOrEqualTo(5));
  });

  test('a date is never taken from the model alone, and never today', () async {
    final now = appNow();
    final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final r = (await run('Tab Pantop 40 OD before food', {
      'document_type': 'prescription',
      'date': f(today, evidence: 'today'),
    }))
        .record;
    expect(r.date.isMissing, isTrue);
  });

  test('model date that disagrees with the written date uses the written one, UNCERTAIN', () async {
    final r = (await run(_rx, {
      'document_type': 'prescription',
      'date': f('2026-09-16', evidence: '15/09/26'),
    }))
        .record;
    expect(r.date.value, DateTime(2026, 9, 15));
    expect(r.date.isUncertain, isTrue);
  });

  test('ambiguous written date is UNCERTAIN even if the model is confident', () async {
    final r = (await run('Prescription\nDate: 05/06/2026\nTab Dolo 650 SOS', {
      'document_type': 'prescription',
      'date': f('2026-06-05', evidence: '05/06/2026'),
    }))
        .record;
    expect(r.date.isUncertain, isTrue);
  });

  test('diagnosis kept only when explicitly labelled', () async {
    const doc = 'OPD\nC/O fever x 3 days\nImp: Viral fever\nAdv: Tab Dolo 650 SOS';
    final labelled = (await run(doc, {'document_type': 'doctor_visit', 'diagnosis': f('Viral fever')})).record;
    expect(labelled.diagnosis.value, 'Viral fever');

    const noLabel = 'OPD\nC/O fever x 3 days\nAdv: Tab Dolo 650 SOS';
    final inferred = (await run(noLabel, {'document_type': 'doctor_visit', 'diagnosis': f('fever')})).record;
    expect(inferred.diagnosis.isMissing, isTrue, reason: 'a symptom is not a diagnosis');
  });

  test('model "unclear" and garbled OCR make values UNCERTAIN, as read', () async {
    const doc = 'Dr. Kurnar\nTab Metformln 5OO 1-O-1';
    final r = (await run(doc, {
      'document_type': 'prescription',
      'doctor': f('Dr. Kurnar', unclear: true),
      'medicines': [
        {'name': 'Tab Metformln 5OO', 'frequency': '1-O-1', 'evidence': 'Tab Metformln 5OO 1-O-1', 'unclear': true},
      ],
    }, context: const ExtractionContext(fromOcr: true, ocrQuality: 0.9)))
        .record;
    expect(r.doctor.isUncertain, isTrue);
    expect(r.doctor.value, 'Dr. Kurnar', reason: 'never corrected to a guess');
    expect(r.medicines.single.isUncertain, isTrue);
    expect(r.medicines.single.value.name, 'Tab Metformln 5OO');
  });

  test('OCR spacing differences still ground ("Dr . A . Mehta")', () async {
    final r = (await run('Dr . A . Mehta\nSunrise   Health  Centre', {
      'document_type': 'other',
      'doctor': f('Dr. A. Mehta'),
      'hospital': f('Sunrise Health Centre'),
    }))
        .record;
    expect(r.doctor.value, 'Dr. A. Mehta');
    expect(r.hospital.value, 'Sunrise Health Centre');
  });

  test('unknown or unclear type becomes Other / needs review', () async {
    final r = (await run(_rx, {'document_type': 'prescription', 'type_unclear': true})).record;
    expect(r.type.value, DocumentType.other);
    expect(r.type.isUncertain, isTrue);
  });

  test('lab rows must be written in the document', () async {
    const doc = 'Haemoglobin | 13.2 | g/dL | 13.0 - 17.0\nPCV | 41 | % | 40 - 50';
    final r = (await run(doc, {
      'document_type': 'lab_report',
      'lab_results': [
        {'test_name': 'Haemoglobin', 'value': '13.2', 'unit': 'g/dL', 'reference_range': '13.0 - 17.0', 'evidence': ''},
        {'test_name': 'PCV', 'value': '42', 'unit': '%', 'evidence': ''}, // wrong value
        {'test_name': 'MCV', 'value': '88', 'unit': 'fL', 'evidence': ''}, // invented row
      ],
    }))
        .record;
    expect(r.labResults.map((t) => t.value.testName), ['Haemoglobin']);
    expect(r.labResults.single.value.referenceRange, '13.0 - 17.0');
  });

  test('non-JSON replies throw so callers fall back to rules', () async {
    expect(
      () => const LlmMedicalExtractor().extract(_rx, FakeLlm('Sorry, I cannot help with that.')),
      throwsA(isA<LlmException>()),
    );
  });

  test('JSON wrapped in fences or prose is accepted', () {
    final j = LlmMedicalExtractor.parseJsonObject('Here you go:\n```json\n{"document_type": "bill"}\n```');
    expect(j['document_type'], 'bill');
  });

  test('document text is delimited as data and long text is trimmed', () async {
    final llm = FakeLlm('{"document_type": "other"}', maxInputChars: 20);
    final x = await const LlmMedicalExtractor().extract(_rx, llm);
    expect(x.truncated, isTrue);
    expect(llm.lastPrompt, contains('<<<DOCUMENT'));
    expect(llm.lastPrompt, isNot(contains('Review after 4 wks')));
  });
}
