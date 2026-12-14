import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/security/app_logger.dart';
import '../../medicines/domain/medicine_name_check.dart';
import '../domain/cloud_document_reader.dart';
import '../domain/llm_client.dart';
import '../domain/verification/field_verification.dart';
import '../domain/verification/independent_pages.dart';
import '../../../l10n/l10n.dart';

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
class BackendCloudDocumentReader
    implements
        CloudDocumentReader,
        FieldVerifier,
        TranscriptReader,
        TypeDateReader,
        InstructionReader,
        MedicineNameVerifier {
  BackendCloudDocumentReader({
    required String baseUrl,
    required String appToken,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 120),
    this.typeDateTimeout = const Duration(seconds: 300),
  })  : _endpoint = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/extract'),
        _health = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/healthz'),
        _fields = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/verify_fields'),
        _transcribe = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/transcribe'),
        _classify = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/classify'),
        _instructions = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/instructions'),
        _medicineNames = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/verify-medicine-names'),
        _token = appToken,
        _http = httpClient ?? http.Client();

  /// A name look-up is shown while someone waits on the screen.
  static const nameCheckTimeout = Duration(seconds: 30);

  /// Photos larger than this are not sent.
  static const maxImageBytes = 8 * 1024 * 1024;

  static const supportedImageTypes = {'image/jpeg', 'image/png', 'image/webp'};

  /// Page images of one document per request (the service accepts 6).
  static const maxPages = 6;

  final Uri _endpoint;
  final Uri _health;
  final Uri _fields;
  final Uri _transcribe;
  final Uri _classify;
  final Uri _instructions;
  final Uri _medicineNames;
  final String _token;
  final http.Client _http;
  final Duration timeout;

  /// Background type-and-date reading: nobody is waiting on a screen, and a
  /// slow free-tier answer is still worth keeping.
  final Duration typeDateTimeout;

  @override
  Future<CloudReadResult> readText(String text) async {
    if (text.trim().isEmpty) throw LlmException(currentL10n.rvCloudNoText);
    return _send({'type': 'text', 'text': text});
  }

  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) async {
    if (!supportedImageTypes.contains(mimeType)) {
      throw LlmException(currentL10n.rvCloudImageKind);
    }
    if (bytes.isEmpty) throw LlmException(currentL10n.rvCloudPhotoEmpty);
    if (bytes.length > maxImageBytes) {
      throw LlmException(currentL10n.rvCloudPhotoTooLarge);
    }
    return _send({'type': 'image', 'mime_type': mimeType, 'data': base64Encode(bytes)});
  }

  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) async {
    if (pages.isEmpty) throw LlmException(currentL10n.rvCloudNoPages);
    if (pages.length > maxPages) throw LlmException(currentL10n.rvCloudTooManyPages);
    var total = 0;
    for (final p in pages) {
      if (!supportedImageTypes.contains(p.mimeType)) {
        throw LlmException(currentL10n.rvCloudImageKind);
      }
      if (p.bytes.isEmpty) throw const LlmException('A page image is empty');
      total += p.bytes.length;
    }
    if (total > maxImageBytes) {
      throw LlmException(currentL10n.rvCloudPagesTooLarge);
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

  /// Only the document type and printed date of up to six page images
  /// (POST /v1/classify), for background reading.
  @override
  Future<CloudReadResult> readTypeAndDate(List<CloudPage> pages) async {
    if (pages.isEmpty) throw LlmException(currentL10n.rvCloudNoPages);
    if (pages.length > maxPages) throw LlmException(currentL10n.rvCloudTooManyPages);
    var total = 0;
    for (final p in pages) {
      if (!supportedImageTypes.contains(p.mimeType)) throw LlmException(currentL10n.rvCloudImageKind);
      total += p.bytes.length;
    }
    if (total > maxImageBytes) throw LlmException(currentL10n.rvCloudPagesTooLarge);
    return _send({
      'type': 'image',
      'images': [
        for (final p in pages) {'mime_type': p.mimeType, 'data': base64Encode(p.bytes)},
      ],
    }, endpoint: _classify, timeout: typeDateTimeout);
  }

  /// One batch (at most [maxPages]) of a record's full reading (POST
  /// /v1/instructions). Same limits and wait as [readTypeAndDate].
  @override
  Future<CloudReadResult> readInstructions(List<CloudPage> pages) async {
    if (pages.isEmpty) throw LlmException(currentL10n.rvCloudNoPages);
    if (pages.length > maxPages) throw LlmException(currentL10n.rvCloudTooManyPages);
    var total = 0;
    for (final p in pages) {
      if (!supportedImageTypes.contains(p.mimeType)) throw LlmException(currentL10n.rvCloudImageKind);
      total += p.bytes.length;
    }
    if (total > maxImageBytes) throw LlmException(currentL10n.rvCloudPagesTooLarge);
    return _send({
      'type': 'image',
      'images': [
        for (final p in pages) {'mime_type': p.mimeType, 'data': base64Encode(p.bytes)},
      ],
    }, endpoint: _instructions, timeout: typeDateTimeout);
  }

  /// DEVELOPER ONLY: every printed line of up to six pages, kept apart from
  /// the extraction (POST /v1/transcribe).
  @override
  Future<CloudReadResult> transcribe(List<CloudPage> pages) {
    if (pages.isEmpty) throw LlmException(currentL10n.rvCloudNoPages);
    if (pages.length > maxPages) throw LlmException(currentL10n.rvCloudTooManyPages);
    return _send({
      'type': 'image',
      'images': [
        for (final p in pages) {'mime_type': p.mimeType, 'data': base64Encode(p.bytes)},
      ],
    }, endpoint: _transcribe);
  }

  /// Rule-first verification of some fields (POST /v1/verify_fields):
  /// the fields with their evidence and, for photos, the page images.
  @override
  Future<FieldVerificationReply> verifyFields(
    FieldVerificationRequest request, {
    List<CloudPage> images = const [],
  }) async {
    if (request.isEmpty) return const FieldVerificationReply(provider: '', model: '', results: []);
    if (images.length > maxPages) throw LlmException(currentL10n.rvCloudTooManyPages);
    var total = 0;
    for (final p in images) {
      if (!supportedImageTypes.contains(p.mimeType)) throw LlmException(currentL10n.rvCloudImageKind);
      total += p.bytes.length;
    }
    if (total > maxImageBytes) throw LlmException(currentL10n.rvCloudPagesTooLarge);
    final result = await _send({
      ...request.toJson(),
      if (images.isNotEmpty)
        'images': [
          for (final p in images) {'mime_type': p.mimeType, 'data': base64Encode(p.bytes)},
        ],
    }, endpoint: _fields);
    try {
      return FieldVerificationReply.parse(result.reply, request, provider: result.provider, model: result.model);
    } on FormatException {
      throw LlmException(currentL10n.rvCloudUnexpectedReply);
    }
  }

  /// Looks medicine names up online (POST /v1/verify-medicine-names). Only
  /// the name strings are sent. One result per name, in order; a reply
  /// that does not match reads as unclear. Names are never logged.
  @override
  Future<List<NameCheckResult>> verifyMedicineNames(List<String> names) async {
    if (names.isEmpty) return const [];
    final http.Response response;
    try {
      response = await _http
          .post(
            _medicineNames,
            headers: {
              'content-type': 'application/json',
              if (_token.isNotEmpty) 'authorization': 'Bearer $_token',
            },
            body: jsonEncode({'names': names}),
          )
          .timeout(nameCheckTimeout);
    } on TimeoutException {
      throw const LlmException('Cloud AI took too long to answer. Please try again later');
    } catch (e) {
      AppLogger.error('cloud_reader.medicine_names', e);
      throw LlmException(currentL10n.rvCloudUnreachable);
    }
    if (response.statusCode != 200) {
      final code = _errorCode(response.body);
      AppLogger.event('cloud_reader.medicine_names_failed status=${response.statusCode} error=${code ?? '-'}');
      throw _errorFor(response.statusCode, code);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw LlmException(currentL10n.rvCloudUnexpectedReply);
    }
    // {"results": [...]}; also accepted inside the usual {"reply": {...}}.
    final body = decoded is Map && decoded['reply'] is Map && decoded['results'] == null ? decoded['reply'] : decoded;
    final results = body is Map ? body['results'] : null;
    if (results is! List) throw LlmException(currentL10n.rvCloudUnexpectedReply);
    return [
      for (var i = 0; i < names.length; i++) i < results.length ? NameCheckResult.parse(results[i]) : NameCheckResult.unknown,
    ];
  }

  Future<CloudReadResult> _send(Map<String, Object?> input, {Uri? endpoint, Duration? timeout}) async {
    final http.Response response;
    try {
      response = await _http
          .post(
            endpoint ?? _endpoint,
            headers: {
              'content-type': 'application/json',
              if (_token.isNotEmpty) 'authorization': 'Bearer $_token',
            },
            body: jsonEncode({'schema_version': 1, 'input': input}),
          )
          .timeout(timeout ?? this.timeout);
    } on TimeoutException {
      throw const LlmException('Cloud AI took too long to answer. Please try again later');
    } catch (e) {
      AppLogger.error('cloud_reader.request', e);
      throw LlmException(currentL10n.rvCloudUnreachable);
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
      throw LlmException(currentL10n.rvCloudUnexpectedReply);
    }
    if (decoded is! Map ||
        decoded['reply'] is! Map ||
        decoded['provider'] is! String ||
        decoded['model'] is! String) {
      throw LlmException(currentL10n.rvCloudUnexpectedReply);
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
        'unauthorized' => LlmUnavailableException(currentL10n.rvCloudNotAccepted),
        'bad_request' => LlmException(currentL10n.rvCloudCannotUse),
        'too_large' => LlmException(currentL10n.rvCloudDocTooLarge),
        'rate_limited' => LlmException(currentL10n.rvCloudBusy),
        'model_unavailable' => const LlmUnavailableException('Cloud AI is not available right now. Please try again later'),
        _ => LlmException(currentL10n.rvCloudProblem),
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
