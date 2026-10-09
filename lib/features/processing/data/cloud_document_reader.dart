import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/security/app_logger.dart';
import '../domain/cloud_document_reader.dart';
import '../domain/llm_client.dart';

/// [CloudDocumentReader] over the app's own cloud AI service:
///
/// ```text
/// POST {baseUrl}/v1/extract
/// Authorization: Bearer {appToken}
/// {"schema_version":1,"input":{"type":"text","text":"..."}}
/// {"schema_version":1,"input":{"type":"image","mime_type":"image/jpeg","data":"<base64>"}}
/// {"schema_version":1,"input":{"type":"image","images":[{"mime_type":"image/jpeg","data":"<base64>"}, ...]}}
/// ```
///
/// The service picks the AI provider and model and answers with
/// {"provider","model","reply"}. No provider API key is ever on the phone.
///
/// Error messages are fixed, safe strings: response bodies, document text,
/// images, replies and the token are never logged or shown.
class BackendCloudDocumentReader implements CloudDocumentReader {
  BackendCloudDocumentReader({
    required String baseUrl,
    required String appToken,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 120),
  })  : _endpoint = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/extract'),
        _health = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/healthz'),
        _token = appToken,
        _http = httpClient ?? http.Client();

  /// Photos larger than this are not sent.
  static const maxImageBytes = 8 * 1024 * 1024;

  static const supportedImageTypes = {'image/jpeg', 'image/png', 'image/webp'};

  /// Page images of one document per request (the service accepts 6).
  static const maxPages = 6;

  final Uri _endpoint;
  final Uri _health;
  final String _token;
  final http.Client _http;
  final Duration timeout;

  @override
  Future<CloudReadResult> readText(String text) async {
    if (text.trim().isEmpty) throw const LlmException('There is no text to send');
    return _send({'type': 'text', 'text': text});
  }

  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) async {
    if (!supportedImageTypes.contains(mimeType)) {
      throw const LlmException('This kind of image cannot be sent to cloud AI');
    }
    if (bytes.isEmpty) throw const LlmException('The photo is empty');
    if (bytes.length > maxImageBytes) {
      throw const LlmException('This photo is too large to send (over 8 MB). Try a smaller photo');
    }
    return _send({'type': 'image', 'mime_type': mimeType, 'data': base64Encode(bytes)});
  }

  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) async {
    if (pages.isEmpty) throw const LlmException('There are no pages to send');
    if (pages.length > maxPages) throw const LlmException('Too many pages to send at once');
    var total = 0;
    for (final p in pages) {
      if (!supportedImageTypes.contains(p.mimeType)) {
        throw const LlmException('This kind of image cannot be sent to cloud AI');
      }
      if (p.bytes.isEmpty) throw const LlmException('A page image is empty');
      total += p.bytes.length;
    }
    if (total > maxImageBytes) {
      throw const LlmException('These pages are too large to send (over 8 MB together)');
    }
    return _send({
      'type': 'image',
      'images': [
        for (final p in pages) {'mime_type': p.mimeType, 'data': base64Encode(p.bytes)},
      ],
    });
  }

  @override
  Future<String?> providerName() async {
    try {
      final res = await _http.get(_health).timeout(const Duration(seconds: 10));
      final j = jsonDecode(res.body);
      final p = j is Map ? j['provider'] : null;
      return p is String && RegExp(r'^[a-z][a-z0-9_-]{0,31}$').hasMatch(p) ? p : null;
    } catch (_) {
      return null;
    }
  }

  Future<CloudReadResult> _send(Map<String, Object?> input) async {
    final http.Response response;
    try {
      response = await _http
          .post(
            _endpoint,
            headers: {
              'content-type': 'application/json',
              if (_token.isNotEmpty) 'authorization': 'Bearer $_token',
            },
            body: jsonEncode({'schema_version': 1, 'input': input}),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const LlmException('Cloud AI took too long to answer. Please try again later');
    } catch (e) {
      AppLogger.error('cloud_reader.request', e);
      throw const LlmException('Could not reach the cloud AI service. Check your internet connection');
    }

    if (response.statusCode != 200) {
      final code = _errorCode(response.body);
      AppLogger.event('cloud_reader.failed status=${response.statusCode} error=${code ?? '-'}');
      throw _errorFor(response.statusCode, code);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const LlmException('The cloud AI service sent an unexpected reply');
    }
    if (decoded is! Map ||
        decoded['reply'] is! Map ||
        decoded['provider'] is! String ||
        decoded['model'] is! String) {
      throw const LlmException('The cloud AI service sent an unexpected reply');
    }
    return CloudReadResult(
      provider: decoded['provider'] as String,
      model: decoded['model'] as String,
      reply: (decoded['reply'] as Map).map((k, v) => MapEntry('$k', v)),
    );
  }

  static const _knownCodes = {
    'unauthorized',
    'bad_request',
    'too_large',
    'rate_limited',
    'model_unavailable',
    'model_error',
  };

  /// Only a known error code is taken from the body; nothing else is read.
  static String? _errorCode(String body) {
    try {
      final j = jsonDecode(body);
      final code = j is Map ? j['error'] : null;
      return _knownCodes.contains(code) ? code as String : null;
    } catch (_) {
      return null;
    }
  }

  static LlmException _errorFor(int status, String? code) => switch (code ?? _codeForStatus(status)) {
        'unauthorized' => const LlmUnavailableException('The cloud AI service did not accept this app'),
        'bad_request' => const LlmException('The cloud AI service could not use this document'),
        'too_large' => const LlmException('This document is too large for cloud AI'),
        'rate_limited' => const LlmException('Cloud AI is busy. Please try again in a few minutes'),
        'model_unavailable' => const LlmUnavailableException('Cloud AI is not available right now. Please try again later'),
        _ => const LlmException('The cloud AI service had a problem reading this document'),
      };

  static String? _codeForStatus(int status) => switch (status) {
        401 || 403 => 'unauthorized',
        400 => 'bad_request',
        413 => 'too_large',
        429 => 'rate_limited',
        503 => 'model_unavailable',
        _ => null,
      };

  void close() => _http.close();
}
