import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

// Synthetic data only.
const _text = 'Dr. S. Kumar MBBS MD\nPt: Kavin\nDate: 15/09/26\nRx\nTab Metformin 500\n1-0-1 after food x 30d';

class _Text implements DocumentTextExtractor {
  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind,
          {void Function(String status)? onProgress}) async =>
      const TextExtractionResult(text: _text, method: ExtractionMethod.pdfText, pageCount: 1);
}

class _Llm implements LlmClient {
  _Llm({required this.isCloud, this.available = true, this.fail = false});

  @override
  final bool isCloud;
  final bool available;
  final bool fail;
  int calls = 0;

  @override
  String get displayName => isCloud ? 'cloud' : 'device';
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

class _Repo implements DocumentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DocumentProcessingService service({LlmClient? device, LlmClient? cloud}) => DocumentProcessingService(
      textExtractor: _Text(),
      documents: _Repo(),
      fingerprinter: (_) async => 'hash',
      onDeviceLlm: device,
      cloudLlm: cloud,
    );

void main() {
  test('installed model -> hybrid (rules + on-device AI); ungrounded values are discarded', () async {
    final device = _Llm(isCloud: false);
    final o = await service(device: device).analyze('x.pdf', DocumentFileKind.pdf);
    expect(device.calls, 1);
    expect(o.engine, ExtractionEngine.hybrid);
    expect(o.record.doctor.value, 'Dr. S. Kumar');
    expect(o.record.hospital.isMissing, isTrue, reason: '"Apollo Hospital" is not in the text');
    expect(o.rejectedAiValues, greaterThanOrEqualTo(1));
    // Both read the doctor; the rules' doubt (unlabelled letterhead name)
    // is kept: agreement never upgrades UNCERTAIN to FOUND.
    expect(o.decisions['doctor']?.source, DecisionSource.both);
    expect(o.record.doctor.isUncertain, isTrue);
  });

  test('model not installed -> rules, with an explanation', () async {
    final o = await service(device: _Llm(isCloud: false, available: false)).analyze('x.pdf', DocumentFileKind.pdf);
    expect(o.engine, ExtractionEngine.rules);
    expect(o.aiFallbackReason, contains('not installed'));
  });

  test('on-device failure -> rules, never a crash', () async {
    final o = await service(device: _Llm(isCloud: false, fail: true)).analyze('x.pdf', DocumentFileKind.pdf);
    expect(o.engine, ExtractionEngine.rules);
    expect(o.aiFallbackReason, isNotNull);
    expect(o.problem, isNull);
  });

  test('analyze() NEVER calls the cloud model', () async {
    final cloud = _Llm(isCloud: true);
    final o = await service(cloud: cloud).analyze('x.pdf', DocumentFileKind.pdf);
    expect(cloud.calls, 0);
    expect(o.engine, ExtractionEngine.rules);
  });

  test('analyzeWithCloud sends extracted text only when called, and is grounded', () async {
    final cloud = _Llm(isCloud: true);
    final s = service(cloud: cloud);
    final first = await s.analyze('x.pdf', DocumentFileKind.pdf);
    final o = await s.analyzeWithCloud(first);
    expect(cloud.calls, 1);
    expect(o.engine, ExtractionEngine.cloudAi);
    expect(o.record.hospital.isMissing, isTrue);
  });

  test('analyzeWithCloud without a configured key throws (UI shows a friendly error)', () async {
    final s = service(cloud: _Llm(isCloud: true, available: false));
    final first = await s.analyze('x.pdf', DocumentFileKind.pdf);
    expect(() => s.analyzeWithCloud(first), throwsA(isA<LlmUnavailableException>()));
  });
}
