import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/domain/cloud_check_records.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/application/cloud_check_job.dart';
import 'package:medrecords/features/processing/application/page_verification_service.dart';
import 'package:medrecords/features/processing/data/backend_page_verifier.dart';
import 'package:medrecords/features/processing/data/drift_page_verification_store.dart';
import 'package:medrecords/features/processing/data/image_quality_probe.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/page_quality.dart';
import 'package:medrecords/features/processing/domain/page_verification.dart';
import 'package:medrecords/features/processing/domain/page_verification_store.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

/// The cloud check service, client and background job with FAKE replies:
/// no network in any test. Synthetic documents only.

final _png = Uint8List.fromList(img.encodePng(() {
  final im = img.Image(width: 1000, height: 1400);
  img.fill(im, color: img.ColorRgb8(245, 245, 245));
  for (var y = 200; y < 330; y += 100) {
    for (var x = 100; x < 900; x += 6) {
      img.fillRect(im, x1: x, y1: y, x2: x + 2, y2: y + 30, color: img.ColorRgb8(20, 20, 20));
    }
  }
  return im;
}()));

class FakePages implements PageImageSet {
  FakePages([this.count = 1]);
  final int count;
  @override
  Future<int> pageCount() async => count;
  @override
  Future<LoadedPageImage?> load(int page) async => LoadedPageImage(source: PageImageSource.encoded(_png), hash: 'hash-p$page');
  @override
  Future<void> close() async {}
}

/// Programmable verifier: each call takes the next answer (a reply, an
/// exception, or a future that never completes).
class FakeVerifier implements PageVerifier {
  FakeVerifier(this.answers);
  final List<Object> answers;
  final calls = <List<PageVerificationInput>>[];

  @override
  Future<VerifyReply> verify(List<PageVerificationInput> pages, {VerificationCancel? cancel}) {
    calls.add(pages);
    final a = answers.isEmpty ? const VerificationException(VerificationFailure.unavailable) : answers.removeAt(0);
    if (a is VerificationException) return Future.error(a);
    if (a is Completer<VerifyReply>) return a.future;
    return Future.value(a as VerifyReply);
  }
}

LayoutRow _row(String text, double top, {int page = 1, double conf = 0.95}) =>
    LayoutRow(text, page: page, lines: [OcrLine(text, left: 100, top: top, right: 900, bottom: top + 30, confidence: conf)]);

final _extraction = TextExtractionResult(
  text: 'Haemoglobin 131 g/dL 13.5 - 17.5\nUHID: SYN-0042',
  method: ExtractionMethod.ocr,
  pageCount: 1,
  layout: [_row('Haemoglobin 131 g/dL 13.5 - 17.5', 200), _row('UHID: SYN-0042', 300)],
);
const _record = ExtractedRecord(
  type: ExtractedField.found(DocumentType.labReport),
  labResults: [ExtractedItem(LabResult(testName: 'Haemoglobin', value: '131', unit: 'g/dL', referenceRange: '13.5 - 17.5', page: 1))],
);

VerifyReply _reply({String value = '13.1'}) => VerifyReply(provider: 'gemini', model: 'fake-model', pages: [
      PageCheck(page: 1, readability: 'clear', fields: [
        FieldCheck(
          fieldKey: 'lab:haemoglobin#0.value',
          status: FieldCheckStatus.differs,
          imageValue: value,
          box: const PageBox(100, 140, 900, 165),
        ),
      ]),
    ]);

void main() {
  late AppDatabase db;
  late DriftPageVerificationStore store;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = DriftPageVerificationStore(db);
    await db.into(db.documents).insert(
          DocumentsCompanion.insert(documentType: 'labReport', title: 'Synthetic', filePath: 'f1.jpg', fileKind: 'image'),
        );
  });
  tearDown(() => db.close());

  PageVerificationService service(PageVerifier? v, {VerificationMode mode = VerificationMode.balanced}) =>
      PageVerificationService(verifier: v, store: store, mode: () => mode, delay: (_) async {});

  Future<CloudCheckRun> check(PageVerificationService s, {Duration budget = const Duration(seconds: 12), VerificationCancel? cancel}) =>
      s.checkRecord(extraction: _extraction, record: _record, reviews: const {}, pages: FakePages(), budget: budget, cancel: cancel);

  test('a decimal error comes back as a suggestion; the OCR value is not changed', () async {
    final v = FakeVerifier([_reply()]);
    final run = await check(service(v));
    expect(run.status, DocumentVerificationStatus.cloudChecked);
    final item = run.result!.record.labResults.single;
    expect((item.value.value, item.alternatives['value']), ('131', '13.1'));
    // What was sent: the planned page with its OCR rows (identifier text redacted).
    final sent = v.calls.single.single;
    expect(sent.plan.scope, CheckScope.page);
    expect(sent.rows.map((r) => r.text), contains(isNot(contains('SYN-0042'))));
    expect(sent.rows.every((r) => !r.text.contains('SYN-0042')), isTrue);
    expect(sent.plan.fields.map((f) => f.fieldKey), contains('lab:haemoglobin#0.value'));
  });

  test('the identifier line is blacked out on the page image', () async {
    final v = FakeVerifier([_reply()]);
    await check(service(v));
    final jpeg = img.decodeJpg(v.calls.single.single.jpeg)!;
    final scale = jpeg.height / 1400;
    final p = jpeg.getPixel((500 * scale).round(), (315 * scale).round());
    expect(p.r, lessThan(40));
  });

  test('429 is retried with backoff, then succeeds', () async {
    final v = FakeVerifier([
      const VerificationException(VerificationFailure.rateLimited, retryAfter: Duration(seconds: 2)),
      _reply(),
    ]);
    final waits = <Duration>[];
    final s = PageVerificationService(verifier: v, store: store, mode: () => VerificationMode.balanced, delay: (d) async => waits.add(d));
    final run = await check(s);
    expect(v.calls, hasLength(2));
    expect(waits.single, greaterThanOrEqualTo(const Duration(seconds: 2)));
    expect(run.status, DocumentVerificationStatus.cloudChecked);
  });

  test('429 every time: the page is left pending (never marked checked)', () async {
    final v = FakeVerifier([
      for (var i = 0; i < 3; i++) const VerificationException(VerificationFailure.rateLimited),
    ]);
    final run = await check(service(v));
    expect(v.calls, hasLength(3));
    expect(run.status, DocumentVerificationStatus.pending);
    expect(run.result, isNull);
    expect(run.pending.single.plan.page, 1);
  });

  test('timeout: the time limit ends the wait; the page is pending', () async {
    final never = Completer<VerifyReply>();
    final v = FakeVerifier([never]);
    final run = await check(service(v), budget: const Duration(milliseconds: 300));
    expect(run.status, DocumentVerificationStatus.pending);
    expect(run.pending, hasLength(1));
  });

  test('Skip cancels the request; the page is pending', () async {
    final never = Completer<VerifyReply>();
    final v = FakeVerifier([never]);
    final cancel = VerificationCancel();
    final f = check(service(v), cancel: cancel);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    cancel.cancel();
    final run = await f;
    expect(run.status, DocumentVerificationStatus.pending);
  });

  test('a refused request is not retried and is not pretended checked', () async {
    final v = FakeVerifier([const VerificationException(VerificationFailure.rejected)]);
    final run = await check(service(v));
    expect(v.calls, hasLength(1));
    expect(run.status, DocumentVerificationStatus.failed);
    expect(run.failed, hasLength(1));
  });

  test('no cloud service in this build: unavailable, nothing sent', () async {
    final run = await check(service(null));
    expect(run.status, DocumentVerificationStatus.unavailable);
  });

  test('PDF text is exact: nothing sent', () async {
    final v = FakeVerifier([]);
    final run = await service(v).checkRecord(
      extraction: const TextExtractionResult(text: 'x', method: ExtractionMethod.pdfText, pageCount: 1),
      record: _record,
      reviews: const {},
      pages: FakePages(),
    );
    expect(run.status, DocumentVerificationStatus.locallyChecked);
    expect(v.calls, isEmpty);
  });

  test('reprocessing an unchanged page uses the cache: nothing is sent again', () async {
    final v = FakeVerifier([_reply()]);
    final s = service(v);
    final first = await check(s);
    await s.recordRun(1, first);
    final second = await check(s);
    expect(v.calls, hasLength(1));
    expect(second.status, DocumentVerificationStatus.cloudChecked);
    expect(second.result!.record.labResults.single.alternatives['value'], '13.1');
  });

  test('after the app was closed mid-check, the job finishes it without changing saved values', () async {
    // 1. Import: the check was skipped; the record was saved as pending.
    final skipped = await check(service(FakeVerifier([const VerificationException(VerificationFailure.network)])));
    expect(skipped.status, DocumentVerificationStatus.pending);
    await service(null).recordRun(1, skipped);
    await store.markRunning(1, 1, 'page'); // the app closed while it ran
    // 2. Next start: the job resets it and finishes it.
    final records = FakeRecords();
    final job = CloudCheckJob(
      service: service(FakeVerifier([_reply()])),
      store: store,
      records: records,
      textExtractor: FakeExtractor(),
      tempDir: () => Directory.systemTemp.createTemp('cc'),
    );
    expect(await job.run(), 1);
    expect(records.status, DocumentVerificationStatus.cloudChecked);
    expect(records.changedValues, isEmpty, reason: 'saved values never change automatically');
    final r = records.saved.firstWhere((r) => r.fieldKey == 'lab:haemoglobin#0.value');
    expect((r.status, r.originalValue, r.suggestedValue, r.suggestionSource),
        (FieldReviewStatus.needsReview, '131', '13.1', SuggestionSource.cloud));
    expect(records.approved, {'lab:haemoglobin#0': false}, reason: 'out of Test Results until settled');
    expect(await store.pending(), isEmpty);
  });

  test('the job gives a page up after repeated failures', () async {
    final s = service(FakeVerifier([]));
    await store.enqueue(documentId: 1, page: 1, pageHash: 'hash-p1', scope: 'page', mode: VerificationMode.balanced, targetsJson: '{}');
    final records = FakeRecords();
    final job = CloudCheckJob(
      service: s,
      store: store,
      records: records,
      textExtractor: FakeExtractor(),
      tempDir: () => Directory.systemTemp.createTemp('cc'),
    );
    for (var i = 0; i < PageVerificationService.maxRuns; i++) {
      await job.run();
    }
    expect((await store.ofDocument(1)).single.status, PageCheckState.failed);
    expect(records.status, DocumentVerificationStatus.failed);
  });

  group('BackendPageVerifier (mock HTTP, no network)', () {
    PageVerificationInput input() => PageVerificationInput(
          plan: const PagePlan(page: 1, scope: CheckScope.page),
          jpeg: Uint8List.fromList([1, 2, 3]),
          rows: const [OcrRowRef(id: 'p1r0', index: 0, text: 'Hb 13.1')],
        );

    test('sends pages, rows and targets; parses the reply', () async {
      late Map<String, dynamic> body;
      final v = BackendPageVerifier(
        baseUrl: 'https://example.invalid/',
        appToken: 't',
        clientFactory: () => MockClient((req) async {
          expect(req.url.path, '/v1/verify');
          expect(req.headers['authorization'], 'Bearer t');
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'provider': 'gemini',
              'model': 'm1',
              'reply': {
                'pages': [
                  {
                    'page': 1,
                    'readability': 'clear',
                    'rows': [
                      {'id': 'p1r0', 'status': 'MATCHES', 'image_text': 'Hb 13.1', 'box': null},
                    ],
                    'missing_text': [],
                    'field_checks': [],
                    'ambiguities': [],
                  },
                  {'page': 9, 'readability': 'clear'},
                ],
              },
            }),
            200,
          );
        }),
      );
      final r = await v.verify([input()]);
      expect(r.model, 'm1');
      expect(r.pages.single.rows.single.status, RowStatus.matches);
      final page = (body['input'] as Map)['pages'][0] as Map;
      expect(page['ocr_rows'][0]['id'], 'p1r0');
      expect(page['targets']['scope'], 'page');
    });

    test('429 maps to rate limited with Retry-After; 503 to unavailable; 400 refused', () async {
      Future<VerificationException> fail(int status, [Map<String, String> headers = const {}]) async {
        final v = BackendPageVerifier(
          baseUrl: 'https://example.invalid',
          appToken: 't',
          clientFactory: () => MockClient((_) async => http.Response('{"error":"x"}', status, headers: headers)),
        );
        try {
          await v.verify([input()]);
        } on VerificationException catch (e) {
          return e;
        }
        throw StateError('no failure');
      }

      final e429 = await fail(429, {'retry-after': '7'});
      expect((e429.failure, e429.retryAfter), (VerificationFailure.rateLimited, const Duration(seconds: 7)));
      expect((await fail(503)).failure, VerificationFailure.unavailable);
      expect((await fail(400)).failure, VerificationFailure.rejected);
    });

    test('logs carry no page content', () async {
      final logs = <String>[];
      final old = debugPrint;
      debugPrint = (String? m, {int? wrapWidth}) => logs.add(m ?? '');
      try {
        final v = BackendPageVerifier(
          baseUrl: 'https://example.invalid',
          appToken: 'secret-token',
          clientFactory: () => MockClient((_) async => http.Response('{"error":"rate_limited"}', 429)),
        );
        await expectLater(v.verify([input()]), throwsA(isA<VerificationException>()));
      } finally {
        debugPrint = old;
      }
      expect(logs.join('\n'), isNot(contains('Hb 13.1')));
      expect(logs.join('\n'), isNot(contains('secret-token')));
    });
  });
}

class FakeExtractor implements DocumentTextExtractor {
  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) async =>
      _extraction;
}

class FakeRecords implements CloudCheckRecords {
  final saved = <FieldReview>[];
  final changedValues = <String>[];
  Map<String, bool> approved = {};
  DocumentVerificationStatus? status;

  @override
  Future<MedicalDocument?> findById(int id) async => MedicalDocument(
        id: id,
        type: DocumentType.labReport,
        title: 'Synthetic',
        fileRef: 'f1.jpg',
        fileKind: DocumentFileKind.image,
        createdAt: DateTime(2026, 11, 1),
        labResults: const [LabResult(testName: 'Haemoglobin', value: '131', unit: 'g/dL', referenceRange: '13.5 - 17.5', page: 1)],
      );

  @override
  Future<Uint8List> readPage(DocumentPage page) async => _png;

  @override
  Future<void> saveFieldReviews(int documentId, List<FieldReview> reviews) async => saved.addAll(reviews);

  @override
  Future<void> setVerificationStatus(int documentId, DocumentVerificationStatus s, {DateTime? at}) async => status = s;

  @override
  Future<void> setLabRowsApproved(int documentId, Map<String, bool> byRowKey) async => approved = byRowKey;

  @override
  Future<void> useCloudReading(int documentId, FieldReview review) async => changedValues.add(review.fieldKey);

  @override
  Future<void> keepSavedValue(int documentId, FieldReview review) async {}
}
