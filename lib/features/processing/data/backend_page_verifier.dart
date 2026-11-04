import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/security/app_logger.dart';
import '../domain/page_verification.dart';

/// [PageVerifier] over the app's own cloud service:
///
/// ```text
/// POST {baseUrl}/v1/verify
/// Authorization: Bearer {appToken}
/// {"schema_version":1,"input":{"pages":[{"page","mime_type","data","ocr_rows","targets"}, ...]}}
/// ```
///
/// One attempt per call; retries, backoff and the time budget belong to
/// the caller (PageVerificationService). Never logs page images, text,
/// values, replies or the token: only status codes and error codes.
class BackendPageVerifier implements PageVerifier {
  BackendPageVerifier({
    required String baseUrl,
    required String appToken,
    http.Client Function()? clientFactory,
    this.timeout = const Duration(seconds: 45),
  })  : _endpoint = Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/v1/verify'),
        _token = appToken,
        _clientFactory = clientFactory ?? http.Client.new;

  /// The service accepts this many pages and bytes per request.
  static const maxPages = 6;
  static const maxImageBytes = 8 * 1024 * 1024;

  final Uri _endpoint;
  final String _token;
  final http.Client Function() _clientFactory;
  final Duration timeout;

  @override
  Future<VerifyReply> verify(List<PageVerificationInput> pages, {VerificationCancel? cancel}) async {
    if (pages.isEmpty || pages.length > maxPages) throw const VerificationException(VerificationFailure.rejected);
    if (pages.fold<int>(0, (n, p) => n + p.jpeg.length) > maxImageBytes) {
      throw const VerificationException(VerificationFailure.rejected);
    }
    if (cancel?.isCancelled ?? false) throw const VerificationException(VerificationFailure.cancelled);
    final body = jsonEncode({
      'schema_version': 1,
      'input': {
        'pages': [
          for (final p in pages)
            {
              'page': p.plan.page,
              'mime_type': 'image/jpeg',
              'data': base64Encode(p.jpeg),
              'ocr_rows': [for (final r in p.rows) r.toJson()],
              'targets': p.plan.targetsJson(),
            },
        ],
      },
    });
    // A client per call, so Skip can abort this request only.
    final client = _clientFactory();
    var cancelled = false;
    cancel?.onCancel(() {
      cancelled = true;
      client.close();
    });
    final http.Response res;
    try {
      res = await client
          .post(
            _endpoint,
            headers: {
              'content-type': 'application/json',
              if (_token.isNotEmpty) 'authorization': 'Bearer $_token',
            },
            body: body,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const VerificationException(VerificationFailure.timeout);
    } catch (e) {
      if (cancelled) throw const VerificationException(VerificationFailure.cancelled);
      AppLogger.error('page_verifier.request', e);
      throw const VerificationException(VerificationFailure.network);
    } finally {
      client.close();
    }
    if (res.statusCode != 200) {
      final failure = switch (res.statusCode) {
        429 => VerificationFailure.rateLimited,
        503 || 502 || 504 || 500 => VerificationFailure.unavailable,
        _ => VerificationFailure.rejected,
      };
      AppLogger.event('page_verifier.failed status=${res.statusCode} error=${failure.code}');
      throw VerificationException(failure, retryAfter: _retryAfter(res.headers['retry-after']));
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      throw const VerificationException(VerificationFailure.badReply);
    }
    if (decoded is! Map || decoded['provider'] is! String || decoded['model'] is! String) {
      throw const VerificationException(VerificationFailure.badReply);
    }
    final reply = decoded['reply'];
    if (reply is! Map || reply['pages'] is! List) throw const VerificationException(VerificationFailure.badReply);
    final sent = {for (final p in pages) p.plan.page};
    return VerifyReply(
      provider: decoded['provider'] as String,
      model: decoded['model'] as String,
      pages: [
        for (final raw in reply['pages'] as List)
          if (PageCheck.fromJson(raw) case final p? when sent.contains(p.page)) p,
      ],
    );
  }

  static Duration? _retryAfter(String? v) {
    final s = int.tryParse(v?.trim() ?? '');
    return s == null || s < 0 ? null : Duration(seconds: s);
  }
}
