import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medrecords/features/processing/data/cloud_ai_settings.dart';
import 'package:medrecords/features/processing/data/cloud_llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';

class _MemoryStore implements SecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

class _ThrowingStore implements SecretStore {
  @override
  Future<String?> read(String key) => throw StateError('keystore broken');
  @override
  Future<void> write(String key, String value) => throw StateError('x');
  @override
  Future<void> delete(String key) => throw StateError('x');
}

// Synthetic, non-medical test data only.
const _fakeKey = 'sk-ant-test-0000-abcd';
const _system = 'SYNTHETIC_SYSTEM_PROMPT';
const _prompt = 'SYNTHETIC_PROMPT_TEXT_zebra_lighthouse_42';

Future<CloudAiSettings> _settingsWithKey() async {
  final settings = CloudAiSettings(store: _MemoryStore());
  await settings.setApiKey(_fakeKey);
  return settings;
}

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, Object?> _ok(List<Map<String, Object?>> content,
        {String stopReason = 'end_turn'}) =>
    {
      'id': 'msg_test',
      'type': 'message',
      'role': 'assistant',
      'model': CloudLlmClient.model,
      'content': content,
      'stop_reason': stopReason,
      'usage': {'input_tokens': 10, 'output_tokens': 5},
    };

Future<LlmException> _expectLlmError(
  CloudLlmClient client, {
  String prompt = _prompt,
}) async {
  try {
    await client.complete(system: _system, prompt: prompt);
  } on LlmException catch (e) {
    expect(e.message, isNot(contains(prompt)));
    expect(e.message, isNot(contains(_system)));
    expect(e.message, isNot(contains(_fakeKey)));
    expect(e.toString(), isNot(contains(prompt)));
    return e;
  }
  fail('Expected LlmException');
}

void main() {
  group('CloudLlmClient', () {
    test('is a cloud client with generous input limit', () async {
      final client = CloudLlmClient(CloudAiSettings(store: _MemoryStore()),
          httpClient: MockClient((_) async => _json({})));
      expect(client.isCloud, isTrue);
      expect(client.maxInputChars, greaterThanOrEqualTo(60000));
    });

    test('sends the expected request shape', () async {
      late http.Request captured;
      final client = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((request) async {
          captured = request;
          return _json(_ok([
            {'type': 'text', 'text': 'ok'},
          ]));
        }),
      );

      await client.complete(
          system: _system, prompt: _prompt, maxOutputTokens: 1000);

      expect(captured.method, 'POST');
      expect(captured.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(captured.url.scheme, 'https');
      expect(captured.headers['x-api-key'], _fakeKey);
      expect(captured.headers['anthropic-version'], '2023-06-01');
      expect(captured.headers['content-type'], startsWith('application/json'));
      expect(captured.headers['anthropic-beta'],
          'server-side-fallback-2026-07-01');

      final body = jsonDecode(captured.body) as Map<String, Object?>;
      expect(body['model'], 'claude-opus-5-5');
      expect(body['system'], _system);
      expect(body['messages'], [
        {'role': 'user', 'content': _prompt},
      ]);
      // Caller budget plus thinking headroom, capped for non-streaming.
      expect(body['max_tokens'], 1000 + CloudLlmClient.thinkingHeadroomTokens);
      expect(body['thinking'], {'type': 'adaptive'});
      expect(body['output_config'], {'effort': 'high'});
      expect(body['fallbacks'], 'default');
      // Opus 5.5 rejects sampling parameters.
      expect(body.containsKey('temperature'), isFalse);
      expect(body.containsKey('stream'), isFalse);
    });

    test('caps max_tokens and can omit server-side fallback', () async {
      late http.Request captured;
      final client = CloudLlmClient(
        await _settingsWithKey(),
        enableServerSideFallback: false,
        httpClient: MockClient((request) async {
          captured = request;
          return _json(_ok([
            {'type': 'text', 'text': 'ok'},
          ]));
        }),
      );
      await client.complete(
          system: _system, prompt: _prompt, maxOutputTokens: 50000);
      final body = jsonDecode(captured.body) as Map<String, Object?>;
      expect(body['max_tokens'], CloudLlmClient.maxRequestTokens);
      expect(body.containsKey('fallbacks'), isFalse);
      expect(captured.headers.containsKey('anthropic-beta'), isFalse);
    });

    test('concatenates text blocks and ignores thinking blocks', () async {
      final client = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((_) async => _json(_ok([
              {'type': 'thinking', 'thinking': '', 'signature': 'sig'},
              {'type': 'text', 'text': '{"a": '},
              {'type': 'text', 'text': '1}'},
            ]))),
      );
      expect(await client.complete(system: _system, prompt: _prompt),
          '{"a": 1}');
    });

    test('decodes UTF-8 response bodies', () async {
      final client = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((_) async => http.Response.bytes(
              utf8.encode(jsonEncode(_ok([
                {'type': 'text', 'text': 'µg café'},
              ]))),
              200,
            )),
      );
      expect(await client.complete(system: _system, prompt: _prompt),
          'µg café');
    });

    test('missing key throws LlmUnavailableException without a request',
        () async {
      var calls = 0;
      final client = CloudLlmClient(
        CloudAiSettings(store: _MemoryStore()),
        httpClient: MockClient((_) async {
          calls++;
          return _json({});
        }),
      );
      expect(await client.isAvailable(), isFalse);
      await expectLater(
        client.complete(system: _system, prompt: _prompt),
        throwsA(isA<LlmUnavailableException>()
            .having((e) => e.message, 'message', 'No API key')),
      );
      expect(calls, 0);
    });

    test('isAvailable is true with a key and never throws', () async {
      final client = CloudLlmClient(await _settingsWithKey(),
          httpClient: MockClient((_) async => _json({})));
      expect(await client.isAvailable(), isTrue);

      final broken = CloudLlmClient(CloudAiSettings(store: _ThrowingStore()),
          httpClient: MockClient((_) async => _json({})));
      expect(await broken.isAvailable(), isFalse);
    });

    final statusCases = <int, String>{
      400: 'Request rejected by service',
      401: 'Authentication failed',
      402: 'Billing problem with your Anthropic account',
      403: 'Permission denied',
      404: 'Model not available',
      413: 'Document too large',
      429: 'Rate limited',
      500: 'Service unavailable',
      503: 'Service unavailable',
      529: 'Service unavailable',
    };
    statusCases.forEach((status, message) {
      test('HTTP $status maps to "$message" without echoing bodies',
          () async {
        final client = CloudLlmClient(
          await _settingsWithKey(),
          httpClient: MockClient((request) async => _json({
                'type': 'error',
                // A server that echoes the request must not leak through.
                'error': {'type': 'x', 'message': 'echo: ${request.body}'},
              }, status)),
        );
        final e = await _expectLlmError(client);
        expect(e, isNot(isA<LlmUnavailableException>()));
        expect(e.message, message);
        expect(e.message, isNot(contains('echo')));
      });
    });

    test('timeout maps to a safe message', () async {
      final client = CloudLlmClient(
        await _settingsWithKey(),
        timeout: const Duration(milliseconds: 50),
        httpClient: MockClient((_) => Completer<http.Response>().future),
      );
      final e = await _expectLlmError(client);
      expect(e.message, 'Request timed out');
    });

    test('network failure maps to "Network error"', () async {
      final client = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((request) async =>
            throw http.ClientException('failed: ${request.body}', request.url)),
      );
      final e = await _expectLlmError(client);
      expect(e.message, 'Network error');
    });

    test('refusal stop reason throws a safe error', () async {
      final client = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((_) async => _json(_ok([],
            stopReason: 'refusal'))),
      );
      final e = await _expectLlmError(client);
      expect(e.message, 'The AI declined to process this document');
    });

    test('max_tokens truncation throws', () async {
      final client = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((_) async => _json(_ok([
              {'type': 'text', 'text': '{"partial": '},
            ], stopReason: 'max_tokens'))),
      );
      final e = await _expectLlmError(client);
      expect(e.message, 'Response was cut off');
    });

    test('malformed JSON and empty content throw safe errors', () async {
      final malformed = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((_) async => http.Response('not json', 200)),
      );
      expect((await _expectLlmError(malformed)).message,
          'Unexpected response from service');

      final empty = CloudLlmClient(
        await _settingsWithKey(),
        httpClient: MockClient((_) async => _json(_ok([]))),
      );
      expect((await _expectLlmError(empty)).message,
          'Empty response from service');
    });
  });

  group('CloudAiSettings', () {
    test('stores, trims, reads and deletes the key', () async {
      final store = _MemoryStore();
      final settings = CloudAiSettings(store: store);
      expect(await settings.hasKey, isFalse);
      await settings.setApiKey('  $_fakeKey \n');
      expect(await settings.getApiKey(), _fakeKey);
      expect(await settings.hasKey, isTrue);
      await settings.deleteApiKey();
      expect(await settings.hasKey, isFalse);
      expect(store.values, isEmpty);
    });

    test('rejects implausible keys without echoing them', () async {
      final settings = CloudAiSettings(store: _MemoryStore());
      expect(
        () => settings.setApiKey('has space inside'),
        throwsA(isA<ArgumentError>().having(
            (e) => e.toString(), 'toString', isNot(contains('space')))),
      );
      expect(() => settings.setApiKey(''), throwsArgumentError);
    });

    test('mask shows only the last 4 characters', () {
      expect(CloudAiSettings.mask(_fakeKey), '••••abcd');
    });
  });
}
