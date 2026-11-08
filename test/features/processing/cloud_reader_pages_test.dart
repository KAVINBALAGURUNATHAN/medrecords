import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medrecords/features/processing/data/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';

// Synthetic data only.
const _token = 'test-app-token-0000';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

BackendCloudDocumentReader _reader(MockClient c) =>
    BackendCloudDocumentReader(baseUrl: 'https://cloud.example.test/', appToken: _token, httpClient: c);

CloudPage _page(int n, [String mime = 'image/jpeg']) => CloudPage(Uint8List.fromList(List.filled(n, 7)), mime);

void main() {
  test('page images: one request, schema_version 1, "images" list in page order', () async {
    late http.Request seen;
    final r = _reader(MockClient((req) async {
      seen = req;
      return _json({'provider': 'gemini', 'model': 'g', 'reply': <String, Object?>{}});
    }));
    final pages = [_page(10), _page(20, 'image/png')];
    final result = await r.readImages(pages);
    expect(seen.url.toString(), 'https://cloud.example.test/v1/extract');
    expect(seen.headers['authorization'], 'Bearer $_token');
    expect(jsonDecode(seen.body), {
      'schema_version': 1,
      'input': {
        'type': 'image',
        'images': [
          {'mime_type': 'image/jpeg', 'data': base64Encode(pages[0].bytes)},
          {'mime_type': 'image/png', 'data': base64Encode(pages[1].bytes)},
        ],
      },
    });
    expect(result.model, 'g');
  });

  test('page limits are checked before anything is sent', () async {
    var calls = 0;
    final r = _reader(MockClient((_) async {
      calls++;
      return _json({});
    }));
    await expectLater(r.readImages(const []), throwsA(isA<LlmException>()));
    await expectLater(r.readImages(List.generate(7, (_) => _page(5))), throwsA(isA<LlmException>()));
    await expectLater(r.readImages([_page(5, 'image/gif')]), throwsA(isA<LlmException>()));
    await expectLater(r.readImages([_page(0)]), throwsA(isA<LlmException>()));
    final half = BackendCloudDocumentReader.maxImageBytes ~/ 2 + 1;
    await expectLater(
      r.readImages([_page(half), _page(half)]),
      throwsA(isA<LlmException>().having((e) => e.message, 'm', contains('8 MB'))),
    );
    expect(calls, 0);
  });

  test('providerName reads /healthz (no document data) and is null on any failure', () async {
    late http.Request seen;
    expect(
      await _reader(MockClient((req) async {
        seen = req;
        return _json({'ok': true, 'provider': 'gemini', 'model': 'x'});
      })).providerName(),
      'gemini',
    );
    expect(seen.method, 'GET');
    expect(seen.url.toString(), 'https://cloud.example.test/healthz');
    expect(seen.body, isEmpty);
    expect(await _reader(MockClient((_) async => throw http.ClientException('offline'))).providerName(), isNull);
    expect(await _reader(MockClient((_) async => http.Response('<html>', 503))).providerName(), isNull);
    expect(await _reader(MockClient((_) async => _json({'provider': '<b>evil</b>'}))).providerName(), isNull);
    expect(providerDisplayName('gemini'), 'Google Gemini');
    expect(providerDisplayName('claude'), 'Anthropic Claude');
  });
  test('type and date: POST /v1/classify with the page images; background timeout is 5 minutes', () async {
    late http.Request seen;
    final r = _reader(MockClient((req) async {
      seen = req;
      return _json({
        'provider': 'gemini',
        'model': 'g',
        'reply': {
          'document_type': {'status': 'FOUND', 'value': 'lab_report'},
        },
      });
    }));
    final result = await r.readTypeAndDate([_page(10), _page(11)]);
    expect(seen.url.toString(), 'https://cloud.example.test/v1/classify');
    expect(seen.headers['authorization'], 'Bearer $_token');
    expect((jsonDecode(seen.body) as Map)['input']['images'], hasLength(2));
    expect(result.reply['document_type'], {'status': 'FOUND', 'value': 'lab_report'});
    expect(r.typeDateTimeout, const Duration(seconds: 300));
    expect(r.timeout, const Duration(seconds: 120), reason: 'on-screen reading keeps its timeout');
    await expectLater(r.readTypeAndDate(const []), throwsA(isA<LlmException>()));
  });
}
