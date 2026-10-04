// TESTING/BENCHMARK ONLY: a model served by Ollama on this computer
// (http://localhost:11434). Nothing leaves the machine. Never imported by
// lib/. Prompts and replies are never printed.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:medrecords/features/processing/domain/llm_client.dart';

class OllamaLlmClient implements LlmClient {
  OllamaLlmClient({
    this.model = defaultModel,
    this.baseUrl = 'http://localhost:11434',
    this.contextTokens = 8192,
    this.timeout = const Duration(minutes: 10),
    this.schema,
    this.minReplyTokens = 0,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  /// JSON Schema the reply must follow (Ollama structured outputs). Null:
  /// plain JSON mode, which lets a small model skip or rename fields.
  final Map<String, Object?>? schema;

  /// Reply budget floor: a long lab report needs more than the default.
  final int minReplyTokens;

  static const defaultModel = 'qwen2.5:7b';

  final String model;
  final String baseUrl;
  final int contextTokens;
  final Duration timeout;
  final http.Client _http;

  @override
  String get displayName => 'Ollama ($model)';

  /// Runs locally: nothing is sent off the computer.
  @override
  bool get isCloud => false;

  /// Leaves room for the prompt and the reply in [contextTokens].
  @override
  int get maxInputChars => 12000;

  @override
  Future<bool> isAvailable() async {
    try {
      final res = await _http.get(Uri.parse('$baseUrl/api/tags')).timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    final http.Response res;
    try {
      res = await _http
          .post(
            Uri.parse('$baseUrl/api/chat'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'stream': false,
              'format': schema ?? 'json',
              'messages': [
                {'role': 'system', 'content': system},
                {'role': 'user', 'content': prompt},
              ],
              'options': {
                'temperature': 0,
                'seed': 1,
                'num_ctx': contextTokens,
                'num_predict': maxOutputTokens > minReplyTokens ? maxOutputTokens : minReplyTokens,
              },
            }),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const LlmException('Ollama request timed out');
    } catch (_) {
      throw const LlmUnavailableException('Ollama is not running on this computer');
    }
    if (res.statusCode != 200) throw LlmException('Ollama HTTP ${res.statusCode}');
    final body = jsonDecode(res.body);
    final message = body is Map ? body['message'] : null;
    final text = message is Map ? message['content'] : null;
    if (text is! String || text.trim().isEmpty) throw const LlmException('Ollama returned an empty reply');
    return text;
  }

  void close() => _http.close();

  /// Converts a Gemini (OpenAPI-subset) schema to standard JSON Schema.
  static Map<String, Object?> fromGeminiSchema(Map<String, Object?> s) {
    final type = (s['type'] as String).toLowerCase();
    final out = <String, Object?>{
      'type': s['nullable'] == true ? [type, 'null'] : type,
      if (s['enum'] != null) 'enum': s['enum'],
      if (s['required'] != null) 'required': s['required'],
    };
    if (s['properties'] case final Map<String, Object?> props) {
      out['properties'] = {for (final e in props.entries) e.key: fromGeminiSchema(e.value! as Map<String, Object?>)};
    }
    if (s['items'] case final Map<String, Object?> items) out['items'] = fromGeminiSchema(items);
    return out;
  }
}
