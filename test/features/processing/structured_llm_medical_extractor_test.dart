import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';

import '../../../test_messy/gemini_medical_extractor.dart';

// Synthetic data only.
const _text =
    'Dr. S. Kumar MBBS MD\nPt: Kavin\nDate: 15/09/26\nRx\nTab Metformln 500\n1-0-1 after food x 30d\n'
    'Adv: walk daily\nReview after 4 wks';

Map<String, Object?> _f(String? v, [String? ev, String status = 'FOUND']) => v == null
    ? {'status': 'MISSING', 'value': null, 'evidence': null}
    : {'status': status, 'value': v, 'evidence': ev ?? v};

Map<String, Object?> _reply({Map<String, Object?>? overrides}) => {
  'document_type': {'status': 'FOUND', 'value': 'prescription'},
  'doctor': _f('Dr. S. Kumar'),
  'patient': _f('Kavin'),
  'hospital': _f(null),
  'document_date': _f('2026-09-15', 'Date: 15/09/26'),
  'follow_up_date': _f(null),
  'follow_up_interval': _f('4 wks', 'Review after 4 wks'),
  'diagnosis': _f(null),
  'advice': _f('walk daily', 'Adv: walk daily'),
  'medicines': [
    {
      'name': 'Metformln', 'strength': '500', 'dosage': null, 'frequency': '1-0-1', 'duration': 'x 30d', //
      'instructions': 'after food', 'evidence': 'Tab Metformln 500', 'status': 'UNCERTAIN',
    },
  ],
  'lab_results': <Object>[],
  'imaging': null,
  ...?overrides,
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

Future<ExtractorOutput> _run(Map<String, Object?> reply) =>
    StructuredLlmMedicalExtractor(_Canned(jsonEncode(reply)), name: 't').extract(_text);

void main() {
  group('StructuredLlmMedicalExtractor', () {
    test('maps FOUND / MISSING / UNCERTAIN through the grounding guard', () async {
      final r = (await _run(_reply())).record;
      expect(r.type.value, DocumentType.prescription);
      expect(r.doctor.value, 'Dr. S. Kumar');
      expect(r.doctor.isUncertain, isFalse);
      expect(r.hospital.isMissing, isTrue);
      expect(r.date.value, DateTime(2026, 9, 15));
      expect(r.followUpInstructions.value, '4 wks');
      expect(r.notes.value, 'walk daily', reason: 'advice is stored as notes');
      final med = r.medicines.single;
      expect(med.value.name, 'Metformln', reason: 'OCR spelling is never corrected');
      expect(med.isUncertain, isTrue);
      expect(med.value.dosage, '500', reason: 'strength fills the dosage column');
    });

    test('invented values are discarded, never shown', () async {
      final out = await _run(
        _reply(
          overrides: {
            'hospital': _f('Apollo Hospital'),
            'diagnosis': _f('Type 2 diabetes'),
            'document_date': _f('2026-10-02', '02/10/2026'), // e.g. today's date
          },
        ),
      );
      expect(out.record.hospital.isMissing, isTrue);
      expect(out.record.diagnosis.isMissing, isTrue);
      expect(out.record.date.isMissing, isTrue);
      expect(out.rejectedValues, 3);
    });

    test('the model cannot make an OCR-garbled value FOUND', () async {
      final r = (await StructuredLlmMedicalExtractor(
        _Canned(jsonEncode(_reply(overrides: {'patient': _f('Ka?in')}))),
        name: 't',
      ).extract('Pt: Ka?in\nRx')).record;
      expect(r.patientName.isUncertain, isTrue);
    });

    test('bare values are tolerated but still grounded', () async {
      final r = (await _run(_reply(overrides: {'doctor': 'Dr. S. Kumar', 'hospital': 'City Hospital'}))).record;
      expect(r.doctor.value, 'Dr. S. Kumar');
      expect(r.hospital.isMissing, isTrue);
    });

    test('type UNCERTAIN means the user picks the type', () async {
      final r = (await _run(
        _reply(
          overrides: {
            'document_type': {'status': 'UNCERTAIN', 'value': 'other'},
          },
        ),
      )).record;
      expect(r.type.isUncertain, isTrue);
    });

    test('non-JSON reply throws LlmException', () async {
      final x = StructuredLlmMedicalExtractor(_Canned('sorry'), name: 't');
      expect(() => x.extract(_text), throwsA(isA<LlmException>()));
    });

    test('LocalLLMMedicalExtractor stays on the device', () {
      expect(LocalLLMMedicalExtractor(_Canned('{}')).sendsDataOffDevice, isFalse);
    });

    test('rules implement the same interface and never leave the device', () async {
      const MedicalInfoExtractor rules = RuleBasedMedicalExtractor();
      expect(rules.sendsDataOffDevice, isFalse);
      final out = await rules.extract(_text);
      expect(out.record.type.value, isNotNull);
    });
  });

  group('GeminiLlmClient (benchmark only)', () {
    String ok(String text, {String finish = 'STOP'}) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': text},
            ],
          },
          'finishReason': finish,
        },
      ],
      'modelVersion': 'gemini-test',
    });

    test('sends key in a header, schema-constrained JSON, returns text', () async {
      late http.Request sent;
      final c = GeminiLlmClient(
        apiKey: 'k-123',
        httpClient: MockClient((req) async {
          sent = req;
          return http.Response(ok('{"a":1}'), 200);
        }),
      );
      expect(await c.complete(system: 'sys', prompt: 'p'), '{"a":1}');
      expect(sent.headers['x-goog-api-key'], 'k-123');
      expect(sent.url.toString(), isNot(contains('k-123')), reason: 'key never in the URL');
      final body = jsonDecode(sent.body) as Map;
      expect(body['generationConfig']['responseMimeType'], 'application/json');
      expect(body['generationConfig']['responseSchema'], isNotNull);
      expect(c.lastModelVersion, 'gemini-test');
    });

    test('retries 429 then succeeds', () async {
      var calls = 0;
      final c = GeminiLlmClient(
        apiKey: 'k',
        retryDelay: Duration.zero,
        httpClient: MockClient((_) async => ++calls == 1 ? http.Response('', 429) : http.Response(ok('{}'), 200)),
      );
      expect(await c.complete(system: 's', prompt: 'p'), '{}');
      expect(calls, 2);
    });

    test('errors carry status codes only, never bodies', () async {
      final c = GeminiLlmClient(
        apiKey: 'k',
        maxRetries: 0,
        httpClient: MockClient((_) async => http.Response('secret medical echo', 400)),
      );
      await expectLater(
        c.complete(system: 's', prompt: 'p'),
        throwsA(isA<LlmException>().having((e) => e.message, 'message', isNot(contains('secret')))),
      );
    });

    test('truncated output is a failure, not partial JSON', () async {
      final c = GeminiLlmClient(
        apiKey: 'k',
        httpClient: MockClient((_) async => http.Response(ok('{"a":', finish: 'MAX_TOKENS'), 200)),
      );
      await expectLater(c.complete(system: 's', prompt: 'p'), throwsA(isA<LlmException>()));
    });

    test('no key -> unavailable', () async {
      final c = GeminiLlmClient(apiKey: '');
      expect(await c.isAvailable(), isFalse);
      await expectLater(c.complete(system: 's', prompt: 'p'), throwsA(isA<LlmUnavailableException>()));
    });
  });
}
