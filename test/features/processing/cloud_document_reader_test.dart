import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/data/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';

// Synthetic, non-medical test data only.
const _token = 'test-app-token-0000';
const _text = 'SYNTHETIC_TEXT zebra lighthouse 42';

const _reply = <String, Object?>{
  'document_type': {'status': 'FOUND', 'value': 'prescription'},
  'doctor': {'status': 'FOUND', 'value': 'Dr. Test Name', 'evidence': 'Doctor: Dr. Test Name'},
  'hospital': {'status': 'FOUND', 'value': 'Invented Hospital', 'evidence': 'Invented Hospital'},
  'document_date': {'status': 'FOUND', 'value': '2026-09-15', 'evidence': '15/09/2026'},
  'diagnosis': {'status': 'FOUND', 'value': 'Test condition', 'evidence': 'Diagnosis: Test condition'},
  'advice': {'status': 'FOUND', 'value': 'Rest', 'evidence': 'Rest'},
  'patient': {'status': 'MISSING', 'value': null, 'evidence': null},
  'medicines': [
    {'name': 'Tab Testmed', 'strength': '500', 'frequency': '1-0-1', 'evidence': 'Tab Testmed 500 1-0-1', 'status': 'FOUND'},
  ],
  'lab_results': [
    {'test_name': 'Haemoglobin', 'value': '13.1', 'unit': 'g/dL', 'evidence': 'Haemoglobin 13.1 g/dL', 'status': 'FOUND'},
  ],
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

BackendCloudDocumentReader _reader(MockClient client, {String url = 'https://cloud.example.test/'}) =>
    BackendCloudDocumentReader(baseUrl: url, appToken: _token, httpClient: client);

void main() {
  group('BackendCloudDocumentReader', () {
    test('text request: URL, auth header, body; result carries provider/model/reply', () async {
      late http.Request seen;
      final r = _reader(MockClient((req) async {
        seen = req;
        return _json({'provider': 'gemini', 'model': 'gemini-test', 'reply': _reply});
      }));
      final result = await r.readText(_text);

      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'https://cloud.example.test/v1/extract');
      expect(seen.headers['authorization'], 'Bearer $_token');
      expect(seen.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(seen.body), {
        'schema_version': 1,
        'input': {'type': 'text', 'text': _text},
      });
      expect(result.provider, 'gemini');
      expect(result.model, 'gemini-test');
      expect(result.reply['doctor'], isA<Map>());
    });

    test('image request: base64 data and mime type', () async {
      late http.Request seen;
      final bytes = Uint8List.fromList(List.generate(300, (i) => i % 256));
      final r = _reader(MockClient((req) async {
        seen = req;
        return _json({'provider': 'claude', 'model': 'claude-test', 'reply': <String, Object?>{}});
      }));
      final result = await r.readImage(bytes, 'image/webp');
      final body = jsonDecode(seen.body) as Map;
      expect(body['schema_version'], 1);
      expect(body['input'], {'type': 'image', 'mime_type': 'image/webp', 'data': base64Encode(bytes)});
      expect(result.model, 'claude-test');
    });

    test('photos over 8 MB, empty photos and unsupported types are rejected without a request', () async {
      var calls = 0;
      final r = _reader(MockClient((req) async {
        calls++;
        return _json({});
      }));
      final big = Uint8List(BackendCloudDocumentReader.maxImageBytes + 1);
      await expectLater(
        r.readImage(big, 'image/jpeg'),
        throwsA(isA<LlmException>().having((e) => e.message, 'message', contains('8 MB'))),
      );
      await expectLater(r.readImage(Uint8List(0), 'image/jpeg'), throwsA(isA<LlmException>()));
      await expectLater(r.readImage(Uint8List(4), 'image/gif'), throwsA(isA<LlmException>()));
      await expectLater(r.readText('   '), throwsA(isA<LlmException>()));
      expect(calls, 0);
      // Exactly 8 MB is allowed.
      await expectLater(
        r.readImage(Uint8List(BackendCloudDocumentReader.maxImageBytes), 'image/jpeg'),
        throwsA(isA<LlmException>()), // MockClient returns {} -> unexpected reply
      );
      expect(calls, 1);
    });

    test('error codes map to safe messages that never include the body', () async {
      const secret = 'SECRET_BODY_DETAIL';
      final cases = <(int, String?), Matcher>{
        (401, 'unauthorized'): isA<LlmUnavailableException>(),
        (400, 'bad_request'): isA<LlmException>(),
        (413, 'too_large'): isA<LlmException>().having((e) => e.message, 'm', contains('too large')),
        (429, 'rate_limited'): isA<LlmException>().having((e) => e.message, 'm', contains('busy')),
        (503, 'model_unavailable'): isA<LlmUnavailableException>(),
        (502, 'model_error'): isA<LlmException>(),
        (500, null): isA<LlmException>(),
        (429, null): isA<LlmException>().having((e) => e.message, 'm', contains('busy')),
      };
      for (final MapEntry(key: (status, code), value: matcher) in cases.entries) {
        final r = _reader(MockClient((_) async => code == null
            ? http.Response('<html>$secret</html>', status)
            : _json({'error': code, 'detail': secret}, status)));
        Object? error;
        try {
          await r.readText(_text);
        } catch (e) {
          error = e;
        }
        expect(error, matcher, reason: '$status $code');
        expect('$error', isNot(contains(secret)));
        expect('$error', isNot(contains(_text)));
        expect('$error', isNot(contains(_token)));
      }
    });

    test('network failure, bad JSON and a malformed reply are friendly errors', () async {
      for (final client in [
        MockClient((_) async => throw http.ClientException('offline $_text')),
        MockClient((_) async => http.Response('not json', 200)),
        MockClient((_) async => _json({'provider': 'gemini', 'reply': _reply})), // no model
        MockClient((_) async => _json({'provider': 'gemini', 'model': 'm', 'reply': 'text'})),
      ]) {
        Object? error;
        try {
          await _reader(client).readText(_text);
        } catch (e) {
          error = e;
        }
        expect(error, isA<LlmException>());
        expect('$error', isNot(contains(_text)));
      }
    });

    test('a slow service times out with a friendly error', () async {
      final r = BackendCloudDocumentReader(
        baseUrl: 'https://cloud.example.test',
        appToken: _token,
        timeout: const Duration(milliseconds: 20),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return _json({});
        }),
      );
      await expectLater(
        r.readText(_text),
        throwsA(isA<LlmException>().having((e) => e.message, 'message', contains('too long'))),
      );
    });
  });

  group('turning a cloud reply into a record', () {
    final shape = StructuredLlmMedicalExtractor.toGroundingShape(_reply);

    test('TEXT: grounded in the document text; an invented value is dropped', () {
      const source = 'Doctor: Dr. Test Name\nDate: 15/09/2026\nDiagnosis: Test condition\n'
          'Tab Testmed 500 1-0-1\nHaemoglobin 13.1 g/dL';
      final x = LlmMedicalExtractor.ground(shape, source);
      expect(x.record.doctor.value, 'Dr. Test Name');
      expect(x.record.doctor.isFound, isTrue);
      expect(x.record.hospital.isMissing, isTrue, reason: '"Invented Hospital" is not in the text');
      expect(x.record.notes.isMissing, isTrue, reason: '"Rest" is not in the text');
      expect(x.record.date.value, DateTime(2026, 9, 15));
      expect(x.rejectedValues, greaterThanOrEqualTo(2));
    });

    test('IMAGE: values kept but every field and row is UNCERTAIN, never FOUND', () {
      final x = LlmMedicalExtractor.groundUnverified(shape);
      final r = x.record;
      const reason = LlmMedicalExtractor.unverifiedReason;
      expect(reason, 'Read from the photo by cloud AI. Check it against the original.');

      expect(r.type.value, DocumentType.prescription);
      expect(r.type.isUncertain, isTrue);
      for (final f in [r.doctor, r.hospital, r.date, r.diagnosis, r.notes]) {
        expect(f.isUncertain, isTrue);
        expect(f.isFound, isFalse);
        expect(f.reason, reason);
      }
      expect(r.hospital.value, 'Invented Hospital', reason: 'no text to check against: kept for the user to check');
      expect(r.date.value, DateTime(2026, 9, 15), reason: 'dates are still parsed');
      expect(r.patientName.isMissing, isTrue);
      expect(r.medicines.single.value.name, 'Tab Testmed');
      expect(r.medicines.single.uncertainReason, reason);
      expect(r.labResults.single.value.value, '13.1');
      expect(r.labResults.single.uncertainReason, reason);
      expect(r.uncertainCount, r.fieldCount + 1, reason: 'every value plus the document type');
    });

    test('IMAGE: a diagnosis without an explicit label in its evidence is dropped', () {
      final unlabelled = StructuredLlmMedicalExtractor.toGroundingShape({
        'diagnosis': {'status': 'FOUND', 'value': 'Fever', 'evidence': 'C/O fever for 3 days'},
        'document_date': {'status': 'UNCERTAIN', 'value': null, 'evidence': '15/09/2026'},
      });
      final x = LlmMedicalExtractor.groundUnverified(unlabelled);
      expect(x.record.diagnosis.isMissing, isTrue);
      expect(x.rejectedValues, 1);
      expect(x.record.date.value, DateTime(2026, 9, 15), reason: 'parsed from the evidence');
      expect(x.record.date.isUncertain, isTrue);
    });
  });
}
