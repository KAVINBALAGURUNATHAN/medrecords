import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

// Synthetic data only.
const _text = 'Dr. S. Kumar MBBS MD\nPt: Kavin\nDate: 15/09/26\nRx\nTab Metformin 500\n1-0-1 after food x 30d';

class _Text implements DocumentTextExtractor {
  _Text({this.text = _text, this.method = ExtractionMethod.pdfText});

  final String text;
  final ExtractionMethod method;

  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind,
          {void Function(String status)? onProgress}) async =>
      TextExtractionResult(text: text, method: method, pageCount: 1);
}

class _Llm implements LlmClient {
  _Llm({this.available = true, this.fail = false});

  final bool available;
  final bool fail;
  int calls = 0;

  @override
  bool get isCloud => false;
  @override
  String get displayName => 'device';
  @override
  int get maxInputChars => 10000;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    calls++;
    if (fail) throw const LlmException('boom');
    return jsonEncode({
      'document_type': 'prescription',
      'doctor': {'value': 'Dr. S. Kumar', 'evidence': 'Dr. S. Kumar', 'unclear': false},
      'hospital': {'value': 'Apollo Hospital', 'evidence': 'Apollo Hospital', 'unclear': false},
    });
  }
}

/// Reply in the StructuredLlmMedicalExtractor schema: one value from the
/// text, one invented.
const _cloudReply = <String, Object?>{
  'document_type': {'status': 'FOUND', 'value': 'prescription'},
  'doctor': {'status': 'FOUND', 'value': 'Dr. S. Kumar', 'evidence': 'Dr. S. Kumar MBBS MD'},
  'hospital': {'status': 'FOUND', 'value': 'Apollo Hospital', 'evidence': 'Apollo Hospital'},
};

class _Reader implements CloudDocumentReader {
  _Reader({this.fail = false});

  final bool fail;
  final texts = <String>[];
  final images = <(int, String)>[];

  int get calls => texts.length + images.length;

  @override
  Future<CloudReadResult> readText(String text) async {
    texts.add(text);
    if (fail) throw const LlmException('Cloud AI is busy. Please try again in a few minutes');
    return const CloudReadResult(provider: 'gemini', model: 'test-model-1', reply: _cloudReply);
  }

  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) async {
    images.add((bytes.length, mimeType));
    return const CloudReadResult(provider: 'claude', model: 'test-model-2', reply: _cloudReply);
  }
}

class _Repo implements DocumentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DocumentProcessingService service({
  LlmClient? device,
  CloudDocumentReader? cloud,
  DocumentTextExtractor? extractor,
  List<String>? filesRead,
}) =>
    DocumentProcessingService(
      textExtractor: extractor ?? _Text(),
      documents: _Repo(),
      fingerprinter: (_) async => 'hash',
      onDeviceLlm: device,
      cloudReader: cloud,
      readFile: (path) async {
        filesRead?.add(path);
        return Uint8List.fromList(const [1, 2, 3, 4]);
      },
    );

void main() {
  test('installed model -> hybrid (rules + on-device AI); ungrounded values are discarded', () async {
    final device = _Llm();
    final o = await service(device: device).analyze('x.pdf', DocumentFileKind.pdf);
    expect(device.calls, 1);
    expect(o.engine, ExtractionEngine.hybrid);
    expect(o.record.doctor.value, 'Dr. S. Kumar');
    expect(o.record.hospital.isMissing, isTrue, reason: '"Apollo Hospital" is not in the text');
    expect(o.rejectedAiValues, greaterThanOrEqualTo(1));
    expect(o.decisions['doctor']?.source, DecisionSource.both);
    expect(o.record.doctor.isFound, isTrue);
    expect(o.record.doctorRole, isNull, reason: 'unlabelled name: no role inferred');
  });

  test('model not installed -> rules, with an explanation', () async {
    final o = await service(device: _Llm(available: false)).analyze('x.pdf', DocumentFileKind.pdf);
    expect(o.engine, ExtractionEngine.rules);
    expect(o.aiFallbackReason, contains('not installed'));
  });

  test('on-device failure -> rules, never a crash', () async {
    final o = await service(device: _Llm(fail: true)).analyze('x.pdf', DocumentFileKind.pdf);
    expect(o.engine, ExtractionEngine.rules);
    expect(o.aiFallbackReason, isNotNull);
    expect(o.problem, isNull);
  });

  test('analyze() NEVER calls the cloud model', () async {
    final cloud = _Reader();
    final files = <String>[];
    final s = service(cloud: cloud, filesRead: files);
    final o = await s.analyze('x.pdf', DocumentFileKind.pdf);
    final photo = await service(cloud: cloud, extractor: _Text(text: '')).analyze('p.jpg', DocumentFileKind.image);
    expect(cloud.calls, 0);
    expect(files, isEmpty);
    expect(o.engine, ExtractionEngine.rules);
    expect(photo.problem, ProcessingProblem.noText);
  });

  test('analyzeWithCloud sends only the extracted text when it is usable, and grounds the reply', () async {
    final cloud = _Reader();
    final files = <String>[];
    final s = service(cloud: cloud, filesRead: files);
    final first = await s.analyze('x.pdf', DocumentFileKind.pdf);
    expect(s.cloudInputFor(first, DocumentFileKind.pdf), CloudInput.text);
    final o = await s.analyzeWithCloud(first, path: 'x.pdf', kind: DocumentFileKind.pdf);
    expect(cloud.texts, [_text]);
    expect(cloud.images, isEmpty);
    expect(files, isEmpty, reason: 'the original file is not read or sent');
    expect(o.engine, ExtractionEngine.cloudAi);
    expect(o.cloudInput, CloudInput.text);
    expect(o.cloudModel, 'test-model-1');
    expect(o.record.doctor.value, 'Dr. S. Kumar');
    expect(o.record.doctor.isFound, isTrue);
    expect(o.record.hospital.isMissing, isTrue, reason: 'invented value is dropped');
    expect(o.rejectedAiValues, greaterThanOrEqualTo(1));
  });

  test('analyzeWithCloud sends the photo when its OCR text is empty or poor', () async {
    for (final ocr in ['', '~~ |# @@ ;; ^^ \\\\ ¥¥ §§ ¶¶ ??']) {
      final cloud = _Reader();
      final files = <String>[];
      final s = service(
        cloud: cloud,
        filesRead: files,
        extractor: _Text(text: ocr, method: ExtractionMethod.ocr),
      );
      final first = await s.analyze('/tmp/scan.PNG', DocumentFileKind.image);
      expect(s.cloudInputFor(first, DocumentFileKind.image), CloudInput.image);
      final o = await s.analyzeWithCloud(first, path: '/tmp/scan.PNG', kind: DocumentFileKind.image);
      expect(files, ['/tmp/scan.PNG']);
      expect(cloud.texts, isEmpty, reason: 'OCR "$ocr"');
      expect(cloud.images, [(4, 'image/png')]);
      expect(o.problem, isNull);
      expect(o.cloudInput, CloudInput.image);
      expect(o.cloudModel, 'test-model-2');
      expect(o.record.hospital.value, 'Apollo Hospital');
      expect(o.record.hospital.isUncertain, isTrue);
      expect(o.record.hospital.reason, LlmMedicalExtractor.unverifiedReason);
      expect(o.record.doctor.isFound, isFalse);
      expect(o.record.type.isFound, isFalse);
    }
  });

  test('a PDF with no text has nothing to send', () async {
    final s = service(cloud: _Reader(), extractor: _Text(text: ''));
    final first = await s.analyze('x.pdf', DocumentFileKind.pdf);
    expect(s.cloudInputFor(first, DocumentFileKind.pdf), isNull);
    expect(
      () => s.analyzeWithCloud(first, path: 'x.pdf', kind: DocumentFileKind.pdf),
      throwsA(isA<LlmException>()),
    );
  });

  test('no cloud service in this build -> unavailable error; reader errors pass through', () async {
    final none = service();
    expect(none.cloudAvailable, isFalse);
    final first = await none.analyze('x.pdf', DocumentFileKind.pdf);
    expect(
      () => none.analyzeWithCloud(first, path: 'x.pdf', kind: DocumentFileKind.pdf),
      throwsA(isA<LlmUnavailableException>()),
    );

    final failing = service(cloud: _Reader(fail: true));
    expect(
      () => failing.analyzeWithCloud(first, path: 'x.pdf', kind: DocumentFileKind.pdf),
      throwsA(isA<LlmException>().having((e) => e.message, 'message', contains('busy'))),
    );
  });
}
