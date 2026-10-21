// TESTING/BENCHMARK ONLY. Never imported by lib/: the app has no Gemini
// code and no Gemini key. A production cloud fallback would go through a
// backend that holds the key, not the phone.
//
// Synthetic documents only. Prompts, replies and the key are never printed;
// exception messages carry only HTTP status codes.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';

/// Gemini with the shared structured prompt (same as the local model).
class GeminiMedicalExtractor extends StructuredLlmMedicalExtractor {
  GeminiMedicalExtractor(GeminiLlmClient super.client) : super(name: 'Gemini');
}

/// Minimal Gemini `generateContent` client with JSON-only structured output.
class GeminiLlmClient implements LlmClient {
  GeminiLlmClient({
    required this.apiKey,
    this.model = defaultModel,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 180),
    this.maxRetries = 4,
    this.retryDelay = const Duration(seconds: 10),
    this.minInterval = Duration.zero,
  }) : _http = httpClient ?? http.Client();

  static const defaultModel = 'gemini-3.8-flash';

  /// Read from the environment by the caller; never printed.
  final String apiKey;
  final String model;
  final http.Client _http;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  /// Minimum gap between requests (free-tier requests-per-minute limit).
  final Duration minInterval;

  /// Set once the daily quota is used up: later calls fail at once instead
  /// of spending time on retries that cannot succeed.
  bool quotaExhausted = false;
  DateTime? _lastCall;

  /// Model version the API reported on the last successful call.
  String? lastModelVersion;

  @override
  String get displayName => 'Gemini ($model)';

  @override
  bool get isCloud => true;

  @override
  int get maxInputChars => 60000;

  @override
  Future<bool> isAvailable() async => apiKey.isNotEmpty;

  Uri get _endpoint => Uri.https('generativelanguage.googleapis.com', '/v1beta/models/$model:generateContent');

  /// Gemini's OpenAPI-subset schema for [StructuredLlmMedicalExtractor]'s
  /// reply. Enforced by the API, so the reply is always parseable JSON of
  /// this shape (values are still grounded afterwards).
  static Map<String, Object?> get responseSchema {
    const str = {'type': 'STRING', 'nullable': true};
    const status = {
      'type': 'STRING',
      'enum': ['FOUND', 'MISSING', 'UNCERTAIN'],
    };
    const itemStatus = {
      'type': 'STRING',
      'enum': ['FOUND', 'UNCERTAIN'],
    };
    const field = {
      'type': 'OBJECT',
      'properties': {'status': status, 'value': str, 'evidence': str},
      'required': ['status', 'value', 'evidence'],
    };
    Map<String, Object?> obj(Map<String, Object?> props, {bool nullable = false}) => {
      'type': 'OBJECT',
      'properties': props,
      'required': props.keys.toList(),
      if (nullable) 'nullable': true,
    };
    return obj({
      'document_type': obj({
        'status': itemStatus,
        'value': {
          'type': 'STRING',
          'enum': [
            'prescription', 'lab_report', 'doctor_visit', 'imaging', //
            'discharge_summary', 'appointment', 'bill', 'vaccination', 'referral', 'other',
          ],
        },
      }),
      for (final f in [
        'doctor', 'doctor_label', 'patient', 'patient_age', 'patient_sex', 'patient_id_number', 'visit_id', 'hospital', //
        'facility_location', 'department', 'document_date', 'date_label', 'report_date', 'follow_up_date', 'follow_up_time', 'follow_up_kind',
        'follow_up_interval', 'diagnosis', 'advice',
      ])
        f: field,
      'medicines': {
        'type': 'ARRAY',
        'items': obj({
          'name': {'type': 'STRING'},
          'strength': str,
          'dosage': str,
          'frequency': str,
          'duration': str,
          'instructions': str,
          'evidence': {'type': 'STRING'},
          'status': itemStatus,
        }),
      },
      'lab_results': {
        'type': 'ARRAY',
        'items': obj({
          'test_name': {'type': 'STRING'},
          'value': str,
          'unit': str,
          'reference_range': str,
          'method': str,
          'evidence': {'type': 'STRING'},
          'status': itemStatus,
        }),
      },
      'imaging': obj({
        'scan_type': str,
        'body_part': str,
        'findings': str,
        'impression': str,
        'status': itemStatus,
      }, nullable: true),
    });
  }

  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    if (apiKey.isEmpty) throw const LlmUnavailableException('GEMINI_API_KEY is not set.');
    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': system},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0,
        'responseMimeType': 'application/json',
        'responseSchema': responseSchema,
        // Thinking tokens count against this limit on thinking models.
        'maxOutputTokens': maxOutputTokens + 14000,
      },
    });

    if (quotaExhausted) throw const LlmException('Gemini daily quota used up');
    for (var attempt = 0; ; attempt++) {
      final last = _lastCall;
      if (last != null) {
        final wait = minInterval - DateTime.now().difference(last);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }
      _lastCall = DateTime.now();
      final http.Response res;
      try {
        res = await _http
            .post(_endpoint, headers: {'content-type': 'application/json', 'x-goog-api-key': apiKey}, body: body)
            .timeout(timeout);
      } on TimeoutException {
        if (attempt < maxRetries) continue;
        throw const LlmException('Gemini request timed out');
      } on SocketException {
        if (attempt < maxRetries) {
          await Future<void>.delayed(retryDelay);
          continue;
        }
        throw const LlmException('Gemini network error');
      }
      if (res.statusCode == 429) {
        final (perDay, delay) = _quotaInfo(res.body);
        if (perDay || delay > const Duration(minutes: 2)) {
          quotaExhausted = true;
          throw const LlmException('Gemini daily quota used up');
        }
        if (attempt < maxRetries) {
          final backoff = retryDelay * (1 << attempt);
          await Future<void>.delayed(delay > backoff ? delay : backoff);
          continue;
        }
      }
      // Server overload: one retry after a pause. Every attempt counts
      // against a free-tier daily quota, so do not keep hammering.
      if (const {500, 502, 503, 504}.contains(res.statusCode) && attempt < 1) {
        await Future<void>.delayed(retryDelay * 3);
        continue;
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        throw LlmUnavailableException('Gemini rejected the API key (HTTP ${res.statusCode})');
      }
      if (res.statusCode != 200) throw LlmException('Gemini HTTP ${res.statusCode}');
      return _text(res.body);
    }
  }

  /// Reads the quota id and suggested retry delay from a 429 body. Only
  /// these two fields are used; the body itself is never surfaced.
  static (bool perDay, Duration delay) _quotaInfo(String body) {
    final perDay = RegExp(r'"quotaId":\s*"[^"]*PerDay').hasMatch(body);
    final m = RegExp(r'"retryDelay":\s*"(\d+)(?:\.\d+)?s"').firstMatch(body);
    return (perDay, Duration(seconds: m == null ? 0 : int.parse(m.group(1)!)));
  }

  String _text(String responseBody) {
    final Object? decoded;
    try {
      decoded = jsonDecode(responseBody);
    } on FormatException {
      throw const LlmException('Gemini response was not JSON');
    }
    if (decoded is! Map) throw const LlmException('Gemini response had no candidates');
    lastModelVersion = decoded['modelVersion'] as String? ?? lastModelVersion;
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      final blocked = (decoded['promptFeedback'] as Map?)?['blockReason'];
      throw LlmException(blocked == null ? 'Gemini returned no candidates' : 'Gemini blocked the prompt ($blocked)');
    }
    final c = candidates.first as Map;
    final finish = c['finishReason'];
    if (finish != null && finish != 'STOP') throw LlmException('Gemini stopped early ($finish)');
    final parts = (c['content'] as Map?)?['parts'];
    final text = parts is List
        ? parts.whereType<Map>().where((p) => p['thought'] != true).map((p) => p['text']).whereType<String>().join()
        : '';
    if (text.trim().isEmpty) throw const LlmException('Gemini returned an empty reply');
    return text;
  }

  void close() => _http.close();
}
