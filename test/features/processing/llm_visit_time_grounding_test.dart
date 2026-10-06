import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';

// The AI's visit time is kept only when it is written in the document.
// Synthetic data only.
const _slip = 'Sampletown Clinic\nAppointment confirmed\nPatient: Test Patient\n'
    'Appointment date: 20/10/2026\nTime: 10:30 AM\nToken No: 17';
const _lab = 'Sampletown Diagnostics\nPatient: Test Patient\nCollected on: 20/10/2026 08:15 AM\n'
    'Next review: 20/01/2027\nHaemoglobin 13.5 g/dL 13.0-17.0';

Map<String, Object?> _f(String? v, [String? ev, String status = 'FOUND']) => v == null
    ? {'status': 'MISSING', 'value': null, 'evidence': null}
    : {'status': status, 'value': v, 'evidence': ev ?? v};

Map<String, Object?> _reply(Map<String, Object?> time, {Map<String, Object?>? followUp}) => {
      'document_type': {'status': 'FOUND', 'value': 'appointment'},
      'patient': _f('Test Patient'),
      'document_date': _f('2026-10-20', 'Appointment date: 20/10/2026'),
      'follow_up_date': followUp ?? _f('2026-10-20', 'Appointment date: 20/10/2026'),
      'follow_up_time': time,
      'medicines': <Object>[],
      'lab_results': <Object>[],
      'imaging': null,
    };

class _Canned implements LlmClient {
  _Canned(this.reply);
  final String reply;
  @override
  bool get isCloud => false;
  @override
  String get displayName => 'canned';
  @override
  int get maxInputChars => 10000;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async => reply;
}

Future<ExtractorOutput> _run(Map<String, Object?> reply, {String text = _slip}) =>
    StructuredLlmMedicalExtractor(_Canned(jsonEncode(reply)), name: 't').extract(text);

void main() {
  test('the prompt and schema ask for follow_up_time', () {
    expect(StructuredLlmMedicalExtractor.schemaDescription, contains('"follow_up_time": F'));
    expect(StructuredLlmMedicalExtractor.systemPrompt, contains('follow_up_time'));
  });

  test('a written time is FOUND, read from the evidence', () async {
    final out = await _run(_reply(_f('10:30', 'Time: 10:30 AM')));
    expect(out.record.followUpTime.value, '10:30');
    expect(out.record.followUpTime.isFound, isTrue);
    expect(out.record.followUpDate.value, DateTime(2026, 10, 20));
  });

  test('a value that disagrees with the written evidence is uncertain, with the written time', () async {
    final out = await _run(_reply(_f('22:30', 'Time: 10:30 AM')));
    expect(out.record.followUpTime.value, '10:30');
    expect(out.record.followUpTime.isUncertain, isTrue);
  });

  test('evidence not in the text but the time is written: uncertain', () async {
    final out = await _run(_reply(_f('10:30', 'at 10:30 in the morning')));
    expect(out.record.followUpTime.value, '10:30');
    expect(out.record.followUpTime.isUncertain, isTrue);
  });

  test('a time not written anywhere is rejected', () async {
    final out = await _run(_reply(_f('16:00', '4 PM')));
    expect(out.record.followUpTime.isMissing, isTrue);
    expect(out.rejectedValues, greaterThan(0));
  });

  test('no follow-up date: the time is dropped', () async {
    final out = await _run(_reply(_f('10:30', 'Time: 10:30 AM'), followUp: _f(null)));
    expect(out.record.followUpTime.isMissing, isTrue);
  });

  test('a sample collection time is never a visit time', () async {
    final out = await _run(
      _reply(_f('08:15', 'Collected on: 20/10/2026 08:15 AM'), followUp: _f('2027-01-20', 'Next review: 20/01/2027')),
      text: _lab,
    );
    expect(out.record.followUpTime.isMissing, isTrue);
  });

  test('a reply without follow_up_time (older backends) is fine', () async {
    final reply = _reply(_f(null))..remove('follow_up_time');
    final out = await _run(reply);
    expect(out.record.followUpTime.isMissing, isTrue);
    expect(out.record.followUpDate.value, DateTime(2026, 10, 20));
  });

  test('photo replies (unverified): kept but uncertain', () {
    final g = LlmMedicalExtractor.groundUnverified(
      StructuredLlmMedicalExtractor.toGroundingShape(_reply(_f('10:30', '10:30 AM'))),
    );
    expect(g.record.followUpTime.value, '10:30');
    expect(g.record.followUpTime.isUncertain, isTrue);
  });
}
