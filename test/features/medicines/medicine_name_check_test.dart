import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medrecords/features/medicines/application/medicine_name_checks.dart';
import 'package:medrecords/features/medicines/domain/medicine_name_check.dart';
import 'package:medrecords/features/processing/data/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';

// Synthetic names only.
const _token = 'test-app-token-0000';

class _Verifier implements MedicineNameVerifier {
  _Verifier(this.answer);

  final FutureOr<List<NameCheckResult>> Function(List<String> names) answer;
  final calls = <List<String>>[];

  @override
  Future<List<NameCheckResult>> verifyMedicineNames(List<String> names) async {
    calls.add(names);
    return answer(names);
  }
}

void main() {
  group('BackendCloudDocumentReader.verifyMedicineNames', () {
    test('sends only the names, with the app auth header, and parses results in order', () async {
      late http.Request seen;
      final reader = BackendCloudDocumentReader(
        baseUrl: 'https://cloud.example.test/',
        appToken: _token,
        httpClient: MockClient((req) async {
          seen = req;
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'input': 'Synthocillin',
                  'status': 'found',
                  'matched_name': 'Synthocillin',
                  'generic': 'synthocillinum',
                  'form': 'tablet',
                  'sources': [
                    {'title': 'Example', 'url': 'https://www.example.org/synthocillin'},
                    {'title': 'Bad', 'url': 'javascript:alert(1)'},
                  ],
                },
                {'input': 'Zyntocilin', 'status': 'different_spelling', 'matched_name': 'Synthocillin'},
                {'input': 'Qwerty', 'status': 'not_found'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final results = await reader.verifyMedicineNames(['Synthocillin', 'Zyntocilin', 'Qwerty', 'Extra']);
      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'https://cloud.example.test/v1/verify-medicine-names');
      expect(seen.headers['authorization'], 'Bearer $_token');
      expect(jsonDecode(seen.body), {
        'names': ['Synthocillin', 'Zyntocilin', 'Qwerty', 'Extra'],
      });
      expect(results.map((r) => r.status), [
        NameCheckStatus.found,
        NameCheckStatus.differentSpelling,
        NameCheckStatus.notFound,
        NameCheckStatus.unclear, // no answer for it
      ]);
      expect(results[0].generic, 'synthocillinum');
      expect(results[0].sources.map((s) => s.url.host), ['www.example.org'], reason: 'only http(s) links kept');
      expect(results[1].matchedName, 'Synthocillin');
    });

    test('a failed request throws a fixed message', () async {
      final reader = BackendCloudDocumentReader(
        baseUrl: 'https://cloud.example.test',
        appToken: _token,
        httpClient: MockClient((_) async => http.Response('{"error":"rate_limited"}', 429)),
      );
      expect(reader.verifyMedicineNames(['Synthocillin']), throwsA(isA<LlmException>()));
    });

    test('"different_spelling" without a suggested name reads as unclear', () {
      expect(NameCheckResult.parse({'status': 'different_spelling'}).status, NameCheckStatus.unclear);
      expect(NameCheckResult.parse('nonsense').status, NameCheckStatus.unclear);
    });
  });

  group('MedicineNameChecks', () {
    test('caches by normalized name, checks each name once, and is silent when disabled', () async {
      final verifier = _Verifier((names) => [for (final _ in names) const NameCheckResult(status: NameCheckStatus.found)]);
      var enabled = false;
      final checks = MedicineNameChecks(verifier: verifier, isEnabled: () => enabled);
      checks.request(['Synthocillin']);
      expect(checks.stateOf('Synthocillin'), isNull);
      expect(verifier.calls, isEmpty);

      enabled = true;
      checks.request(['Synthocillin', ' synthocillin ', 'Oldamine', null, '']);
      expect(checks.stateOf('Synthocillin')!.phase, NameCheckPhase.checking);
      await Future<void>.delayed(Duration.zero);
      expect(verifier.calls, [
        ['Synthocillin', 'Oldamine'],
      ]);
      expect(checks.stateOf('SYNTHOCILLIN')!.result!.status, NameCheckStatus.found);
      checks.request(['Synthocillin', 'Oldamine']);
      expect(verifier.calls, hasLength(1), reason: 'cached in memory');
    });

    test('an error reads as unclear and is not retried at once', () async {
      final verifier = _Verifier((_) => throw const LlmException('offline'));
      final checks = MedicineNameChecks(verifier: verifier, isEnabled: () => true);
      checks.request(['Synthocillin']);
      await Future<void>.delayed(Duration.zero);
      expect(checks.stateOf('Synthocillin')!.result!.status, NameCheckStatus.unclear);
      checks.request(['Synthocillin']);
      expect(verifier.calls, hasLength(1));
    });
  });
}
