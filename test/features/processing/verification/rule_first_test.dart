import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/data/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/processing/domain/verification/field_verification.dart';
import 'package:medrecords/features/processing/domain/verification/rule_first.dart';
import 'package:medrecords/features/processing/domain/verification/gemini_full_reading.dart';

// Synthetic test data only. Rule-first verification: the rules' reading is
// primary; cloud AI only checks what the phone is unsure of or missed.

const _discharge = '''SYNTHETIC GENERAL HOSPITAL
DEPARTMENT OF MEDICINE
DISCHARGE SUMMARY
NAME: Mr. TEST PATIENT
AGE/SEX: 60Y/M
DEPT: MEDICINE
WARD: WARD 3
CONSULTANT: Dr. SAMPLE DOCTOR
DOA: 01.02.2025
DOD: 05.02.2025
DIAGNOSIS:
1. Synthetic Condition Alpha
INVESTIGATIONS:
ECHO (02.02.2025): Normal LV function, Grade ll MR
ECG (02.02.2025): NSR @ 70bpm''';

const _lab = '''SYNTHETIC DIAGNOSTICS
LABORATORY REPORT
Patient Name : Ms. SAMPLE
Age/Gender : 40 Y /F
Ref Doctor : Dr. TEST
Collected : 03/03/2025
Creatinine 0.9 mg/dL 0.6-1.1''';

class _Repo implements DocumentRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _NoExtractor implements DocumentTextExtractor {
  @override
  Future<TextExtractionResult> extract(String p, DocumentFileKind k, {void Function(String)? onProgress}) => throw 0;
}

/// Full mode: cloud AI's own reading (synthetic).
class _FullReader implements CloudDocumentReader {
  _FullReader({this.fail = false});

  final bool fail;
  var calls = 0;

  static const reply = <String, Object?>{
    'document_type': {'status': 'FOUND', 'value': 'discharge_summary'},
    'patient': {'status': 'FOUND', 'value': 'Mr. OTHER NAME', 'evidence': 'x'},
    'department': {'status': 'FOUND', 'value': 'DEPARTMENT OF MEDICINE', 'evidence': 'x'},
    'hospital': {'status': 'FOUND', 'value': 'SYNTHETIC GENERAL HOSPITAL', 'evidence': 'x'},
    'title': {'status': 'FOUND', 'value': 'DISCHARGE SUMMARY', 'evidence': 'x'},
    'discharge': {
      'hospital_course': {'status': 'FOUND', 'value': 'Treated conservatively.', 'evidence': 'x'},
      'items': [
        {'kind': 'procedure', 'text': 'Synthetic Scope', 'detail': 'Normal', 'date': '2025-02-02', 'evidence': 'x', 'status': 'FOUND'},
      ],
    },
  };

  Future<CloudReadResult> _r() async {
    calls++;
    if (fail) throw const LlmException('Cloud AI is busy');
    return const CloudReadResult(provider: 'gemini', model: 'full-model', reply: reply);
  }

  @override
  Future<CloudReadResult> readText(String text) => _r();
  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) => _r();
  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) => _r();
  @override
  Future<String?> providerName() async => 'gemini';
}

class _Reader implements CloudDocumentReader {
  @override
  Future<CloudReadResult> readText(String text) => throw StateError('full reading must not be used');
  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) => throw StateError('full reading must not be used');
  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) => throw StateError('full reading must not be used');
  @override
  Future<String?> providerName() async => 'gemini';
}

/// Answers each requested field with [decide] (null = no answer).
class _Verifier implements FieldVerifier {
  _Verifier(this.decide, {this.fail = false});

  final FieldVerificationResult? Function(FieldToVerify f) decide;
  final bool fail;
  final requests = <FieldVerificationRequest>[];
  final images = <List<CloudPage>>[];

  @override
  Future<FieldVerificationReply> verifyFields(FieldVerificationRequest request, {List<CloudPage> images = const []}) async {
    requests.add(request);
    this.images.add(images);
    if (fail) throw const LlmException('Cloud AI is busy');
    return FieldVerificationReply(provider: 'gemini', model: 'test-model', results: [
      for (final f in request.fields) ?decide(f),
      // Never asked: must be ignored.
      const FieldVerificationResult(
          fieldName: 'doc.hospital', decision: VerificationDecision.correctionSuggested, suggestedValue: 'OTHER'),
    ]);
  }
}

FieldVerificationResult _r(FieldToVerify f, VerificationDecision d, [String? suggestion]) =>
    FieldVerificationResult(fieldName: f.fieldName, decision: d, existingValue: f.existingValue, suggestedValue: suggestion);

DocumentProcessingService _service(FieldVerifier v) => DocumentProcessingService(
      textExtractor: _NoExtractor(),
      documents: _Repo(),
      fingerprinter: (_) async => '',
      cloudReader: _Reader(),
      fieldVerifier: v,
      readFile: (_) async => Uint8List.fromList([0xff, 0xd8, 0xff, 1]),
    );

Future<ProcessingOutcome> _read(DocumentProcessingService s, String text, {bool ocr = true}) => s.analyzeExtraction(
      TextExtractionResult(text: text, method: ocr ? ExtractionMethod.ocr : ExtractionMethod.pdfText, pageCount: 1),
    );

String? _echo(ExtractedRecord r) => r.discharge.of(DischargeItemKind.echo).firstOrNull?.value.detail;

void main() {
  test('a reliable value is never sent; uncertain/suspicious and missing ones are', () async {
    final v = _Verifier((f) => null);
    final s = _service(v);
    final first = await _read(s, _discharge);
    expect(first.record.type.value, DocumentType.dischargeSummary);
    final rf = RuleFirstVerification(first.record, first.extraction!);
    final need = {for (final a in rf.assessments) a.key: a};
    expect(need['doc.department']!.need, VerificationNeed.reliable, reason: 'the DEPT box value, written as read');
    expect(need['doc.patientName']!.need, VerificationNeed.reliable);
    expect(need['discharge.echo#0.detail']!.reason, 'ocr_lookalike', reason: '"Grade ll MR"');
    await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    final sent = {for (final f in v.requests.single.fields) f.fieldName};
    expect(sent, contains('discharge.echo#0.detail'));
    expect(sent, isNot(contains('doc.department')));
    expect(sent, isNot(contains('doc.patientName')));
    expect(sent, contains('discharge.hospitalCourse'), reason: 'missing section asked for');
    final echo = v.requests.single.fields.firstWhere((f) => f.fieldName == 'discharge.echo#0.detail');
    expect(echo.sourceText, contains('Grade ll MR'));
    expect(echo.headings, contains('INVESTIGATIONS:'));
    expect(v.images.single, hasLength(1), reason: 'a photo goes along: OCR may be wrong');
  });

  test('nothing uncertain or missing: no call at all', () async {
    final v = _Verifier((f) => null);
    final s = _service(v);
    final first = await _read(s, _lab, ocr: false);
    final rf = RuleFirstVerification(first.record, first.extraction!, includeMissing: false);
    expect(rf.toSend, isEmpty);
    // With missing fields allowed, only those are asked; every value the
    // rules read reliably stays out.
    final o = await s.analyzeWithCloud(first, path: 'x.pdf', kind: DocumentFileKind.pdf);
    final sent = v.requests.isEmpty ? const <FieldToVerify>[] : v.requests.single.fields;
    expect(sent.every((f) => f.reason == 'missing'), isTrue);
    expect(v.images.every((i) => i.isEmpty), isTrue, reason: 'a text PDF sends text only');
    expect(o.record.patientName.value, first.record.patientName.value);
  });

  test('CONFIRMED: value unchanged, checked by cloud AI; reliable fields untouched', () async {
    final v = _Verifier((f) => f.existingValue == null ? null : _r(f, VerificationDecision.confirmed));
    final s = _service(v);
    final first = await _read(s, _discharge);
    final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    expect(_echo(o.record), _echo(first.record));
    expect(o.record.discharge.of(DischargeItemKind.echo).single.isUncertain, isFalse);
    expect(o.reviews['discharge.echo#0.detail']!.status, FieldReviewStatus.geminiVerified);
    expect(o.record.department.value, first.record.department.value);
    expect(o.record.patientName.value, first.record.patientName.value);
    expect(o.record.hospital.value, first.record.hospital.value, reason: 'an unasked field in the reply is ignored');
    expect(o.reviews.containsKey('doc.hospital'), isFalse);
  });

  test('CORRECTION_SUGGESTED: the phone value stays, the suggestion is kept beside it for the user', () async {
    final v = _Verifier((f) => f.fieldName == 'discharge.echo#0.detail'
        ? _r(f, VerificationDecision.correctionSuggested, 'Normal LV function, Grade II MR')
        : null);
    final s = _service(v);
    final first = await _read(s, _discharge);
    final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    final item = o.record.discharge.of(DischargeItemKind.echo).single;
    expect(item.value.detail, _echo(first.record), reason: 'never replaced automatically');
    expect(item.alternatives['detail'], 'Normal LV function, Grade II MR');
    expect(item.isUncertain, isTrue);
    final review = o.reviews['discharge.echo#0.detail']!;
    expect((review.status, review.suggestedValue, review.suggestionSource),
        (FieldReviewStatus.conflicting, 'Normal LV function, Grade II MR', SuggestionSource.cloud));
    // Only if the user accepts every suggestion does the value change.
    expect(_echo(acceptAllSuggestions(o.record)), 'Normal LV function, Grade II MR');
  });

  test('INSUFFICIENT_EVIDENCE: original kept and flagged for review; no answer counts the same', () async {
    final v = _Verifier((f) => f.fieldName == 'discharge.echo#0.detail' ? _r(f, VerificationDecision.insufficientEvidence) : null);
    final s = _service(v);
    final first = await _read(s, _discharge);
    final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    final item = o.record.discharge.of(DischargeItemKind.echo).single;
    expect((item.value.detail, item.isUncertain), (_echo(first.record), true));
    expect(o.reviews['discharge.echo#0.detail']!.status, FieldReviewStatus.needsReview);
    expect(o.ruleFirst!.decisions['discharge.procedure#0.text'] ?? VerificationDecision.insufficientEvidence,
        VerificationDecision.insufficientEvidence);
  });

  test('MISSING_VALUE_FOUND: a suggestion only; the field stays empty until accepted', () async {
    final v = _Verifier((f) => switch (f.fieldName) {
          'discharge.hospitalCourse' => _r(f, VerificationDecision.missingValueFound, 'Treated and improved.'),
          'discharge.procedure#0.text' => _r(f, VerificationDecision.missingValueFound, 'Synthetic Scope'),
          _ => null,
        });
    final s = _service(v);
    final first = await _read(s, _discharge);
    final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    final hc = o.record.discharge.hospitalCourse;
    expect((hc.value, hc.isMissing, hc.alternative), (null, true, 'Treated and improved.'));
    final proc = o.record.discharge.of(DischargeItemKind.procedure).single;
    expect((proc.suggested, proc.value.text), (true, 'Synthetic Scope'));
    expect(withoutPendingSuggestions(o.record).discharge.of(DischargeItemKind.procedure), isEmpty,
        reason: 'not a value until the user accepts it');
    expect(o.reviews['discharge.hospitalCourse']!.suggestedValue, 'Treated and improved.');
    expect(o.reviews['discharge.hospitalCourse']!.originalValue, isNull);
  });

  test('missing + insufficient evidence: left empty, no review draft', () async {
    final v = _Verifier((f) => f.existingValue == null ? _r(f, VerificationDecision.insufficientEvidence) : null);
    final s = _service(v);
    final first = await _read(s, _discharge);
    final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    expect(o.record.discharge.hospitalCourse.isMissing, isTrue);
    expect(o.record.discharge.hospitalCourse.alternative, isNull);
    expect(o.reviews.containsKey('discharge.hospitalCourse'), isFalse);
  });

  test('a filled field is never "missing found", and a suggestion without a value is not a suggestion', () {
    const req = FieldVerificationRequest(documentType: 'x', fields: [
      FieldToVerify(fieldName: 'a', label: 'A', existingValue: 'v', sourceText: '', reason: 'uncertain'),
      FieldToVerify(fieldName: 'b', label: 'B', sourceText: '', reason: 'missing'),
    ]);
    final r = FieldVerificationReply.parse({
      'results': [
        {'field_name': 'a', 'decision': 'MISSING_VALUE_FOUND', 'suggested_value': 'w'},
        {'field_name': 'b', 'decision': 'CORRECTION_SUGGESTED', 'suggested_value': ''},
        {'field_name': 'c', 'decision': 'CONFIRMED'},
        {'field_name': 'a', 'decision': 'CONFIRMED'},
      ],
    }, req);
    expect([for (final x in r.results) (x.fieldName, x.decision)], [
      ('a', VerificationDecision.correctionSuggested),
      ('b', VerificationDecision.insufficientEvidence),
    ]);
    expect(() => FieldVerificationReply.parse({'pages': []}, req), throwsFormatException);
  });

  test('API failure: an error, and the reading stays exactly as it was', () async {
    final v = _Verifier((f) => null, fail: true);
    final s = _service(v);
    final first = await _read(s, _discharge);
    await expectLater(s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image), throwsA(isA<LlmException>()));
    expect(_echo(first.record), contains('Grade ll MR'));
    expect(first.ruleFirst, isNull);
  });

  test('malformed reply from the service: an error, nothing changes', () async {
    final client = MockClient((req) async {
      expect(req.url.path, '/v1/verify_fields');
      final body = jsonDecode(req.body) as Map;
      expect(body['schema_version'], 1);
      expect((body['input'] as Map)['fields'], isNotEmpty);
      return http.Response(jsonEncode({'provider': 'gemini', 'model': 'm', 'reply': {'not_results': 1}}), 200);
    });
    final reader = BackendCloudDocumentReader(baseUrl: 'http://x', appToken: 't', httpClient: client);
    final s = DocumentProcessingService(
      textExtractor: _NoExtractor(),
      documents: _Repo(),
      fingerprinter: (_) async => '',
      cloudReader: reader,
      readFile: (_) async => Uint8List.fromList([0xff, 0xd8, 0xff, 1]),
    );
    expect(s.fieldVerifier, same(reader), reason: 'the production reader verifies fields');
    final first = await _read(s, _discharge);
    await expectLater(s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image), throwsA(isA<LlmException>()));
    expect(_echo(first.record), contains('Grade ll MR'));
  });

  test('the same check is not sent twice (cache by content and pipeline version)', () async {
    final v = _Verifier((f) => null);
    final s = _service(v);
    final first = await _read(s, _discharge);
    await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
    expect(v.requests, hasLength(1));
  });

  test('a reading with nothing to protect (no text) still gets a full cloud reading', () async {
    final v = _Verifier((f) => null);
    final s = _service(v);
    final empty = await _read(s, '');
    expect(DocumentProcessingService.ruleFirstApplies(empty), isFalse);
  });

  test('a "correction" to the same day written another way is agreement', () {
    final r = ExtractedRecord(
      type: const ExtractedField.found(DocumentType.dischargeSummary),
      discharge: ExtractedDischarge(admissionDate: ExtractedField.uncertain(DateTime(2025, 2, 1), reason: 'x')),
    );
    const e = TextExtractionResult(text: 'DOA: 01.02.2025', method: ExtractionMethod.ocr, pageCount: 1);
    final rf = RuleFirstVerification(r, e, includeMissing: false);
    expect(rf.toSend.map((a) => a.key), ['discharge.admissionDate']);
    final o = rf.apply(const FieldVerificationReply(provider: 'g', model: 'm', results: [
      FieldVerificationResult(
          fieldName: 'discharge.admissionDate',
          decision: VerificationDecision.correctionSuggested,
          suggestedValue: '01.02.2025'),
    ]));
    expect(o.decisions['discharge.admissionDate'], VerificationDecision.confirmed);
    expect(o.record.discharge.admissionDate.alternative, isNull);
    expect(o.record.discharge.admissionDate.isFound, isTrue);
    expect(o.reviews['discharge.admissionDate']!.status, FieldReviewStatus.geminiVerified);
  });

  test('OCR look-alike check', () {
    expect(RuleFirstVerification.ocrSuspicious('Grade ll MR'), isTrue);
    expect(RuleFirstVerification.ocrSuspicious('Slow flow in LAD& RCA'), isTrue);
    expect(RuleFirstVerification.ocrSuspicious('Hb 1O.2'), isTrue);
    expect(RuleFirstVerification.ocrSuspicious('Grade II MR, LAD & RCA, 11 mg, Hb 10.2'), isFalse);
  });

  group('full mode (developer / benchmark): cloud AI also reads every field', () {
    DocumentProcessingService full(FieldVerifier v, CloudDocumentReader r) => DocumentProcessingService(
          textExtractor: _NoExtractor(),
          documents: _Repo(),
          fingerprinter: (_) async => '',
          cloudReader: r,
          fieldVerifier: v,
          verificationMode: () => CloudVerificationMode.full,
          readFile: (_) async => Uint8List.fromList([0xff, 0xd8, 0xff, 1]),
        );

    test('reliable values never change; differences are only recorded', () async {
      final reader = _FullReader();
      final s = full(_Verifier((f) => null), reader);
      final first = await _read(s, _discharge);
      final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
      expect(reader.calls, 1);
      expect(o.record.patientName.value, first.record.patientName.value);
      expect(o.record.department.value, first.record.department.value, reason: 'the DEPT box value stays');
      final differs = {for (final d in o.ruleFirst!.reliableDiffers) d.key: d.gemini};
      expect(differs['doc.patientName'], 'Mr. OTHER NAME');
      expect(differs['doc.department'], 'DEPARTMENT OF MEDICINE');
      expect(o.ruleFirst!.gemini, isNotNull);
    });

    test('missing values come from the full reading as suggestions only', () async {
      final s = full(_Verifier((f) => f.existingValue == null ? _r(f, VerificationDecision.insufficientEvidence) : null), _FullReader());
      final first = await _read(s, _discharge);
      final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
      final hc = o.record.discharge.hospitalCourse;
      expect((hc.value, hc.alternative), (null, 'Treated conservatively.'));
      expect(o.reviews['discharge.hospitalCourse']!.reason, 'gemini_full_extraction_added');
      final proc = o.record.discharge.of(DischargeItemKind.procedure).single;
      expect((proc.suggested, proc.value.text, proc.value.detail), (true, 'Synthetic Scope', 'Normal'));
      expect(o.ruleFirst!.addedByGemini, containsAll(['discharge.hospitalCourse', 'discharge.procedure#*']));
      expect(withoutPendingSuggestions(o.record).discharge.of(DischargeItemKind.procedure), isEmpty);
    });

    test('a failed full reading loses only the second opinion', () async {
      final s = full(_Verifier((f) => f.fieldName == 'discharge.echo#0.detail' ? _r(f, VerificationDecision.confirmed) : null),
          _FullReader(fail: true));
      final first = await _read(s, _discharge);
      final o = await s.analyzeWithCloud(first, path: 'p.jpg', kind: DocumentFileKind.image);
      expect(o.ruleFirst!.gemini, isNull);
      expect(o.reviews['discharge.echo#0.detail']!.status, FieldReviewStatus.geminiVerified);
    });

    test('the full reading maps every discharge section', () {
      final r = GeminiFullReading.toRecord(_FullReader.reply);
      expect(r.title.value, 'DISCHARGE SUMMARY');
      expect(r.discharge.hospitalCourse.value, 'Treated conservatively.');
      expect(r.discharge.items.single.value.date, DateTime(2025, 2, 2));
      expect(r.title.isUncertain, isTrue, reason: 'a second opinion, never FOUND by itself');
    });
  });
}
