import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/debug/hybrid_debug.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';


/// HybridDebugLogger: off unless developer mode is on; stages kept apart
/// and never overwritten; identifiers redacted. Synthetic text only.
void main() {
  test('off: no run is started and nothing is recorded', () {
    final logger = HybridDebugLogger(enabled: () => false);
    expect(logger.start(DebugRunMode.phone), isNull);
    expect(HybridDebugLogger.off().enabled, isFalse);
  });

  test('a throwing switch counts as off', () {
    final logger = HybridDebugLogger(enabled: () => throw StateError('x'));
    expect(logger.start(DebugRunMode.hybrid), isNull);
  });

  test('stages are kept separately, in order, and never overwritten', () {
    final run = HybridDebugLogger(enabled: () => true).start(DebugRunMode.phone)!;
    run.record(DebugStage.ocr, durationMs: 5, output: {'chars': 10}, payload: {'text': 'first'});
    run.record(DebugStage.ocr, durationMs: 7, output: {'chars': 20}, payload: {'text': 'second'});
    run.record(DebugStage.ruleExtraction, durationMs: 1);
    final built = run.build();
    expect(built.stages.map((s) => s.stage), [DebugStage.ocr, DebugStage.ocr, DebugStage.ruleExtraction]);
    expect(built.stages.first.outputSummary['chars'], 10, reason: 'the second OCR entry did not replace the first');
    expect((built.stages.first.payloadJson! as Map)['text'], 'first');
    expect(() => (built.stages.first.outputSummary as Map)['chars'] = 99, throwsUnsupportedError);
    expect(() => built.stages.add(built.stages.first), throwsUnsupportedError);
  });

  test('an inherited stage list is copied: the new run never changes the old one', () {
    final logger = HybridDebugLogger(enabled: () => true);
    final phone = logger.start(DebugRunMode.phone)!..record(DebugStage.ocr, durationMs: 1);
    final phoneRun = phone.build();
    final hybrid = logger.start(DebugRunMode.hybrid, inherit: phoneRun.stages)!
      ..record(DebugStage.geminiInvocation, durationMs: 2);
    expect(phoneRun.stages, hasLength(1));
    expect(hybrid.build().stages.map((s) => s.stage), [DebugStage.ocr, DebugStage.geminiInvocation]);
    expect(hybrid.runId, isNot(phone.runId));
  });

  test('payloads and final JSON are redacted', () {
    final run = HybridDebugLogger(enabled: () => true).start(DebugRunMode.phone)!
      ..record(DebugStage.ocr, durationMs: 0, payload: {'text': 'UHID: SYN.0042 Creatinine 1.1'});
    final built = run.build(finalJson: '{"t":"HOSP NO: 99881"}');
    expect(built.stages.single.payload, isNot(contains('SYN.0042')));
    expect(built.stages.single.payload, contains('Creatinine 1.1'));
    expect(built.finalJson, isNot(contains('99881')));
  });

  test('a failing stage is recorded with its type only and rethrown', () async {
    final run = HybridDebugLogger(enabled: () => true).start(DebugRunMode.hybrid)!;
    await expectLater(run.time(DebugStage.geminiInvocation, () async => throw const FormatException('secret text')),
        throwsFormatException);
    final s = run.build().stages.single;
    expect((s.ok, s.error), (false, 'FormatException'));
    expect(run.build().status, 'partial');
  });

  test('stage JSON round-trips', () {
    final run = HybridDebugLogger(enabled: () => true).start(DebugRunMode.phone)!
      ..record(DebugStage.ocr, durationMs: 3, payload: 'raw', confidence: 0.8, confidenceKind: 'app');
    final s = run.build().stages.single;
    final back = DebugStageRecord.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>);
    expect((back.stage, back.durationMs, back.payload, back.confidence, back.confidenceKind),
        (DebugStage.ocr, 3, 'raw', 0.8, 'app'));
  });

  group('DocumentProcessingService', () {
    const text = 'APOLLO DIAGNOSTICS\nLABORATORY REPORT\nDate: 12/03/2026\nCreatinine 1.1 mg/dL 0.7-1.3';
    const extraction = TextExtractionResult(text: text, method: ExtractionMethod.pdfText, pageCount: 1);

    DocumentProcessingService service(bool on) => DocumentProcessingService(
          textExtractor: _NoExtractor(),
          documents: _Repo(),
          fingerprinter: (_) async => 'h',
          debugLogger: HybridDebugLogger(enabled: () => on),
        );

    test('developer mode off: the outcome carries no run', () async {
      final o = await service(false).analyzeExtraction(extraction);
      expect(o.debugRuns, isEmpty);
    });

    test('developer mode on: one phone run with every phone stage and the scored JSON', () async {
      final o = await service(true).analyzeExtraction(extraction);
      final run = o.debugRuns.single;
      expect(run.mode, DebugRunMode.phone);
      expect(run.stages.map((s) => s.stage), [
        DebugStage.documentInput,
        DebugStage.ocr,
        DebugStage.ruleExtraction,
        DebugStage.localVerification,
        DebugStage.finalExtraction,
      ]);
      expect(run.inputKind, 'pdfText');
      expect(run.documentType, o.record.type.value?.name);
      expect(run.finalPrediction!['lab_results'], isNotEmpty);
      expect(run.stage(DebugStage.ocr)!.confidenceKind, 'app', reason: 'text quality is calculated by the app');
      expect(run.fields.where((f) => f.fieldKey.startsWith('lab:')), isNotEmpty);
      expect(o.record.type.value, DocumentType.labReport);
    });
  });
}

class _NoExtractor implements DocumentTextExtractor {
  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) =>
      throw UnimplementedError();
}

class _Repo implements DocumentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
