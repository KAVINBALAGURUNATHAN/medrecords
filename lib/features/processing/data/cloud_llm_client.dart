import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/security/app_logger.dart';
import '../domain/llm_client.dart';
import 'cloud_ai_settings.dart';

/// Optional cloud extraction via Anthropic's Claude Messages API.
///
/// Only called after the user consented for that specific document. Sends
/// exactly one HTTPS request per [complete] call: the system prompt in the
/// `system` field and the document-derived prompt as the single user
/// message. Prompts, responses and API keys are never logged, and exception
/// messages are fixed strings that never include request/response bodies.
class CloudLlmClient implements LlmClient {
  CloudLlmClient(
    this._settings, {
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 90),
    this.enableServerSideFallback = true,
  })  : _http = httpClient ?? http.Client(),
        _ownsHttpClient = httpClient == null;

  /// Claude Opus 5.5: Anthropic's current default model, chosen because
  /// extraction accuracy on medical documents matters more than cost.
  static const model = 'claude-opus-5-5';

  static final endpoint = Uri.https('api.anthropic.com', '/v1/messages');
  static const apiVersion = '2023-06-01';

  /// Server-side refusal fallback (`fallbacks: "default"`). The request is
  /// retried on another Anthropic model if a safety classifier declines it;
  /// data still only goes to Anthropic.
  static const fallbackBeta = 'server-side-fallback-2026-07-01';

  /// Thinking can't be disabled on Opus 5.5 and thinking tokens count
  /// against `max_tokens`, so the caller's output budget gets headroom.
  static const thinkingHeadroomTokens = 8000;

  /// Upper bound for a non-streaming request (keeps it within HTTP timeouts).
  static const maxRequestTokens = 16000;

  final CloudAiSettings _settings;
  final http.Client _http;
  final bool _ownsHttpClient;
  final Duration timeout;
  final bool enableServerSideFallback;

  @override
  String get displayName => 'Cloud AI (Anthropic Claude)';

  @override
  bool get isCloud => true;

  @override
  int get maxInputChars => 60000;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _settings.hasKey;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> complete({
    required String system,
    required String prompt,
    int maxOutputTokens = 2048,
  }) async {
    final apiKey = await _settings.getApiKey();
    if (apiKey == null) {
      AppLogger.event('cloud_llm.no_api_key');
      throw const LlmUnavailableException('No API key');
    }
    assert(endpoint.scheme == 'https');

    final maxTokens = (maxOutputTokens + thinkingHeadroomTokens)
        .clamp(1, maxRequestTokens);
    final body = <String, Object?>{
      'model': model,
      'max_tokens': maxTokens,
      'system': system,
      'messages': [
        {'role': 'user', 'content': prompt},
      ],
      // Opus 5.5 rejects temperature/top_p and disabled thinking; effort is
      // the quality control. Its default is "medium", so set it explicitly.
      'thinking': {'type': 'adaptive'},
      'output_config': {'effort': 'high'},
      if (enableServerSideFallback) 'fallbacks': 'default',
    };
    final headers = <String, String>{
      'content-type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': apiVersion,
      if (enableServerSideFallback) 'anthropic-beta': fallbackBeta,
    };

    AppLogger.event('cloud_llm.request');
    final http.Response response;
    try {
      response = await _http
          .post(endpoint, headers: headers, body: jsonEncode(body))
          .timeout(timeout);
    } on TimeoutException catch (e) {
      AppLogger.error('cloud_llm.request', e);
      throw const LlmException('Request timed out');
    } catch (e) {
      // ClientException / SocketException / HandshakeException etc.
      // Their messages can echo the URL or OS details; never forward them.
      AppLogger.error('cloud_llm.request', e);
      throw const LlmException('Network error');
    }

    if (response.statusCode != 200) {
      AppLogger.event('cloud_llm.http_${response.statusCode}');
      throw LlmException(_messageForStatus(response.statusCode));
    }
    return _parse(response);
  }

  String _parse(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (e) {
      AppLogger.error('cloud_llm.parse', e);
      throw const LlmException('Unexpected response from service');
    }
    if (decoded is! Map<String, Object?>) {
      throw const LlmException('Unexpected response from service');
    }

    final stopReason = decoded['stop_reason'];
    if (stopReason == 'refusal') {
      AppLogger.event('cloud_llm.refusal');
      throw const LlmException('The AI declined to process this document');
    }

    final content = decoded['content'];
    if (content is! List) {
      throw const LlmException('Unexpected response from service');
    }
    final text = StringBuffer();
    for (final block in content) {
      // Thinking blocks and anything else non-text are ignored.
      if (block is Map && block['type'] == 'text' && block['text'] is String) {
        text.write(block['text'] as String);
      }
    }

    if (stopReason == 'max_tokens') {
      // Truncated structured output is unusable.
      AppLogger.event('cloud_llm.max_tokens');
      throw const LlmException('Response was cut off');
    }
    if (text.isEmpty) {
      AppLogger.event('cloud_llm.empty');
      throw const LlmException('Empty response from service');
    }
    AppLogger.event('cloud_llm.success');
    return text.toString();
  }

  static String _messageForStatus(int status) {
    switch (status) {
      case 400:
        return 'Request rejected by service';
      case 401:
        return 'Authentication failed';
      case 402:
        return 'Billing problem with your Anthropic account';
      case 403:
        return 'Permission denied';
      case 404:
        return 'Model not available';
      case 408:
        return 'Request timed out';
      case 413:
        return 'Document too large';
      case 429:
        return 'Rate limited';
      default:
        if (status >= 500) return 'Service unavailable';
        return 'Unexpected response from service';
    }
  }

  /// Closes the HTTP client if this instance created it.
  void close() {
    if (_ownsHttpClient) _http.close();
  }
}
